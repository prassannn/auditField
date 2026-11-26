import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET / PATCH {name?, address?} / DELETE  /v1/sites/<id>
Future<Response> onRequest(RequestContext context, String id) async {
  final siteId = requireUuid(id, 'site');
  final sites = context.read<SiteService>();
  switch (context.request.method) {
    case HttpMethod.get:
      return ok(await sites.get(await requireOrg(context), siteId));
    case HttpMethod.patch:
      final access = await requireOrg(context, minRole: Role.admin);
      final body = await readJsonObject(context);
      return ok(
        await sites.update(
          access,
          siteId,
          name: optionalString(body, 'name', maxLength: 120),
          address: optionalString(body, 'address', maxLength: 300),
        ),
      );
    case HttpMethod.delete:
      await sites.delete(
        await requireOrg(context, minRole: Role.admin),
        siteId,
      );
      return noContent();
    default:
      throw const ApiError.methodNotAllowed();
  }
}
