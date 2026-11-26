import 'dart:convert';

import 'package:audit_core/audit_core.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../auth/session_controller.dart';

/// A downloaded checklist, with its definition parsed by audit_core.
@immutable
class LocalForm {
  LocalForm(this.row)
    : definition = FormDefinition.fromJson(jsonDecode(row.definition) as Map<String, Object?>);

  final FormRow row;
  final FormDefinition definition;

  String get formId => row.formId;
  String get versionId => row.versionId;
  String get title => row.title;
  int get questionCount => definition.inputFields.length;
}

/// Live lists from the phone's database (they update by themselves after
/// every sync, like trackex's expense list).
final localFormsProvider = StreamProvider.autoDispose<List<LocalForm>>((ref) {
  final orgId = ref.watch(currentOrgProvider)?.id ?? '';
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.forms)
    ..where((t) => t.orgId.equals(orgId))
    ..orderBy([(t) => OrderingTerm.asc(t.title)]);
  return query.watch().map((rows) => [for (final r in rows) LocalForm(r)]);
});

final localSitesProvider = StreamProvider.autoDispose<List<SiteRow>>((ref) {
  final orgId = ref.watch(currentOrgProvider)?.id ?? '';
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.sites)
    ..where((t) => t.orgId.equals(orgId))
    ..orderBy([(t) => OrderingTerm.asc(t.name)]);
  return query.watch();
});
