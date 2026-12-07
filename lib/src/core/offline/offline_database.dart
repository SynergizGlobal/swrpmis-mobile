import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'offline_database.g.dart';

/// Last online login for a user who has signed in on this phone.
class SessionSnapshots extends Table {
  @override
  String get tableName => 'session_snapshot';

  TextColumn get userId => text()();
  TextColumn get userName => text()();
  TextColumn get role => text()();
  TextColumn get department => text()();
  TextColumn get designation => text().withDefault(const Constant(''))();
  TextColumn get emailId => text().withDefault(const Constant(''))();
  TextColumn get userTypeFk => text().withDefault(const Constant(''))();
  DateTimeColumn get lastOnlineLogin => dateTime()();
  TextColumn get sessionJson => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{userId};
}

/// Last successful download (or the error from the last attempt) per module.
class SyncMetas extends Table {
  @override
  String get tableName => 'sync_meta';

  TextColumn get userId => text()();
  TextColumn get module => text()();
  DateTimeColumn get lastSuccessAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{userId, module};
}

/// One downloaded server record. Image bytes stay on disk, not in this table.
class CachedRecords extends Table {
  @override
  String get tableName => 'cached_record';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get module => text()();
  TextColumn get serverId => text()();
  TextColumn get userId => text()();
  TextColumn get json => text()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// A phone draft that Sync to System will send. Never a final submit.
class Drafts extends Table {
  @override
  String get tableName => 'draft';

  TextColumn get clientUuid => text()();
  TextColumn get userId => text()();
  TextColumn get module => text()();
  TextColumn get serverRfiId => text()();
  TextColumn get expectedStatus => text().nullable()();
  TextColumn get payloadJson => text()();
  TextColumn get state => text()();
  TextColumn get serverMessage => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  TextColumn get serverId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{clientUuid};
}

class DraftFiles extends Table {
  @override
  String get tableName => 'draft_file';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get draftId => text()();
  TextColumn get localPath => text()();
  TextColumn get fileName => text()();
  TextColumn get kind => text()();
  TextColumn get uploadState => text()();
}

@DriftDatabase(
  tables: <Type>[
    SessionSnapshots,
    SyncMetas,
    CachedRecords,
    Drafts,
    DraftFiles,
  ],
)
class OfflineDatabase extends _$OfflineDatabase {
  OfflineDatabase(super.e);

  @override
  int get schemaVersion => 1;

  static LazyDatabase openFile() {
    return LazyDatabase(() async {
      final Directory dir = await getApplicationDocumentsDirectory();
      final File file = File(p.join(dir.path, 'offline.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
