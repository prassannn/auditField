import 'dart:io';

import 'package:dart_frog/dart_frog.dart';

import 'health.dart' as health;

/// GET / : the web app (from public/, after tool/build_web.sh), so phones'
/// browsers and the API share ONE address. Without a web build, it answers
/// like /health.
Future<Response> onRequest(RequestContext context) async {
  final index = File('public/index.html');
  if (!index.existsSync()) return health.onRequest(context);
  return Response(
    body: await index.readAsString(),
    headers: {'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-cache'},
  );
}
