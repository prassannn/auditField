import 'package:audit_core/audit_core.dart';
import 'package:dart_frog/dart_frog.dart';

/// GET /health : for uptime checks; also proves audit_core is available.
Response onRequest(RequestContext context) => Response.json(
  body: {
    'name': 'FieldAudit API',
    'status': 'ok',
    'sampleForms': [for (final f in sampleForms) f.title],
  },
);
