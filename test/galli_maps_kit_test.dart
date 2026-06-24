import 'package:flutter_test/flutter_test.dart';
import 'package:galli_maps_kit/galli_maps_kit_platform_interface.dart';
import 'package:galli_maps_kit/galli_maps_kit_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockGalliMapsKitPlatform
    with MockPlatformInterfaceMixin
    implements GalliMapsKitPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final GalliMapsKitPlatform initialPlatform = GalliMapsKitPlatform.instance;

  test('$MethodChannelGalliMapsKit is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelGalliMapsKit>());
  });
}
