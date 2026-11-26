import 'package:audit_core/audit_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';
import 'package:fieldaudit/features/auth/data/session.dart';
import 'package:fieldaudit/features/auth/session_controller.dart';
import 'package:fieldaudit/features/builder/builder_controller.dart';

import 'support/fake_server.dart';
import 'support/test_app.dart';
import 'support/test_database.dart';

void main() {
  group('BuilderController', () {
    late FakeServer server;
    late ProviderContainer container;
    late AppDatabase db;
    Map<String, Object?>? saved;

    setUp(() {
      saved = null;
      db = testDatabase();
      server = FakeServer()
        ..on(
          'GET /v1/forms/f1',
          (_) => (
            200,
            {
              'id': 'f1',
              'currentVersion': 0,
              'definition': {
                'title': 'Draft',
                'sections': [defaultSectionJson('s1')],
              },
            },
          ),
        )
        ..on('PUT /v1/forms/f1', (r) {
          saved = Map<String, Object?>.from((r.data as Map)['definition'] as Map);
          return (200, <String, Object?>{});
        })
        ..on(
          'POST /v1/forms/f1/publish',
          (_) => (200, {'currentVersion': 1, 'warnings': <Object>[]}),
        )
        ..on('GET /v1/sync', (_) => (200, emptySync));
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore(signedInStorage())),
          apiBaseUrlProvider.overrideWithValue('http://fake'),
          httpAdapterProvider.overrideWithValue(server),
          currentOrgProvider.overrideWithValue(
            const OrgMembership(id: 'org1', name: 'Acme', role: OrgRole.owner),
          ),
        ],
      );
    });
    tearDown(() async {
      container.dispose();
      await db.close();
    });

    Future<BuilderController> load() async {
      container.listen(builderControllerProvider('f1'), (_, _) {});
      await container.read(builderControllerProvider('f1').future);
      return container.read(builderControllerProvider('f1').notifier);
    }

    List<String> labels() => [
      for (final f in container.read(builderControllerProvider('f1')).value!.definition.inputFields)
        f.field.label,
    ];

    test('add, label, duplicate, move and delete questions', () async {
      final b = await load();
      final q1 = b.addField('s1', FieldType.yesNo);
      b.updateField({...b.field(q1)!, 'label': 'Exit clear?'});
      final q2 = b.addField('s1', FieldType.temperature);
      b.updateField({...b.field(q2)!, 'label': 'Chiller'});
      b.duplicateField(q1);
      expect(labels(), ['Exit clear?', 'Exit clear? (copy)', 'Chiller']);

      b.moveField('s1', 2, 0);
      expect(labels(), ['Chiller', 'Exit clear?', 'Exit clear? (copy)']);
      b.removeField(q1);
      expect(labels(), ['Chiller', 'Exit clear? (copy)']);
      expect(container.read(builderControllerProvider('f1')).value!.unsaved, isTrue);
    });

    test('switching scoring on adds the standard grade bands', () async {
      final b = await load();
      b.setFormInfo(scoring: true);
      expect(
        container.read(builderControllerProvider('f1')).value!.definition.gradeBands,
        hasLength(4),
      );
    });

    test('save sends the draft; publish then syncs the new version', () async {
      final b = await load();
      final q = b.addField('s1', FieldType.shortText);
      b.updateField({...b.field(q)!, 'label': 'Notes'});
      await b.publish();
      expect(((saved!['sections']! as List).single as Map)['fields'], hasLength(1));
      expect(
        server.calls,
        containsAllInOrder(['PUT /v1/forms/f1', 'POST /v1/forms/f1/publish', 'GET /v1/sync']),
      );
      final state = container.read(builderControllerProvider('f1')).value!;
      expect((state.unsaved, state.currentVersion), (false, 1));
    });
  });

  testWidgets('an admin builds and publishes a checklist', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Map<String, Object?>? definition;
    var published = false;
    final server = FakeServer()
      ..on('GET /v1/auth/me', (_) => (200, meJson()))
      ..on('GET /v1/forms', (_) => (200, <Object>[]))
      ..on('POST /v1/forms', (r) {
        definition = Map<String, Object?>.from((r.data as Map)['definition'] as Map);
        return (201, {'id': 'f9', 'title': definition!['title'], 'currentVersion': 0});
      })
      ..on(
        'GET /v1/forms/f9',
        (_) => (200, {'id': 'f9', 'currentVersion': 0, 'definition': definition}),
      )
      ..on('PUT /v1/forms/f9', (r) {
        definition = Map<String, Object?>.from((r.data as Map)['definition'] as Map);
        return (200, <String, Object?>{});
      })
      ..on('POST /v1/forms/f9/publish', (_) {
        published = true;
        return (200, {'currentVersion': 1, 'warnings': <Object>[]});
      });
    await pumpTestApp(tester, server: server, storage: MemoryKeyValueStore(signedInStorage()));

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Checklists'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Create or edit checklists'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New checklist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Warehouse check');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    // An empty section can't be published.
    expect(find.textContaining('publishing'), findsOneWidget);

    await tester.tap(find.text('Add question'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes / No'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Question'), 'Aisles clear?');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Aisles clear?'), findsOneWidget);
    expect(find.textContaining('publishing'), findsNothing);
    await tester.tap(find.text('Publish'));
    await tester.pumpAndSettle();

    expect(published, isTrue);
    expect(find.text('Published! Phones get it on their next sync.'), findsOneWidget);
    final field =
        (((definition!['sections']! as List).single as Map)['fields'] as List).single as Map;
    expect((field['type'], field['label'], field['required']), ('yes_no', 'Aisles clear?', true));
  });
}
