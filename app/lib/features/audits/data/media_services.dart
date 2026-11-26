import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

/// The phone's hardware, behind one class so tests can swap in fakes
/// (a test can't open a real camera).
class MediaServices {
  const MediaServices();

  /// A photo, resized so a 12-megapixel picture becomes ~300 KB.
  /// Null when the user cancels.
  Future<({Uint8List bytes, String mime})?> takePhoto({bool fromGallery = false}) async {
    final file = await ImagePicker().pickImage(
      source: fromGallery ? ImageSource.gallery : ImageSource.camera,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 75,
    );
    if (file == null) return null;
    return (bytes: await file.readAsBytes(), mime: file.mimeType ?? 'image/jpeg');
  }

  /// The current GPS position as an answer: {lat, lng, accuracy, at}.
  /// Throws a [LocationProblem] with a message the user can act on.
  Future<Map<String, Object?>> currentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationProblem('Turn on Location in your phone settings, then try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      throw const LocationProblem(
        'Location permission was refused. Allow it in Settings → Apps → FieldAudit.',
      );
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return {
      'lat': double.parse(p.latitude.toStringAsFixed(6)),
      'lng': double.parse(p.longitude.toStringAsFixed(6)),
      'accuracy': p.accuracy.round(),
      'at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}

class LocationProblem implements Exception {
  const LocationProblem(this.message);

  final String message;

  @override
  String toString() => message;
}

final mediaServicesProvider = Provider<MediaServices>((ref) => const MediaServices());
