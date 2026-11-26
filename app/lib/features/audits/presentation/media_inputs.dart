import 'dart:async';
import 'dart:typed_data';

import 'package:audit_core/audit_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:signature/signature.dart';

import '../../../core/widgets/messages.dart';
import '../../../core/widgets/text_prompt.dart';
import '../conduct_controller.dart';
import '../data/attachment_repository.dart';
import '../data/media_services.dart';

/// Photo / signature / location / barcode questions.
class MediaInput extends ConsumerWidget {
  const MediaInput({super.key, required this.auditId, required this.field, required this.state});

  final String auditId;
  final AuditField field;
  final ConductState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(conductControllerProvider(auditId).notifier);
    final value = state.answers[field.id];
    return switch (field.type) {
      FieldType.photo => PhotoStrip(
        ids: controller.photoIdsOf(field.id),
        limit: field.photoLimit,
        readOnly: state.readOnly,
        onAdd: (bytes, mime) => controller.addPhoto(field, bytes, mime),
        onRemove: (id) => controller.removePhoto(field, id),
      ),
      FieldType.signature => _SignatureInput(
        attachmentId: value is String ? value : null,
        readOnly: state.readOnly,
        onSigned: (png) => controller.setSignature(field, png),
      ),
      FieldType.location => _LocationInput(
        value: value,
        readOnly: state.readOnly,
        onChanged: (v) => controller.setAnswer(field.id, v),
      ),
      FieldType.barcode => _BarcodeInput(
        value: value is String ? value : null,
        readOnly: state.readOnly,
        onChanged: (v) => controller.setAnswer(field.id, v),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

/// Evidence photos on any question that allows them ("allowPhoto").
class EvidencePhotos extends ConsumerWidget {
  const EvidencePhotos({
    super.key,
    required this.auditId,
    required this.field,
    required this.state,
  });

  final String auditId;
  final AuditField field;
  final ConductState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!field.allowPhoto || field.type == FieldType.photo) return const SizedBox.shrink();
    final controller = ref.read(conductControllerProvider(auditId).notifier);
    final ids = controller.photoIdsOf(field.id);
    if (state.readOnly && ids.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: PhotoStrip(
        ids: ids,
        limit: field.photoLimit,
        readOnly: state.readOnly,
        onAdd: (bytes, mime) => controller.addPhoto(field, bytes, mime),
        onRemove: (id) => controller.removePhoto(field, id),
      ),
    );
  }
}

/// A row of thumbnails + an "add photo" button (camera or gallery).
class PhotoStrip extends ConsumerWidget {
  const PhotoStrip({
    super.key,
    required this.ids,
    required this.limit,
    required this.onAdd,
    required this.onRemove,
    this.readOnly = false,
  });

  final List<String> ids;
  final int limit;
  final bool readOnly;
  final Future<void> Function(Uint8List bytes, String mime) onAdd;
  final Future<void> Function(String id) onRemove;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final fromGallery = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (fromGallery == null) return;
    try {
      final photo = await ref.read(mediaServicesProvider).takePhoto(fromGallery: fromGallery);
      if (photo != null) await onAdd(photo.bytes, photo.mime);
    } on Object catch (e) {
      if (context.mounted) showMessage(context, 'Could not get the photo: ${errorText(e)}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final id in ids)
          _Thumbnail(attachmentId: id, onRemove: readOnly ? null : () => onRemove(id)),
        if (!readOnly && ids.length < limit)
          SizedBox.square(
            dimension: 72,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => _add(context, ref),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined),
                  Text('Photo', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Thumbnail extends ConsumerWidget {
  const _Thumbnail({required this.attachmentId, this.onRemove});

  final String attachmentId;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(attachmentBytesProvider(attachmentId)).value;
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: GestureDetector(
            onTap: bytes == null
                ? null
                : () => showDialog<void>(
                    context: context,
                    builder: (_) => Dialog(child: InteractiveViewer(child: Image.memory(bytes))),
                  ),
            child: SizedBox.square(
              dimension: 72,
              child: bytes == null
                  ? const ColoredBox(color: Colors.black12)
                  : Image.memory(bytes, fit: BoxFit.cover, cacheWidth: 216, semanticLabel: 'Photo'),
            ),
          ),
        ),
        if (onRemove != null)
          Positioned(
            top: -6,
            right: -6,
            child: IconButton(
              tooltip: 'Remove photo',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.cancel, size: 20),
              onPressed: onRemove,
            ),
          ),
      ],
    );
  }
}

