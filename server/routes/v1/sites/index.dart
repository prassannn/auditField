import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET  /v1/sites                    sites of the current org
/// POST /v1/sites {name, address?}   admins create one
Future<Response> onRequest(RequestContext context) async {
  final sites = context.read<SiteService>();
  switch (context.request.method) {
    case HttpMethod.get:
      return ok(await sites.list(await requireOrg(context)));
    case HttpMethod.post:
      final access = await requireOrg(context, minRole: Role.admin);
      final body = await readJsonObject(context);
      return created(
        await sites.create(
          access,
          name: requireString(body, 'name', maxLength: 120),
          address: optionalString(body, 'address', maxLength: 300),
        ),
      );
    default:
      throw const ApiError.methodNotAllowed();
  }
}
