import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'galli_maps_kit_method_channel.dart';

abstract class GalliMapsKitPlatform extends PlatformInterface {
  /// Constructs a GalliMapsKitPlatform.
  GalliMapsKitPlatform() : super(token: _token);

  static final Object _token = Object();

  static GalliMapsKitPlatform _instance = MethodChannelGalliMapsKit();

  /// The default instance of [GalliMapsKitPlatform] to use.
  ///
  /// Defaults to [MethodChannelGalliMapsKit].
  static GalliMapsKitPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [GalliMapsKitPlatform] when
  /// they register themselves.
  static set instance(GalliMapsKitPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
