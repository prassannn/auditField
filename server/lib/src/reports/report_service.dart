import 'package:audit_core/audit_core.dart';

import '../actions/action_service.dart';
import '../audits/audit_service.dart';
import '../auth/request_auth.dart';
import '../db/database.dart';

/// Dashboard numbers. The maths lives in audit_core's `summarize`, the same
/// function the phone uses offline, so both always agree.
class ReportService {
  ReportService(this._db);

  final Db _db;

  Future<Map<String, Object?>> summary(OrgAccess access, {int days = 30}) async {
    final now = DateTime.now().toUtc();
    final from = DateTime.utc(now.year, now.month, now.day).subtract(Duration(days: days - 1));
    final to = now.add(const Duration(minutes: 1));
    // The driver rejects unused parameters, so each query gets exactly its own.
    final scope = {'org': access.orgId, 'user': access.userId, 'admin': access.isAdmin};

    final audits = await _db.query(
      '''
      SELECT a.submitted_at, a.definition, a.answers, a.site_name, a.score_percent, a.grade_label, a.auto_failed
      FROM audits a
      WHERE a.org_id = @org AND a.status = 'submitted' AND a.deleted_at IS NULL
        AND a.submitted_at >= @from AND ${AuditService.visibleTo}''',
      {...scope, 'from': from},
    );

    final actions = await _db.query('''
      SELECT c.status, to_char(c.due_date, 'YYYY-MM-DD') AS due
      FROM corrective_actions c
      WHERE c.org_id = @org AND c.deleted_at IS NULL AND ${ActionService.visibleTo}''', scope);

    final result = summarize(
      audits: [
        for (final a in audits)
          AuditRecord(
            submittedAt: (a['submitted_at'] as DateTime).toLocal(),
            definition: FormDefinition.fromJson(Map<String, Object?>.from(a['definition'] as Map)),
            answers: Map<String, Object?>.from(a['answers'] as Map),
            siteName: a['site_name'] as String?,
            scorePercent: (a['score_percent'] as num?)?.toDouble(),
            gradeLabel: a['grade_label'] as String?,
            autoFailed: a['auto_failed'] as bool,
          ),
      ],
      actions: [
        for (final c in actions)
          ActionRecord(status: c['status'] as String, dueDate: c['due'] as String?),
      ],
      from: from.toLocal(),
      to: to.toLocal(),
    );
    return {'days': days, 'from': from, ...result.toJson()};
  }
}
