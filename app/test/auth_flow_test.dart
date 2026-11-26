import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fieldaudit/core/storage/key_value_store.dart';

import 'support/fake_server.dart';
import 'support/test_app.dart';

void main() {
  late FakeServer server;

  setUp(() => server = FakeServer());

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'asha@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'secret123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
  }

  testWidgets('signed out → the sign-in screen', (tester) async {
    await pumpTestApp(tester, server: server);
    expect(find.text('Welcome back.'), findsOneWidget);
    expect(server.requests, isEmpty, reason: 'no tokens, so nothing to ask the server');
  });

  testWidgets('sign in with one organization → straight into the app', (tester) async {
    server
      ..on('POST /v1/auth/login', (_) => (200, tokensJson))
      ..on('GET /v1/auth/me', (r) {
        expect(r.headers['Authorization'], 'Bearer access-1');
        return (200, meJson());
      });
    await pumpTestApp(tester, server: server);
    await signIn(tester);
    expect(find.text('No audits yet'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('wrong password shows the server message', (tester) async {
    server.on(
      'POST /v1/auth/login',
      (_) => (
        401,
        {
          'error': {'code': 'invalid_credentials', 'message': 'Email or password is incorrect.'},
        },
      ),
    );
    await pumpTestApp(tester, server: server);
    await signIn(tester);
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
  });

  testWidgets('no organization yet → create one → into the app', (tester) async {
    var orgs = <Map<String, Object?>>[];
    server
      ..on('POST /v1/auth/login', (_) => (200, tokensJson))
      ..on('GET /v1/auth/me', (_) => (200, meJson(orgs: orgs)))
      ..on('POST /v1/orgs', (r) {
        orgs = [
          {'id': 'org9', 'name': (r.data as Map)['name'], 'role': 'owner'},
        ];
        return (201, orgs.single);
      });
    await pumpTestApp(tester, server: server);
    await signIn(tester);
    expect(find.text('Choose an organization'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'New organization name'),
      'Spice Kitchen',
    );
    await tester.tap(find.text('Create organization'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Spice Kitchen'), findsOneWidget);
    expect(find.text('Your role: Owner'), findsOneWidget);
  });

  testWidgets('OFFLINE start: the saved profile opens the app without a server', (tester) async {
    server.offline = true;
    final storage = MemoryKeyValueStore({
      'auth.accessToken': 'access-1',
      'auth.refreshToken': 'refresh-1',
      'auth.orgId': 'org1',
      'auth.profile':
          '{"id":"u1","email":"asha@example.com","name":"Asha",'
          '"orgs":[{"id":"org1","name":"Acme Foods","role":"inspector"}]}',
    });
    await pumpTestApp(tester, server: server, storage: storage);
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Your role: Inspector'), findsOneWidget);
  });

  testWidgets('sign out forgets the tokens and returns to sign-in', (tester) async {
    server
      ..on('GET /v1/auth/me', (_) => (200, meJson()))
      ..on('POST /v1/auth/logout', (_) => (204, null));
    final storage = MemoryKeyValueStore({'auth.accessToken': 'a', 'auth.refreshToken': 'r'});
    await pumpTestApp(tester, server: server, storage: storage);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back.'), findsOneWidget);
    expect(storage.values, isEmpty);
    expect(server.calls, contains('POST /v1/auth/logout'));
  });
}
