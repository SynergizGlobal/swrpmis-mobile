import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_codecs.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_database.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/core/result/failure.dart';
import 'package:swr_pmis_mobile/src/features/auth/domain/entities/auth_session.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/quality_test_register/data/datasources/quality_test_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/quality_test_register/domain/quality_test_register_list.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_inspection_flow_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_inspection_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_validation_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/offline_rfi_create.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_details.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_filter.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_filter.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_list_kind.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_uploaded_by.dart';

class OfflineModuleResult {
  const OfflineModuleResult({
    required this.module,
    required this.label,
    required this.ok,
    this.error,
  });

  final String module;
  final String label;
  final bool ok;
  final String? error;
}

class OfflineDraftResult {
  const OfflineDraftResult({
    required this.clientUuid,
    required this.module,
    required this.serverRfiId,
    required this.ok,
    required this.message,
  });

  final String clientUuid;
  final String module;
  final String serverRfiId;
  final bool ok;
  final String message;
}

/// Step progress for download or upload. Percentage uses [completed]/[total].
class OfflineSyncProgress {
  const OfflineSyncProgress({
    required this.completed,
    required this.total,
    required this.current,
    required this.step,
    this.module,
    this.draft,
  });

  /// Finished steps. Advance only after a step actually ends.
  final int completed;
  final int total;

  /// 1-based index of the step in progress, or the last finished step.
  final int current;
  final String step;
  final OfflineModuleResult? module;
  final OfflineDraftResult? draft;
}

class OfflineSync {
  OfflineSync(this.ref);

  final Ref ref;
  bool _relogged = false;

  static const int _qualityPageSize = 500;

  Future<List<OfflineModuleResult>> download({
    void Function(OfflineSyncProgress progress)? onProgress,
  }) async {
    if (ref.read(offlineModeProvider)) {
      throw StateError('Turn off offline mode before downloading.');
    }
    final AuthSession? session = ref.read(authControllerProvider).valueOrNull;
    final String userId = session?.userId.trim() ?? '';
    if (userId.isEmpty) {
      throw StateError('Sign in before syncing.');
    }
    ref.read(syncSessionHoldProvider.notifier).state = true;
    final OfflineStore store = await ref.read(offlineStoreProvider.future);
    await store.saveSession(session!);
    try {
      final List<OfflineModuleResult> results = <OfflineModuleResult>[];
      final int total = OfflineModules.pack.length;
      for (int i = 0; i < total; i++) {
        final String module = OfflineModules.pack[i];
        final String label = OfflineModules.packLabels[module] ?? module;
        onProgress?.call(
          OfflineSyncProgress(
            completed: i,
            total: total,
            current: i + 1,
            step: 'Downloading $label',
          ),
        );
        final OfflineModuleResult result = await _pack(
          store,
          userId,
          module,
          () => _downloadPack(store, userId, session, module),
        );
        results.add(result);
        onProgress?.call(
          OfflineSyncProgress(
            completed: i + 1,
            total: total,
            current: i + 1,
            step: result.ok ? 'Downloading $label' : '$label failed',
            module: result,
          ),
        );
      }
      return results;
    } finally {
      ref.read(syncSessionHoldProvider.notifier).state = false;
    }
  }

  Future<void> _downloadPack(
    OfflineStore store,
    String userId,
    AuthSession session,
    String module,
  ) {
    return switch (module) {
      'rfi_lists' => _downloadLists(store, userId, session),
      'rfi_inspection' => _downloadInspection(store, userId),
      'rfi_validation' => _downloadValidation(store, userId),
      'quality_test_register' => _downloadQuality(store, userId),
      'rfi_create' => _downloadCreateLookups(store, userId),
      _ => Future<void>.error(StateError('Unknown download module.')),
    };
  }

