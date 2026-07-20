import 'dart:convert';

import 'package:galli_maps_kit/src/core/galli_client.dart';
import 'package:galli_maps_kit/src/core/galli_exception.dart';
import 'package:galli_maps_kit/src/features/location_preview/resolved_place.dart';
import 'package:http/http.dart' as http;

/// Resolves a coordinate to a human-readable place name/address.
///
/// Implementations are swappable so the backing endpoint can change without
/// touching [GalliLocationPreview] or its screen.
abstract interface class GalliReverseGeocoder {
  Future<ResolvedPlace> reverseGeocode({
    required double latitude,
    required double longitude,
  });
}

/// Default [GalliReverseGeocoder], backed by GalliMaps' reverse-geocoding
/// API: `GET /reverseGeoApi/reverse/generalReverse?accessToken&lat&lng`.
class GalliHttpReverseGeocoder implements GalliReverseGeocoder {
  GalliHttpReverseGeocoder({http.Client? client, Duration? timeout})
    : _client = client ?? http.Client(),
      _timeout = timeout ?? const Duration(seconds: 8);

  final http.Client _client;
  final Duration _timeout;

  static const _baseUrl = 'https://route-init.gallimap.com';
  static const _path = '/reverseGeoApi/reverse/generalReverse';

  @override
  Future<ResolvedPlace> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.parse('$_baseUrl$_path').replace(
      queryParameters: {
        'lat': '$latitude',
        'lng': '$longitude',
        'accessToken': GalliClient.instance.accessToken,
      },
    );

    final response = await _client.get(uri).timeout(_timeout);

    if (response.statusCode != 200) {
      throw GalliException(
        'Reverse geocoding failed with status ${response.statusCode}.',
      );
    }

    final decoded = jsonDecode(response.body);
    final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
    if (data is! Map<String, dynamic>) {
      throw const GalliException('Reverse geocoding response was empty.');
    }

    return ResolvedPlace.fromJson(data);
  }
}
