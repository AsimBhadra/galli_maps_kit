import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:galli_maps_kit/galli_maps_kit.dart';

void main() {
  test('throws GalliException when not initialized', () async {
    await expectLater(
      GalliAppLink.generate(latitude: 27.7172, longitude: 85.3240),
      throwsA(isA<GalliException>()),
    );
  });

  group('when initialized', () {
    setUpAll(() async {
      await GalliMapsKit.initialize(accessToken: 'test-token');
    });

    test('generates URL with correct structure for given coordinates', () async {
      final url = await GalliAppLink.generate(
        latitude: 27.7172,
        longitude: 85.3240,
        name: 'Thamel',
      );

      expect(url, startsWith('https://gtiles.gallimap.com/link/'));

      final uri = Uri.parse(url);
      final encoded = uri.queryParameters['data'];
      expect(encoded, isNotNull);

      final padded = encoded! + '=' * ((4 - encoded.length % 4) % 4);
      final decoded = utf8.decode(base64Url.decode(padded));
      final payload = jsonDecode(decoded) as Map<String, dynamic>;

      expect(payload['t'], equals('p'));
      expect(payload['n'], equals('Thamel'));
      expect(payload['l'], isA<String>());
      expect((payload['l'] as String).isNotEmpty, isTrue);
    });

    test('name defaults to Location when not provided', () async {
      final url = await GalliAppLink.generate(
        latitude: 27.7172,
        longitude: 85.3240,
      );

      final uri = Uri.parse(url);
      final encoded = uri.queryParameters['data']!;
      final padded = encoded + '=' * ((4 - encoded.length % 4) % 4);
      final decoded = utf8.decode(base64Url.decode(padded));
      final payload = jsonDecode(decoded) as Map<String, dynamic>;

      expect(payload['n'], equals('Location'));
    });
  });
}
