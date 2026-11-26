import 'dart:convert';
import 'dart:typed_data';

import 'package:fieldaudit/features/audits/data/media_services.dart';

/// A real (tiny) PNG, so Image.memory can decode it in tests.
final tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

/// Camera and GPS stand-ins for tests.
class FakeMediaServices extends MediaServices {
  int photosTaken = 0;

  @override
  Future<({Uint8List bytes, String mime})?> takePhoto({bool fromGallery = false}) async {
    photosTaken++;
    return (bytes: tinyPng, mime: 'image/png');
  }

  @override
  Future<Map<String, Object?>> currentLocation() async => {
    'lat': 12.9716,
    'lng': 77.5946,
    'accuracy': 8,
    'at': '2026-11-25T10:00:00Z',
  };
}