class _SignatureInput extends ConsumerWidget {
  const _SignatureInput({
    required this.attachmentId,
    required this.readOnly,
    required this.onSigned,
  });

  final String? attachmentId;
  final bool readOnly;
  final Future<void> Function(Uint8List? png) onSigned;

  Future<void> _sign(BuildContext context) async {
    final png = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => const SignaturePadScreen()),
    );
    if (png != null) await onSigned(png);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = attachmentId == null
        ? null
        : ref.watch(attachmentBytesProvider(attachmentId!)).value;
    if (attachmentId == null) {
      return OutlinedButton.icon(
        onPressed: readOnly ? null : () => _sign(context),
        icon: const Icon(Icons.draw_outlined),
        label: const Text('Sign'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 120,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(8),
          ),
          child: bytes == null ? null : Image.memory(bytes, semanticLabel: 'Signature'),
        ),
        if (!readOnly)
          Row(
            children: [
              TextButton(onPressed: () => _sign(context), child: const Text('Sign again')),
              TextButton(onPressed: () => onSigned(null), child: const Text('Clear')),
            ],
          ),
      ],
    );
  }
}

/// Full-screen pad: sign with a finger, then Save → PNG bytes.
class SignaturePadScreen extends StatefulWidget {
  const SignaturePadScreen({super.key});

  @override
  State<SignaturePadScreen> createState() => _SignaturePadScreenState();
}

class _SignaturePadScreenState extends State<SignaturePadScreen> {
  final _pad = SignatureController(penStrokeWidth: 3, exportBackgroundColor: Colors.white);

  @override
  void dispose() {
    _pad.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_pad.isEmpty) return;
    final png = await _pad.toPngBytes();
    if (mounted) Navigator.of(context).pop(png);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign here'),
        actions: [
          TextButton(onPressed: _pad.clear, child: const Text('Clear')),
          FilledButton(onPressed: _save, child: const Text('Save')),
          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.outline),
          ),
          child: Signature(controller: _pad, backgroundColor: Colors.white),
        ),
      ),
    );
  }
}

class _LocationInput extends ConsumerStatefulWidget {
  const _LocationInput({required this.value, required this.readOnly, required this.onChanged});

  final Object? value;
  final bool readOnly;
  final ValueChanged<Object?> onChanged;

  @override
  ConsumerState<_LocationInput> createState() => _LocationInputState();
}

class _LocationInputState extends ConsumerState<_LocationInput> {
  bool _busy = false;

  Future<void> _locate() async {
    setState(() => _busy = true);
    try {
      widget.onChanged(await ref.read(mediaServicesProvider).currentLocation());
    } on Object catch (e) {
      if (mounted) showMessage(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.value;
    final text = v is Map ? '${v['lat']}, ${v['lng']}  (±${v['accuracy']} m)' : null;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        if (text != null) Text(text),
        if (!widget.readOnly)
          OutlinedButton.icon(
            onPressed: _busy ? null : _locate,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: Text(text == null ? 'Use my location' : 'Update'),
          ),
      ],
    );
  }
}

class _BarcodeInput extends StatelessWidget {
  const _BarcodeInput({required this.value, required this.readOnly, required this.onChanged});

  final String? value;
  final bool readOnly;
  final ValueChanged<Object?> onChanged;

  Future<void> _scan(BuildContext context) async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => const BarcodeScanScreen()),
    );
    if (code != null && code.trim().isNotEmpty) onChanged(code.trim());
  }

  Future<void> _type(BuildContext context) async {
    final code = await promptText(context, title: 'Enter the code', initial: value);
    if (code != null) onChanged(code.trim().isEmpty ? null : code.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        if (value != null) Chip(avatar: const Icon(Icons.qr_code_2, size: 18), label: Text(value!)),
        if (!readOnly) ...[
          OutlinedButton.icon(
            onPressed: () => _scan(context),
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(value == null ? 'Scan' : 'Scan again'),
          ),
          TextButton(onPressed: () => _type(context), child: const Text('Type it')),
        ],
      ],
    );
  }
}

/// Camera view that closes itself with the first code it reads.
class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Point at a barcode or QR code')),
      body: MobileScanner(
        onDetect: (capture) {
          final code = capture.barcodes.firstOrNull?.rawValue;
          if (_done || code == null) return;
          _done = true;
          Navigator.of(context).pop(code);
        },
        errorBuilder: (context, error) => EmptyState(
          icon: Icons.no_photography_outlined,
          title: "Can't use the camera",
          message: 'Allow camera access for FieldAudit, or go back and type the code.',
        ),
      ),
    );
  }
}
