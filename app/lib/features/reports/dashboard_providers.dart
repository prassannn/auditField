import 'dart:convert';

import 'package:audit_core/audit_core.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/database/app_database.dart';
import '../audits/data/audit_repository.dart';
import '../auth/session_controller.dart';
import '../sync/sync_engine.dart';

@immutable
class DashboardData {
  const DashboardData(this.summary, {required this.offline});

  final ReportSummary summary;

  /// true = worked out on this phone (no connection).
  final bool offline;
}

/// Online: the server's figures. Offline: the SAME calculation (audit_core's
/// `summarize`) run on the audits stored on this phone.
final dashboardProvider = FutureProvider.autoDispose.family<DashboardData, int>((ref, days) async {
  final orgId = ref.watch(currentOrgProvider)?.id ?? '';
  ref.watch(syncEngineProvider.select((s) => s.lastSyncedAt)); // refresh after each sync
  try {
    final json = await ref
        .read(apiClientProvider)
        .get<Map<String, dynamic>>('/v1/reports/summary', query: {'days': days});
    return DashboardData(ReportSummary.fromJson(json), offline: false);
  } on ApiException catch (e) {
    if (!e.isNetwork) rethrow;
    return DashboardData(
      await _localSummary(ref.read(appDatabaseProvider), orgId, days),
      offline: true,
    );
  }
});

Future<ReportSummary> _localSummary(AppDatabase db, String orgId, int days) async {
  final now = DateTime.now();
  final from = DateTime(now.year, now.month, now.day).subtract(Duration(days: days - 1));
  final audits = await (db.select(
    db.audits,
  )..where((t) => t.orgId.equals(orgId) & t.status.equals(AuditStatus.submitted))).get();
  final actions = await (db.select(
    db.correctiveActions,
  )..where((t) => t.orgId.equals(orgId))).get();
  return summarize(
    audits: [
      for (final a in audits)
        if (a.submittedAt != null)
          AuditRecord(
            submittedAt: a.submittedAt!,
            definition: FormDefinition.fromJson(jsonDecode(a.definition) as Map<String, Object?>),
            answers: decodeAnswers(a.answers),
            siteName: a.siteName,
            scorePercent: a.scorePercent,
            gradeLabel: a.gradeLabel,
            autoFailed: a.autoFailed,
          ),
    ],
    actions: [for (final c in actions) ActionRecord(status: c.status, dueDate: c.dueDate)],
    from: from,
    to: now.add(const Duration(minutes: 1)),
  );
}
