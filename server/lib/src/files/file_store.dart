import 'dart:io';
import 'dart:typed_data';

/// Where uploaded files are kept. Today: a folder on the server's disk.
/// An S3/MinIO version would implement the same three methods.
abstract interface class FileStore {
  Future<void> write(String key, Uint8List bytes);
  Future<Uint8List?> read(String key);
  Future<void> delete(String key);
}

class DiskFileStore implements FileStore {
  DiskFileStore(this.root);

  final String root;

  File _file(String key) {
    // Keys are built by us from UUIDs, but never trust a path blindly.
    if (key.contains('..') || key.startsWith('/')) throw ArgumentError('Bad storage key: $key');
    return File('$root/$key');
  }

  @override
  Future<void> write(String key, Uint8List bytes) async {
    final file = _file(key);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
  }

  @override
  Future<Uint8List?> read(String key) async {
    final file = _file(key);
    return file.existsSync() ? file.readAsBytes() : null;
  }

  @override
  Future<void> delete(String key) async {
    final file = _file(key);
    if (file.existsSync()) await file.delete();
  }
}
