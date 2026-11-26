import 'dart:typed_data';

import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// PUT /v1/audits/<id>/attachments/<attachmentId>
/// multipart/form-data: file, fieldId, kind (photo|signature|action_proof), actionId?
Future<Response> onRequest(RequestContext context, String id, String attachmentId) async {
  if (context.request.method != HttpMethod.put) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context);
  // Refuse huge uploads BEFORE reading them into memory.
  final length = int.tryParse(context.request.headers['content-length'] ?? '');
  if (length != null && length > AuditService.maxUploadBytes + 64 * 1024) {
    throw const ApiError(413, 'too_large', 'Files can be at most 10 MB.');
  }
  final form = await context.request.formData();
  final file = form.files['file'] ?? (throw const ApiError.badRequest('"file" is required.'));
  final result = await context.read<AuditService>().putAttachment(
    access,
    requireUuid(id, 'audit'),
    requireUuid(attachmentId, 'attachment'),
    fieldId: form.fields['fieldId'] ?? (throw const ApiError.badRequest('"fieldId" is required.')),
    kind: form.fields['kind'] ?? 'photo',
    actionId: form.fields['actionId'],
    mime: file.contentType.mimeType,
    bytes: Uint8List.fromList(await file.readAsBytes()),
  );
  return result['alreadyUploaded'] == true ? ok(result) : created(result);
}
