// Reading decoded JSON responses is naturally dynamic in API tests.
// ignore_for_file: avoid_dynamic_calls
@Tags(['e2e'])
library;

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

import 'api_client.dart';

void main() {
  group('FieldAudit API over HTTP', skip: e2eSkip, () {
    test('health check uses audit_core', () async {
      final (status, body) = await ApiClient().get('/health');
      expect(status, 200);
      expect(body['sampleForms'], contains('Fire safety walk'));
    });

    test('no token → 401 with a JSON error', () async {
      final (status, body) = await ApiClient().get('/v1/orgs');
      expect(status, 401);
      expect(body['error']['code'], 'unauthorized');
    });

    test('owner, inspector and outsider: each sees exactly what they should', () async {
      final owner = ApiClient();
      final inspector = ApiClient();
      final outsider = ApiClient();
      await owner.register('Owner');
      final inspectorSession = await inspector.register('Inspector');
      await outsider.register('Outsider');

      // Owner creates an org and becomes its owner.
      final (s1, org) = await owner.post('/v1/orgs', {'name': 'E2E Foods'});
      expect((s1, org['role']), (201, 'owner'));
      owner.orgId = inspector.orgId = outsider.orgId = org['id'] as String;

      // Owner adds the inspector by email.
      final (s2, member) = await owner.post('/v1/members', {
        'email': inspectorSession['user']['email'],
        'role': 'inspector',
      });
      expect((s2, member['role']), (201, 'inspector'));

      // Owner creates a site; the inspector can see it but can't create one.
      final (s3, site) = await owner.post('/v1/sites', {'name': 'Main kitchen'});
      expect(s3, 201);
      final (s4, sites) = await inspector.get('/v1/sites');
      expect((s4, (sites as List).single['name']), (200, 'Main kitchen'));
      final (s5, err) = await inspector.post('/v1/sites', {'name': 'Nope'});
      expect((s5, err['error']['code']), (403, 'forbidden'));

      // Someone outside the org gets nothing, even with the org id.
      final (s6, _) = await outsider.get('/v1/sites');
      expect(s6, 403);
      final (s7, _) = await outsider.get('/v1/sites/${site['id']}');
      expect(s7, 403);

      // /me lists the org with the right role.
      final (s8, me) = await inspector.get('/v1/auth/me');
      expect((s8, me['orgs'].single['role']), (200, 'inspector'));
    });

    test('forms: samples, inspector view, publish errors and sync', () async {
      final owner = ApiClient();
      await owner.register('FormOwner');
      final (_, org) = await owner.post('/v1/orgs', {'name': 'Forms Co'});
      owner.orgId = org['id'] as String;

      final (s1, samples) = await owner.post('/v1/forms/samples', {});
      expect((s1, (samples as List).length), (201, 2));

      final (s2, draft) = await owner.post('/v1/forms', {
        'definition': {'title': 'Empty'},
      });
      expect(s2, 201);
      final (s3, err) = await owner.post('/v1/forms/${draft['id']}/publish', {});
      expect((s3, err['error']['code']), (422, 'validation_failed'));
      expect(err['error']['details'], isNotEmpty);

      final (s4, sync) = await owner.get('/v1/sync');
      expect(s4, 200);
      expect(
        (sync['forms'] as List).map((f) => f['title']),
        unorderedEquals(['Fire safety walk', 'Kitchen hygiene']),
      );
      final since = sync['serverTime'] as String;
      final (s5, bad) = await owner.get('/v1/sync?since=yesterday');
      expect((s5, bad['error']['code']), (400, 'bad_request'));
      final (s6, _) = await owner.get('/v1/sync?since=${Uri.encodeQueryComponent(since)}');
      expect(s6, 200);
    });

    test('audit from a phone: upsert, photo upload (multipart), submit, download', () async {
      final owner = ApiClient();
      await owner.register('AuditOwner');
      final (_, org) = await owner.post('/v1/orgs', {'name': 'Audit Co'});
      owner.orgId = org['id'] as String;
      await owner.post('/v1/forms/samples', {});
      final (_, sync) = await owner.get('/v1/sync');
      final fire = (sync['forms'] as List).firstWhere((f) => f['title'] == 'Fire safety walk');

      final auditId = const Uuid().v4(); // fresh ids every run
      final (s1, audit) = await owner.send(
        'PUT',
        '/v1/audits/$auditId',
        body: {
          'formVersionId': fire['versionId'],
          'answers': {
            'exits_clear': 'Yes',
            'emergency_lights': 'Pass',
            'extinguisher_count': 0,
            'signature': 'sig',
          },
          'evidence': <String, Object?>{},
          'startedAt': '2026-11-25T08:00:00.000Z',
        },
      );
      expect((s1, audit['status']), (200, 'in_progress'));

      final photoId = const Uuid().v4();
      Future<int> upload() async {
        final request =
            http.MultipartRequest(
                'PUT',
                Uri.parse('$e2eBaseUrl/v1/audits/$auditId/attachments/$photoId'),
              )
              ..headers.addAll({
                'authorization': 'Bearer ${owner.accessToken}',
                'x-org-id': owner.orgId!,
              })
              ..fields.addAll({'fieldId': 'exits_clear', 'kind': 'photo'})
              ..files.add(
                http.MultipartFile.fromBytes(
                  'file',
                  [137, 80, 78, 71],
                  filename: 'p.png',
                  contentType: MediaType('image', 'png'),
                ),
              );
        return (await request.send()).statusCode;
      }

      expect(await upload(), 201);
      expect(await upload(), 200, reason: 'a retry is harmless');

      final (s2, done) = await owner.post('/v1/audits/$auditId/submit', {
        'expectedUpdatedAt': audit['updatedAt'],
      });
      expect((s2, done['gradeLabel']), (200, 'Excellent'));

      final image = await http.get(
        Uri.parse('$e2eBaseUrl/v1/attachments/$photoId'),
        headers: {'authorization': 'Bearer ${owner.accessToken}', 'x-org-id': owner.orgId!},
      );
      expect((image.statusCode, image.headers['content-type']), (200, 'image/png'));
      expect(image.bodyBytes, [137, 80, 78, 71]);
    });

    test('refresh gives a working new access token', () async {
      final client = ApiClient();
      final session = await client.register('Refresher');
      final (status, fresh) = await client.post('/v1/auth/refresh', {
        'refreshToken': session['refreshToken'],
      });
      expect(status, 200);
      client.accessToken = fresh['accessToken'] as String;
      final (s2, _) = await client.get('/v1/orgs');
      expect(s2, 200);
    });

    test('bad input gives 400, not a crash', () async {
      final client = ApiClient();
      final (s1, b1) = await client.send('POST', '/v1/auth/login', body: 'not json');
      expect((s1, b1['error']['code']), (400, 'bad_request'));
      await client.register('Bad');
      final (s2, _) = await client.send('GET', '/v1/sites', headers: {'x-org-id': 'nope'});
      expect(s2, 400);
    });

    test('CORS: preflight from a local web app is allowed', () async {
      final response = await http.Client().send(
        http.Request('OPTIONS', Uri.parse('$e2eBaseUrl/v1/orgs'))
          ..headers.addAll({
            'origin': 'http://localhost:51234',
            'access-control-request-method': 'GET',
          }),
      );
      expect(response.statusCode, 204);
      expect(response.headers['access-control-allow-origin'], 'http://localhost:51234');
    });
  });
}