  Future<List<OfflineDraftResult>> upload({
    void Function(OfflineSyncProgress progress)? onProgress,
  }) async {
    if (ref.read(offlineModeProvider)) {
      throw StateError(
        'Turn off offline mode before "Upload field/site data to Server".',
      );
    }
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    if (userId.isEmpty) {
      throw StateError('Sign in before syncing.');
    }
    ref.read(syncSessionHoldProvider.notifier).state = true;
    final OfflineStore store = await ref.read(offlineStoreProvider.future);
    try {
      final List<Draft> drafts = await store.draftsForSync(userId);
      final List<OfflineDraftResult> results = <OfflineDraftResult>[];
      final int total = drafts.length;
      for (int i = 0; i < total; i++) {
        final Draft draft = drafts[i];
        final String step = _uploadStep(draft);
        onProgress?.call(
          OfflineSyncProgress(
            completed: i,
            total: total,
            current: i + 1,
            step: step,
          ),
        );
        final OfflineDraftResult result = await _uploadOne(store, draft);
        results.add(result);
        onProgress?.call(
          OfflineSyncProgress(
            completed: i + 1,
            total: total,
            current: i + 1,
            step: result.ok ? step : '$step failed',
            draft: result,
          ),
        );
      }
      ref.read(draftsRevisionProvider.notifier).state++;
      return results;
    } finally {
      ref.read(syncSessionHoldProvider.notifier).state = false;
    }
  }

  String _uploadStep(Draft draft) {
    if (draft.module == OfflineModules.draftWorkCreate) {
      return 'Uploading Work RFI create';
    }
    if (draft.module == OfflineModules.draftMaterialCreate) {
      return 'Uploading Material RFI create';
    }
    if (draft.module == OfflineModules.draftQualityCreate) {
      return 'Uploading Quality RFI create';
    }
    return 'Uploading RFI ${draft.serverRfiId}';
  }

  Future<OfflineModuleResult> _pack(
    OfflineStore store,
    String userId,
    String module,
    Future<void> Function() body,
  ) async {
    final String label = OfflineModules.packLabels[module] ?? module;
    try {
      await _run(body);
      await store.markModule(userId, module, successAt: DateTime.now());
      return OfflineModuleResult(module: module, label: label, ok: true);
    } on Object catch (error) {
      final String message = _message(error);
      await store.markModule(userId, module, error: message, keepSuccess: true);
      return OfflineModuleResult(
        module: module,
        label: label,
        ok: false,
        error: message,
      );
    }
  }

  Future<void> _run(Future<void> Function() body) async {
    try {
      await body();
    } on DioException catch (error) {
      if (!_expired(error) || _relogged) {
        rethrow;
      }
      _relogged = true;
      final Failure? failure = await ref
          .read(authControllerProvider.notifier)
          .reloginForSync();
      if (failure != null) {
        throw StateError(failure.message);
      }
      await body();
    }
  }

