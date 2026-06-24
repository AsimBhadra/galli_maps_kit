import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'galli_maps_kit_platform_interface.dart';

/// An implementation of [GalliMapsKitPlatform] that uses method channels.
class MethodChannelGalliMapsKit extends GalliMapsKitPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('galli_maps_kit');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }
}
