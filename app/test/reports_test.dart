import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:audit_core/audit_core.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';
import 'package:fieldaudit/features/audits/data/audit_repository.dart';
import 'package:fieldaudit/features/reports/audit_pdf.dart';

import 'support/fake_media.dart';
import 'support/fake_server.dart';
import 'support/test_app.dart';

AuditRow submittedAudit({
  String id = 'a1',
  DateTime? at,
  double score = 100,
  String grade = 'Excellent',
}) => AuditRow(
  id: id,
  orgId: 'org1',
  formId: 'f1',
  formVersionId: 'v1',
  formTitle: 'Fire safety walk',
  definition: jsonEncode(fireSafetyFormJson),
  siteName: 'Floor 2',
  status: AuditStatus.submitted,
  answers: jsonEncode({
    'exits_clear': 'Yes',
    'emergency_lights': 'Fail',
    'extinguisher_count': 0,
    'signature': 'sig-1',
    'gps': {'lat': 12.97, 'lng': 77.59, 'accuracy': 8},
  }),
  evidence: jsonEncode({
    'emergency_lights': {
      'comment': 'Bulb out on stairwell',
      'photoAttachmentIds': ['p-1'],
    },
  }),
  scorePercent: score,
  gradeLabel: grade,
  gradeColor: '#15803d',
  autoFailed: false,
  createdBy: 'u1',
  createdByName: 'Asha',
  startedAt: (at ?? DateTime.now()).subtract(const Duration(hours: 1)),
  updatedAt: at ?? DateTime.now(),
  submittedAt: at ?? DateTime.now(),
  dirty: false,
);

void main() {
  test('the PDF report builds with photos, signature and actions', () async {
    final bytes = await buildAuditPdf(
      audit: LocalAudit(submittedAudit()),
      actions: [
        ActionRow(
          id: 'x',
          orgId: 'org1',
          auditId: 'a1',
          title: 'Replace bulb',
          priority: 'high',
          status: 'open',
          createdBy: 'u1',
          createdByName: 'Asha',
          updatedAt: DateTime(2026),
          dirty: false,
          dueDate: '2026-11-30',
        ),
      ],
      loadImage: (id) async => tinyPng,
      // The real fonts, read straight from the files.
      theme: await pdfTheme((asset) async => ByteData.sublistView(File(asset).readAsBytesSync())),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1500));
  });

  group('dashboard', () {
    testWidgets('online: the server figures', (tester) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final summary = summarize(
        audits: [
          AuditRecord(
            submittedAt: DateTime.now(),
            definition: FormDefinition.fromJson(fireSafetyFormJson),
            answers: const {'exits_clear': 'Yes'},
            siteName: 'Floor 2',
            scorePercent: 87.5,
            gradeLabel: 'Good',
          ),
        ],
        actions: const [ActionRecord(status: 'open', dueDate: '2020-01-01')],
        from: DateTime.now().subtract(const Duration(days: 29)),
        to: DateTime.now().add(const Duration(days: 1)),
      );
      final server = FakeServer()
        ..on('GET /v1/auth/me', (_) => (200, meJson()))
        ..on('GET /v1/reports/summary', (r) {
          expect(r.queryParameters['days'], 30);
          return (200, summary.toJson());
        });
      await pumpTestApp(tester, server: server, storage: MemoryKeyValueStore(signedInStorage()));
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('87.5 %'), findsWidgets);
      expect(find.text('Overdue actions'), findsOneWidget);
      expect(find.textContaining('Offline'), findsNothing);
    });

    testWidgets('offline: the same maths on the audits stored on this phone', (tester) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final server = FakeServer()..on('GET /v1/auth/me', (_) => (200, meJson()));
      final container = await pumpTestApp(
        tester,
        server: server,
        storage: MemoryKeyValueStore(signedInStorage()),
      );
      final db = container.read(appDatabaseProvider);
      await db.into(db.audits).insert(submittedAudit(id: 'a1', score: 100, grade: 'Excellent'));
      await db
          .into(db.audits)
          .insert(
            submittedAudit(
              id: 'a2',
              score: 50,
              grade: 'Needs improvement',
            ).copyWith(siteName: const Value('Floor 3')),
          );
      server.offline = true;

      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('Offline: figures from the audits on this phone'), findsOneWidget);
      expect(find.text('75 %'), findsOneWidget, reason: 'average of 100 and 50');
      expect(find.text('Floor 3 (1)'), findsOneWidget, reason: 'weakest site first');
      expect(
        find.text('Emergency lighting working?'),
        findsOneWidget,
        reason: 'most failed question',
      );
    });
  });
}