  Future<void> _downloadLists(
    OfflineStore store,
    String userId,
    AuthSession session,
  ) async {
    final Dio dio = ref.read(dioProvider);
    final List<({String serverId, String json, String module})> rows =
        <({String serverId, String json, String module})>[];
    for (final RfiListKind kind in RfiListKind.values) {
      final String path = switch (kind) {
        RfiListKind.material => ApiConstants.materialRfiListPath,
        RfiListKind.work => ApiConstants.workRfiListPath,
        RfiListKind.quality => ApiConstants.qualityRfiListPath,
      };
      final Response<dynamic> response = await dio.get<dynamic>(path);
      rows.add((
        module: OfflineModules.list(kind),
        serverId: OfflineModules.listServerId,
        json: _encode(response.data),
      ));
    }
    final String role = session.userRoleNameFk.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      '+',
    );
    final String type = Uri.encodeQueryComponent(session.userTypeFk.trim());
    final String id = Uri.encodeQueryComponent(session.userId.trim());
    final Response<dynamic> menu = await dio.get<dynamic>(
      '${ApiConstants.rfiMenuAccessPath}?userRole=$role&userType=$type&userId=$id',
    );
    rows.add((
      module: OfflineModules.rfiMenu,
      serverId: OfflineModules.menuServerId,
      json: _encode(_menuMap(menu.data)),
    ));
    for (final String category in const <String>['WORK', 'QUALITY_OR_SAFETY']) {
      final Response<dynamic> viewOnly = await dio.get<dynamic>(
        ApiConstants.rfiCategoryViewOnlyPath,
        queryParameters: <String, dynamic>{'rfiCategory': category},
      );
      final Response<dynamic> canCreate = await dio.get<dynamic>(
        ApiConstants.rfiCanCreatePath,
        queryParameters: <String, dynamic>{'rfiCategory': category},
      );
      rows.add((
        module: OfflineModules.rfiCategoryAccess,
        serverId: category,
        json: _encode(<String, dynamic>{
          'viewOnly': viewOnly.data,
          'canCreate': canCreate.data,
        }),
      ));
    }
    await _writeGrouped(store, userId, rows);
  }

  Future<void> _downloadInspection(OfflineStore store, String userId) async {
    final Dio dio = ref.read(dioProvider);
    final catalog = await ref
        .read(rfiInspectionRemoteDataSourceProvider)
        .fetch(const RfiInspectionFilter());
    final Set<int> ids = <int>{
      for (final row in catalog.rows)
        if (row.id != null) row.id!,
    };
    for (final RfiListKind kind in RfiListKind.values) {
      final String? raw = await store.readCache(
        userId: userId,
        module: OfflineModules.list(kind),
        serverId: OfflineModules.listServerId,
      );
      if (raw == null) {
        continue;
      }
      for (final Map<String, dynamic> item in _maps(jsonDecode(raw))) {
        final int? id = _int(item['id']);
        if (id != null) {
          ids.add(id);
        }
      }
    }
    final List<({String serverId, String json, String module})> rows =
        <({String serverId, String json, String module})>[
          (
            module: OfflineModules.rfiInspectionQueue,
            serverId: OfflineModules.queueServerId,
            json: _encode(encodeInspectionCatalog(catalog)),
          ),
        ];
    final Set<String> categories = <String>{
      'WORK',
      'MATERIAL',
      'QUALITY',
      'QUALITY_OR_SAFETY',
      for (final row in catalog.rows)
        if (row.rfiCategory.trim().isNotEmpty) row.rfiCategory.trim(),
    };
    for (final String category in categories) {
      final Response<dynamic> access = await dio.get<dynamic>(
        ApiConstants.rfiInspectionAccessPath,
        queryParameters: <String, dynamic>{'rfiCategory': category},
      );
      rows.add((
        module: OfflineModules.rfiInspectionAccess,
        serverId: category,
        json: _encode(_unwrapMap(access.data)),
      ));
    }
    for (final int id in ids) {
      final Response<dynamic> response = await dio.get<dynamic>(
        ApiConstants.rfiDetailsByIdPath(id),
      );
      final Map<String, dynamic> details = _unwrapMap(response.data);
      rows.add((
        module: OfflineModules.rfiDetails,
        serverId: '$id',
        json: _encode(details),
      ));
      final RfiInspectionDetails parsed = RfiInspectionDetails.fromJson(
        details,
      );
      for (final RfiInspectionEnclosure enclosure in parsed.enclosures) {
        final Response<dynamic> checklist = await dio.get<dynamic>(
          ApiConstants.rfiChecklistItemsPath,
          queryParameters: <String, dynamic>{
            'enclosureName': enclosure.enclosureName,
            'rfiDescription': enclosure.rfiDescription,
            'rfiId': id,
          },
        );
        rows.add((
          module: OfflineModules.rfiChecklist,
          serverId:
              '$id|${enclosure.enclosureName}|${enclosure.rfiDescription}',
          json: _encode(checklist.data),
        ));
      }
    }
    await _writeGrouped(store, userId, rows);
  }

  Future<void> _downloadValidation(OfflineStore store, String userId) async {
    final catalog = await ref
        .read(rfiValidationRemoteDataSourceProvider)
        .fetch(const RfiValidationFilter());
    await store.replaceModule(
      userId,
      OfflineModules.rfiValidation,
      <({String serverId, String json})>[
        (
          serverId: OfflineModules.queueServerId,
          json: _encode(encodeValidationCatalog(catalog)),
        ),
      ],
    );
  }

  Future<void> _downloadQuality(OfflineStore store, String userId) async {
    // shortcut: first 500 obligations, raise if a project needs the rest.
    final QualityTestRegisterSnapshot snapshot = await ref
        .read(qualityTestRegisterRemoteDataSourceProvider)
        .fetch(
          const QualityTestRegisterListQuery(
            page: 1,
            pageSize: _qualityPageSize,
          ),
        );
    final Dio dio = ref.read(dioProvider);
    final List<({String serverId, String json})> details =
        <({String serverId, String json})>[];
    for (final QualityTestObligationRow row in snapshot.rows) {
      final Response<dynamic> response = await dio.get<dynamic>(
        ApiConstants.qualityTestObligationDetailPath(row.id),
      );
      details.add((serverId: '${row.id}', json: _encode(response.data)));
    }
    await store.replaceModule(
      userId,
      OfflineModules.qtrList,
      <({String serverId, String json})>[
        (
          serverId: OfflineModules.listServerId,
          json: _encode(encodeQualitySnapshot(snapshot)),
        ),
      ],
    );
    await store.replaceModule(userId, OfflineModules.qtrDetail, details);
  }

  Future<void> _downloadCreateLookups(OfflineStore store, String userId) async {
    final List<OfflineCacheRow> downloaded = await OfflineRfiCreate.download(
      ref.read(dioProvider),
    );
    await _writeGrouped(store, userId, downloaded);
  }

  Future<void> _writeGrouped(
    OfflineStore store,
    String userId,
    List<({String module, String serverId, String json})> rows,
  ) async {
    final Map<String, List<({String serverId, String json})>> grouped =
        <String, List<({String serverId, String json})>>{};
    for (final ({String module, String serverId, String json}) row in rows) {
      grouped.putIfAbsent(
        row.module,
        () => <({String serverId, String json})>[],
      );
      grouped[row.module]!.add((serverId: row.serverId, json: row.json));
    }
    for (final MapEntry<String, List<({String serverId, String json})>> entry
        in grouped.entries) {
      await store.replaceModule(userId, entry.key, entry.value);
    }
  }

  Future<OfflineDraftResult> _uploadOne(OfflineStore store, Draft draft) async {
    await store.upsertDraft(
      clientUuid: draft.clientUuid,
      userId: draft.userId,
      module: draft.module,
      serverRfiId: draft.serverRfiId,
      payloadJson: draft.payloadJson,
      state: 'pending',
      expectedStatus: draft.expectedStatus,
    );
    try {
      await _ensureSession();
      if (draft.module == OfflineModules.draftInspection) {
        return await _uploadInspection(store, draft);
      }
      if (draft.module == OfflineModules.draftValidation) {
        return await _uploadValidation(store, draft);
      }
      if (OfflineRfiCreate.isLocalCreate(draft.module)) {
        return await _uploadCreate(store, draft);
      }
      throw StateError('Unknown draft.');
    } on Object catch (error) {
      final String message = _message(error);
      final Draft? current = await store.openDraft(
        userId: draft.userId,
        module: draft.module,
        serverRfiId: draft.serverRfiId,
      );
      await store.upsertDraft(
        clientUuid: draft.clientUuid,
        userId: draft.userId,
        module: draft.module,
        serverRfiId: draft.serverRfiId,
        payloadJson: current?.payloadJson ?? draft.payloadJson,
        state: 'failed',
        expectedStatus: draft.expectedStatus,
        serverMessage: message,
      );
      return OfflineDraftResult(
        clientUuid: draft.clientUuid,
        module: draft.module,
        serverRfiId: draft.serverRfiId,
        ok: false,
        message: message,
      );
    }
  }

  Future<void> _ensureSession() async {
    try {
      await ref.read(rfiInspectionFlowRemoteDataSourceProvider).checkSession();
    } on DioException catch (error) {
      if (!_expired(error)) {
        rethrow;
      }
      if (_relogged) {
        rethrow;
      }
      _relogged = true;
      final Failure? failure = await ref
          .read(authControllerProvider.notifier)
          .reloginForSync();
      if (failure != null) {
        throw StateError(failure.message);
      }
    }
  }

  Future<OfflineDraftResult> _uploadInspection(
    OfflineStore store,
    Draft draft,
  ) async {
    final Map<String, dynamic> payload = _object(draft.payloadJson);
    final RfiInspectionFlowRemoteDataSource source = ref.read(
      rfiInspectionFlowRemoteDataSourceProvider,
    );
    final int rfiId = int.tryParse(draft.serverRfiId) ?? 0;
    final String uploadedBy = rfiSiteImageUploadedBy(
      _text(payload['uploadedBy']).isEmpty
          ? 'CON'
          : _text(payload['uploadedBy']),
    );
    final List<dynamic> siteImages = _asList(payload['siteImages']);
    for (final dynamic item in siteImages) {
      if (item is! Map || item['uploaded'] == true) {
        continue;
      }
      final String path = _text(item['path']);
      if (path.isEmpty || !File(path).existsSync()) {
        throw StateError('Site image is missing on this phone.');
      }
      await source.uploadSiteImage(
        rfiId: rfiId,
        imagePath: path,
        uploadedBy: rfiSiteImageUploadedBy(
          _text(item['uploadedBy']).isEmpty
              ? uploadedBy
              : _text(item['uploadedBy']),
        ),
      );
      item['uploaded'] = true;
      await _touch(store, draft, payload);
      await _markPath(store, draft.clientUuid, path);
    }
    for (final dynamic item in siteImages) {
      if (item is Map && item['uploaded'] != true) {
        throw StateError('Site image is still only on this phone.');
      }
    }
    final List<dynamic> enclosures = _asList(payload['enclosures']);
    for (final dynamic item in enclosures) {
      if (item is! Map || item['uploaded'] == true) {
        continue;
      }
      final String path = _text(item['path']);
      await source.uploadEnclosure(
        rfiId: rfiId,
        filePath: path,
        enclosureName: _text(item['enclosureName']),
        rfiDescription: _text(item['rfiDescription']),
        uploadedBy: uploadedBy,
      );
      item['uploaded'] = true;
      await _touch(store, draft, payload);
      await _markPath(store, draft.clientUuid, path);
    }
    final List<dynamic> checklists = _asList(payload['checklists']);
    for (final dynamic item in checklists) {
      if (item is! Map || item['uploaded'] == true) {
        continue;
      }
      final Object? body = item['body'];
      await source.saveChecklist(
        body is Map ? Map<String, dynamic>.from(body) : <String, dynamic>{},
      );
      item['uploaded'] = true;
      await _touch(store, draft, payload);
    }
    final Object? data = payload['data'];
    final String selfie = _text(payload['selfiePath']);
    final int serverInspectionId = await source.saveDraft(
      data: data is Map
          ? Map<String, dynamic>.from(data)
          : <String, dynamic>{'rfiId': rfiId},
      selfiePath: selfie.isEmpty ? null : selfie,
    );
    if (selfie.isNotEmpty) {
      await _markPath(store, draft.clientUuid, selfie);
    }
    final String note = _asList(payload['supporting']).isEmpty
        ? 'Draft saved.'
        : 'Draft saved. Supporting documents stay on this phone until you submit online.';
    await store.upsertDraft(
      clientUuid: draft.clientUuid,
      userId: draft.userId,
      module: draft.module,
      serverRfiId: draft.serverRfiId,
      payloadJson: jsonEncode(payload),
      state: 'synced',
      expectedStatus: draft.expectedStatus,
      serverMessage: note,
      syncedAt: DateTime.now(),
      serverId: '$serverInspectionId',
    );
    await store.deleteUploadedBytes(draft.clientUuid);
    return OfflineDraftResult(
      clientUuid: draft.clientUuid,
      module: draft.module,
      serverRfiId: draft.serverRfiId,
      ok: true,
      message: note,
    );
  }

  Future<OfflineDraftResult> _uploadValidation(
    OfflineStore store,
    Draft draft,
  ) async {
    final Map<String, dynamic> payload = _object(draft.payloadJson);
    final Object? rawFields = payload['fields'];
    final Map<String, String> fields = <String, String>{};
    if (rawFields is Map) {
      rawFields.forEach((dynamic key, dynamic value) {
        fields['$key'] = value?.toString() ?? '';
      });
    }
    // `/api/validation/validate` has no expectedStatus or photo field.
    final String message = await ref
        .read(rfiValidationRemoteDataSourceProvider)
        .validate(fields);
    final bool photos = _asList(payload['photos']).isNotEmpty;
    final String note = photos
        ? '$message Photos stayed on this phone; the validate API has no file field.'
        : message;
    await store.upsertDraft(
      clientUuid: draft.clientUuid,
      userId: draft.userId,
      module: draft.module,
      serverRfiId: draft.serverRfiId,
      payloadJson: draft.payloadJson,
      state: 'synced',
      expectedStatus: draft.expectedStatus,
      serverMessage: note,
      syncedAt: DateTime.now(),
      serverId: draft.serverRfiId,
    );
    return OfflineDraftResult(
      clientUuid: draft.clientUuid,
      module: draft.module,
      serverRfiId: draft.serverRfiId,
      ok: true,
      message: note,
    );
  }

  Future<OfflineDraftResult> _uploadCreate(
    OfflineStore store,
    Draft draft,
  ) async {
    final Map<String, dynamic> payload = _object(draft.payloadJson);
    final Object? body = payload['body'];
    if (body is! Map) {
      throw StateError('Create payload is missing.');
    }
    final Response<dynamic> response = await ref
        .read(dioProvider)
        .post<dynamic>(
          OfflineRfiCreate.createPath(draft.module),
          data: Map<String, dynamic>.from(body),
        );
    final String note = _createNote(response.data);
    await store.upsertDraft(
      clientUuid: draft.clientUuid,
      userId: draft.userId,
      module: draft.module,
      serverRfiId: draft.serverRfiId,
      payloadJson: draft.payloadJson,
      state: 'synced',
      expectedStatus: draft.expectedStatus,
      serverMessage: note,
      syncedAt: DateTime.now(),
      serverId: _createServerId(response.data) ?? draft.serverRfiId,
    );
    return OfflineDraftResult(
      clientUuid: draft.clientUuid,
      module: draft.module,
      serverRfiId: draft.serverRfiId,
      ok: true,
      message: note,
    );
  }

  String _createNote(Object? data) {
    if (data is Map) {
      for (final String key in const <String>['message', 'msg', 'status']) {
        final String text = _text(data[key]);
        if (text.isNotEmpty) {
          return text;
        }
      }
    }
    if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    return 'Created.';
  }

  String? _createServerId(Object? data) {
    if (data is Map) {
      for (final String key in const <String>['id', 'rfiId', 'rfi_id']) {
        final String text = _text(data[key]);
        if (text.isNotEmpty) {
          return text;
        }
      }
    }
    return null;
  }

  Future<void> _touch(
    OfflineStore store,
    Draft draft,
    Map<String, dynamic> payload,
  ) {
    return store.upsertDraft(
      clientUuid: draft.clientUuid,
      userId: draft.userId,
      module: draft.module,
      serverRfiId: draft.serverRfiId,
      payloadJson: jsonEncode(payload),
      state: 'pending',
      expectedStatus: draft.expectedStatus,
    );
  }

  Future<void> _markPath(
    OfflineStore store,
    String draftId,
    String path,
  ) async {
    final List<DraftFile> files = await store.filesFor(draftId);
    for (final DraftFile file in files) {
      if (file.localPath == path) {
        await store.markFileUploaded(file.id);
      }
    }
  }

  bool _expired(DioException error) {
    final int? code = error.response?.statusCode;
    return code == 401 || code == 403;
  }

  String _message(Object error) {
    if (error is DioException) {
      return userFriendlyErrorMessage(error);
    }
    if (error is StateError) {
      return error.message;
    }
    return error.toString();
  }

  String _encode(Object? data) => jsonEncode(data);

  Map<String, dynamic> _unwrapMap(Object? data) {
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('Unexpected response shape');
  }

  Map<String, dynamic> _menuMap(Object? data) {
    if (data is! Map) {
      return <String, dynamic>{};
    }
    final Map<String, dynamic> map = Map<String, dynamic>.from(data);
    for (final String key in const <String>['data', 'result', 'content']) {
      final Object? nested = map[key];
      if (nested is Map) {
        return Map<String, dynamic>.from(nested);
      }
    }
    return map;
  }

  Map<String, dynamic> _object(String raw) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    return <String, dynamic>{};
  }

  List<dynamic> _asList(Object? value) {
    if (value is List) {
      return value;
    }
    return const <dynamic>[];
  }

  List<Map<String, dynamic>> _maps(Object? data) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map((Map item) => Map<String, dynamic>.from(item))
          .toList();
    }
    if (data is Map) {
      for (final String key in const <String>[
        'data',
        'result',
        'content',
        'list',
        'records',
      ]) {
        final Object? nested = data[key];
        if (nested is List) {
          return _maps(nested);
        }
      }
    }
    return const <Map<String, dynamic>>[];
  }

  int? _int(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  String _text(Object? value) => value?.toString().trim() ?? '';
}

final offlineSyncProvider = Provider<OfflineSync>((Ref ref) {
  return OfflineSync(ref);
});
