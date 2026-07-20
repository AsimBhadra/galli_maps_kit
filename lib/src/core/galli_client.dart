import 'package:galli_maps_kit/src/core/galli_exception.dart';

class GalliClient {
  GalliClient._();
  static final GalliClient _instance = GalliClient._();
  static GalliClient get instance => _instance;

  String? _accessToken;

  String get accessToken {
    if (_accessToken == null) {
      throw const GalliException(
        'GalliMapsKit is not initialized. Call GalliMapsKit.initialize() first.',
      );
    }
    return _accessToken!;
  }

  void setToken(String token) => _accessToken = token;

  bool get isInitialized => _accessToken != null;
}
