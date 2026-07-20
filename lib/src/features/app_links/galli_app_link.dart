import 'dart:convert';

import 'package:google_polyline_algorithm/google_polyline_algorithm.dart';
import 'package:galli_maps_kit/src/core/galli_exception.dart';
import 'package:galli_maps_kit/src/core/galli_maps_kit.dart';

const _host = 'https://gtiles.gallimap.com';

/// A utility for generating shareable deep-links that open a map point
/// inside the GalliMaps app.
///
/// Requires [GalliMapsKit.initialize] to have been called first.
///
/// Example:
/// ```dart
/// final url = await GalliAppLink.generate(
///   latitude: 27.7172,
///   longitude: 85.3240,
///   name: 'Thamel, Kathmandu',
/// );
/// // → https://gtiles.gallimap.com/link/?data=<encoded>
/// ```
final class GalliAppLink {
  GalliAppLink._();

  static Future<String> generate({
    required double latitude,
    required double longitude,
    String? name,
  }) async {
    if (!GalliMapsKit.isInitialized) {
      throw const GalliException(
        'GalliMapsKit is not initialized. Call GalliMapsKit.initialize() first.',
      );
    }

    final effectiveName = (name == null || name.trim().isEmpty)
        ? 'Location'
        : name;

    final polyline = encodePolyline([
      [latitude, longitude],
    ]);

    final payload = <String, dynamic>{
      't': 'p',
      'l': polyline,
      'n': effectiveName,
    };

    final jsonStr = jsonEncode(payload);
    final encoded = base64Url.encode(utf8.encode(jsonStr)).replaceAll('=', '');

    return '$_host/link/?data=$encoded';
  }
}
