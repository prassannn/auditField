import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../routes/health.dart' as health;

class _MockRequestContext extends Mock implements RequestContext;

void main() {
  test('GET /health answers with the sample form titles from audit_core', () async {
    final response = health.onRequest(_MockRequestContext());
    expect(response.statusCode, equals(HttpStatus.ok));
    expect(
      await response.json(),
      containsPair('sampleForms', ['Fire safety walk', 'Kitchen hygiene']),
    );
  });
}
