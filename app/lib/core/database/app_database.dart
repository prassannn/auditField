import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

// The phone's own database. Everything the inspector needs offline lives
// here; the server is the source of truth and the sync engine keeps the two
// in step. Every row carries `orgId`, so switching organization never mixes
// data. (Regenerate after edits: dart run build_runner build)

/// Audit locations (downloaded from the server).
@DataClassName('SiteRow')
class Sites extends Table {
  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get name => text()();
  TextColumn get address => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The LATEST published version of each checklist.
@DataClassName('FormRow')
class Forms extends Table {
  TextColumn get formId => text()();
  TextColumn get orgId => text()();
  TextColumn get versionId => text()();
  IntColumn get version => integer()();
  TextColumn get title => text()();

  /// The FormDefinition as JSON text (parsed with audit_core when used).
  TextColumn get definition => text()();
  DateTimeColumn get publishedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {formId};
}

/// Small settings, e.g. the last sync time per organization.
@DataClassName('KvRow')
class KvEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// An audit done (or being done) on this phone. Added in schema 2.
///
/// It keeps its OWN copy of the checklist (`definition`), so a newer version
/// of the checklist never changes an audit that's already started.
@DataClassName('AuditRow')
class Audits extends Table {
  /// A UUID made on the phone, so an audit can start with no signal and the
  /// server later recognises it (uploading twice can't create two audits).
  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get formId => text()();
  TextColumn get formVersionId => text()();
  TextColumn get formTitle => text()();
  TextColumn get definition => text()();
  TextColumn get siteId => text().nullable()();
  TextColumn get siteName => text().nullable()();

  /// 'in_progress' or 'submitted'.
  TextColumn get status => text()();

  /// Answers and evidence as JSON (same shapes as audit_core).
  TextColumn get answers => text().withDefault(const Constant('{}'))();
  TextColumn get evidence => text().withDefault(const Constant('{}'))();

  // Result, filled in at submit (the server recalculates its own copy).
  RealColumn get scorePercent => real().nullable()();
  TextColumn get gradeLabel => text().nullable()();
  TextColumn get gradeColor => text().nullable()();
  BoolColumn get autoFailed => boolean().withDefault(const Constant(false))();

  TextColumn get createdBy => text()();
  TextColumn get createdByName => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get submittedAt => dateTime().nullable()();

  /// true = has changes the server hasn't received yet (see the sync engine).
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  /// The server's `updatedAt` for this audit, sent back when uploading so
  /// the server can spot conflicting edits ("optimistic concurrency").
  TextColumn get serverUpdatedAt => text().nullable()();

  /// Why the last upload of this audit failed ('conflict' = needs a choice).
  /// Added in schema 4.
  TextColumn get syncError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Photos and signatures taken on the phone. Added in schema 3.
/// The image bytes live IN the database (a "blob"), which works the same on
/// Android and in a browser (which has no normal file system).
@DataClassName('AttachmentRow')
class Attachments extends Table {
  /// UUID made on the phone; the server keeps the same id.
  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get auditId => text()();
  TextColumn get fieldId => text()();

  /// 'photo', 'signature' or 'action_proof'.
  TextColumn get kind => text()();
  TextColumn get mime => text()();
  BlobColumn get bytes => blob()();
  IntColumn get size => integer()();
  DateTimeColumn get createdAt => dateTime()();

  /// Set when it belongs to a corrective action (proof photo).
  TextColumn get actionId => text().nullable()();
  BoolColumn get uploaded => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// "Fix this" items raised from failed questions. Added in schema 5.
@DataClassName('ActionRow')
class CorrectiveActions extends Table {
  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get auditId => text()();
  TextColumn get fieldId => text().nullable()();
  TextColumn get auditTitle => text().nullable()();
  TextColumn get siteName => text().nullable()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();

  /// low | medium | high | critical
  TextColumn get priority => text().withDefault(const Constant('medium'))();

  /// open | in_progress | submitted | done
  TextColumn get status => text().withDefault(const Constant('open'))();
  TextColumn get ownerId => text().nullable()();
  TextColumn get ownerName => text().nullable()();

  /// 'yyyy-mm-dd'
  TextColumn get dueDate => text().nullable()();
  TextColumn get proofNote => text().nullable()();
  TextColumn get sendBackReason => text().nullable()();
  TextColumn get createdBy => text()();
  TextColumn get createdByName => text()();
  DateTimeColumn get updatedAt => dateTime()();

  /// A status change made on the phone, waiting to be sent (+ its note).
  TextColumn get pendingTransition => text().nullable()();
  TextColumn get pendingNote => text().nullable()();

  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
  TextColumn get serverUpdatedAt => text().nullable()();
  TextColumn get syncError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Sites, Forms, KvEntries, Audits, Attachments, CorrectiveActions])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'fieldaudit',
              // Browsers: SQLite compiled to WebAssembly (files in web/).
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  /// History: 1 = sites, forms, kv · 2 = + audits · 3 = + attachments ·
  /// 4 = + audits.syncError · 5 = + corrective actions.
  @override
  int get schemaVersion => 5;

  /// Upgrades a phone's EXISTING database step by step, keeping its data.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(audits);
      if (from < 3) await m.createTable(attachments);
      // createTable() above uses TODAY's columns, so a phone coming from
      // version 1 already got sync_error. Only older audits tables need it.
      if (from >= 2 && from < 4) await m.addColumn(audits, audits.syncError);
      if (from < 5) await m.createTable(correctiveActions);
    },
  );

  /// Sign-out on a shared phone: nothing of the previous user may remain.
  Future<void> clearAll() => transaction(() async {
    for (final table in allTables) {
      await delete(table).go();
    }
  });

  Future<String?> readKv(String key) async =>
      (await (select(kvEntries)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeKv(String key, String? value) => value == null
      ? (delete(kvEntries)..where((t) => t.key.equals(key))).go()
      : into(kvEntries).insertOnConflictUpdate(KvEntriesCompanion.insert(key: key, value: value));
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
