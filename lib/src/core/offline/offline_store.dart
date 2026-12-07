import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_database.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/features/auth/data/models/auth_session_model.dart';
import 'package:swr_pmis_mobile/src/features/auth/domain/entities/auth_session.dart';

final offlineStoreProvider = FutureProvider<OfflineStore>((Ref ref) async {
  final OfflineStore store = await OfflineStore.open();
  ref.onDispose(store.close);
  return store;
});

/// Persisted offline-mode flag. Splash sets this before the shell calls Dio.
final offlineModeProvider = StateProvider<bool>((Ref ref) => false);

/// Bumped when a draft is saved so lists rebuild.
final draftsRevisionProvider = StateProvider<int>((Ref ref) => 0);

class OfflineStore {
  OfflineStore(this._db);

  final OfflineDatabase _db;

  static const String _modeKey = 'offline_mode';

  static Future<OfflineStore> open() async {
    return OfflineStore(OfflineDatabase(OfflineDatabase.openFile()));
  }

  Future<void> close() => _db.close();

  Future<bool> readOfflineMode() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_modeKey) ?? false;
  }

  Future<void> setOfflineMode(bool enabled) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_modeKey, enabled);
  }

  Future<void> saveSession(AuthSession session) async {
    final AuthSessionModel model = session is AuthSessionModel
        ? session
        : AuthSessionModel(
            token: session.token,
            userId: session.userId,
            userName: session.userName,
            emailId: session.emailId,
            userRoleNameFk: session.userRoleNameFk,
            userTypeFk: session.userTypeFk,
            departmentFk: session.departmentFk,
            designation: session.designation,
          );
    await _db.into(_db.sessionSnapshots).insertOnConflictUpdate(
      SessionSnapshotsCompanion.insert(
        userId: session.userId,
        userName: session.userName,
        role: session.userRoleNameFk,
        department: session.departmentFk,
        designation: Value(session.designation),
        emailId: Value(session.emailId),
        userTypeFk: Value(session.userTypeFk),
        lastOnlineLogin: DateTime.now(),
        sessionJson: jsonEncode(model.toJson()),
      ),
    );
  }

  Future<SessionSnapshot?> latestSession() async {
    final List<SessionSnapshot> rows =
        await (_db.select(_db.sessionSnapshots)..orderBy(
              <OrderClauseGenerator<SessionSnapshots>>[
                (SessionSnapshots t) => OrderingTerm.desc(t.lastOnlineLogin),
              ],
            ))
            .get();
    if (rows.isEmpty) {
      return null;
    }
    return rows.first;
  }

  Future<SessionSnapshot?> sessionFor(String userId) {
    return (_db.select(_db.sessionSnapshots)
          ..where((SessionSnapshots t) => t.userId.equals(userId)))
        .getSingleOrNull();
  }

  Future<void> replaceModule(
    String userId,
    String module,
    List<({String serverId, String json})> rows,
  ) async {
    await (_db.delete(_db.cachedRecords)..where(
          (CachedRecords t) =>
              t.userId.equals(userId) & t.module.equals(module),
        ))
        .go();
    if (rows.isEmpty) {
      return;
    }
    final DateTime now = DateTime.now();
    await _db.batch((Batch batch) {
      batch.insertAll(_db.cachedRecords, <CachedRecordsCompanion>[
        for (final ({String serverId, String json}) row in rows)
          CachedRecordsCompanion.insert(
            module: module,
            serverId: row.serverId,
            userId: userId,
            json: row.json,
            updatedAt: now,
          ),
      ]);
    });
  }

  Future<String?> readCache({
    required String userId,
    required String module,
    required String serverId,
  }) async {
    final CachedRecord? row =
        await (_db.select(_db.cachedRecords)..where(
              (CachedRecords t) =>
                  t.userId.equals(userId) &
                  t.module.equals(module) &
                  t.serverId.equals(serverId),
            ))
            .getSingleOrNull();
    return row?.json;
  }

  Future<void> markModule(
    String userId,
    String module, {
    DateTime? successAt,
    String? error,
    bool keepSuccess = false,
  }) async {
    final SyncMeta? existing = await meta(userId, module);
    final DateTime? success = successAt ??
        (keepSuccess ? existing?.lastSuccessAt : null);
    await _db.into(_db.syncMetas).insertOnConflictUpdate(
      SyncMetasCompanion(
        userId: Value(userId),
        module: Value(module),
        lastSuccessAt: Value(success),
        lastError: Value(error),
      ),
    );
  }

  Future<SyncMeta?> meta(String userId, String module) {
    return (_db.select(_db.syncMetas)..where(
          (SyncMetas t) => t.userId.equals(userId) & t.module.equals(module),
        ))
        .getSingleOrNull();
  }

  Future<List<SyncMeta>> metas(String userId) {
    return (_db.select(_db.syncMetas)
          ..where((SyncMetas t) => t.userId.equals(userId)))
        .get();
  }

  Future<DateTime?> latestSuccess(String userId) async {
    final List<SyncMeta> rows = await metas(userId);
    DateTime? best;
    for (final SyncMeta row in rows) {
      final DateTime? at = row.lastSuccessAt;
      if (at != null && (best == null || at.isAfter(best))) {
        best = at;
      }
    }
    return best;
  }

  Future<bool> packReady(String userId) async {
    for (final String module in OfflineModules.pack) {
      final SyncMeta? row = await meta(userId, module);
      if (row == null || row.lastSuccessAt == null) {
        return false;
      }
      if ((row.lastError ?? '').trim().isNotEmpty) {
        return false;
      }
    }
    return true;
  }

  Future<Draft?> openDraft({
    required String userId,
    required String module,
    required String serverRfiId,
  }) async {
    final List<Draft> rows =
        await (_db.select(_db.drafts)
              ..where(
                (Drafts t) =>
                    t.userId.equals(userId) &
                    t.module.equals(module) &
                    t.serverRfiId.equals(serverRfiId),
              )
              ..orderBy(<OrderClauseGenerator<Drafts>>[
                (Drafts t) => OrderingTerm.desc(t.updatedAt),
              ]))
            .get();
    for (final Draft row in rows) {
      if (OfflineModules.openDraftStates.contains(row.state)) {
        return row;
      }
    }
    return null;
  }

  Future<List<Draft>> openDrafts(String userId) async {
    final List<Draft> rows =
        await (_db.select(_db.drafts)
              ..where((Drafts t) => t.userId.equals(userId))
              ..orderBy(<OrderClauseGenerator<Drafts>>[
                (Drafts t) => OrderingTerm.desc(t.updatedAt),
              ]))
            .get();
    return rows
        .where(
          (Draft row) => OfflineModules.openDraftStates.contains(row.state),
        )
        .toList(growable: false);
  }

  Future<int> openDraftCount(String userId) async {
    final List<Draft> rows = await openDrafts(userId);
    return rows.length;
  }

  Future<List<Draft>> draftsForSync(String userId) {
    return openDrafts(userId);
  }

  Future<void> upsertDraft({
    required String clientUuid,
    required String userId,
    required String module,
    required String serverRfiId,
    required String payloadJson,
    required String state,
    String? expectedStatus,
    String? serverMessage,
    DateTime? syncedAt,
    String? serverId,
  }) {
    return _db.into(_db.drafts).insertOnConflictUpdate(
      DraftsCompanion(
        clientUuid: Value(clientUuid),
        userId: Value(userId),
        module: Value(module),
        serverRfiId: Value(serverRfiId),
        expectedStatus: Value(expectedStatus),
        payloadJson: Value(payloadJson),
        state: Value(state),
        serverMessage: Value(serverMessage),
        updatedAt: Value(DateTime.now()),
        syncedAt: Value(syncedAt),
        serverId: Value(serverId),
      ),
    );
  }

  Future<List<DraftFile>> filesFor(String draftId) {
    return (_db.select(_db.draftFiles)
          ..where((DraftFiles t) => t.draftId.equals(draftId)))
        .get();
  }

  Future<void> addFile({
    required String draftId,
    required String localPath,
    required String fileName,
    required String kind,
    String uploadState = 'pending',
  }) {
    return _db.into(_db.draftFiles).insert(
      DraftFilesCompanion.insert(
        draftId: draftId,
        localPath: localPath,
        fileName: fileName,
        kind: kind,
        uploadState: uploadState,
      ),
    );
  }

  Future<void> markFileUploaded(int id) {
    return (_db.update(_db.draftFiles)..where((DraftFiles t) => t.id.equals(id)))
        .write(const DraftFilesCompanion(uploadState: Value('uploaded')));
  }

  /// Deletes bytes that already reached the server. Pending files stay.
  Future<void> deleteUploadedBytes(String draftId) async {
    final List<DraftFile> files = await filesFor(draftId);
    for (final DraftFile file in files) {
      if (file.uploadState != 'uploaded') {
        continue;
      }
      final File disk = File(file.localPath);
      if (disk.existsSync()) {
        await disk.delete();
      }
      await (_db.delete(_db.draftFiles)
            ..where((DraftFiles t) => t.id.equals(file.id)))
          .go();
    }
  }

  Future<String> copyIntoDraft({
    required String draftId,
    required String sourcePath,
    required String kind,
  }) async {
    final File source = File(sourcePath);
    if (!source.existsSync()) {
      throw StateError('File is missing on this phone.');
    }
    final Directory root = await getApplicationDocumentsDirectory();
    final Directory folder = Directory(
      p.join(root.path, 'offline_drafts', draftId),
    );
    if (p.isWithin(folder.path, source.path)) {
      return source.path;
    }
    await folder.create(recursive: true);
    final String name = p.basename(source.path);
    final File dest = File(p.join(folder.path, '${kind}_$name'));
    if (source.path != dest.path) {
      await source.copy(dest.path);
    }
    return dest.path;
  }
}

AuthSession sessionFromSnapshot(SessionSnapshot row) {
  final Object? decoded = jsonDecode(row.sessionJson);
  if (decoded is Map) {
    return AuthSessionModel.fromJson(Map<String, dynamic>.from(decoded));
  }
  return AuthSessionModel(
    userId: row.userId,
    userName: row.userName,
    userRoleNameFk: row.role,
    departmentFk: row.department,
    designation: row.designation,
    emailId: row.emailId,
    userTypeFk: row.userTypeFk,
  );
}
