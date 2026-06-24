import 'package:galli_maps_kit/src/core/galli_client.dart';
import 'package:galli_maps_kit/src/core/galli_exception.dart';

class GalliMapsKit {
  GalliMapsKit._();

  static bool get isInitialized => GalliClient.instance.isInitialized;

  static Future<void> initialize({required String accessToken}) async {
    if (accessToken.trim().isEmpty) {
      throw const GalliException('Access token cannot be empty.');
    }

    GalliClient.instance.setToken(accessToken.trim());
  }
}
