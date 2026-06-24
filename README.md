# galli_maps_kit

A Flutter plugin for the GalliMaps SDK — Nepal's mapping platform.

## Installation

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  galli_maps_kit: ^0.0.1
```

Then run:

```sh
flutter pub get
```

## Getting Started

Call `GalliMapsKit.initialize()` once at app startup before using any other API in this package:

```dart
import 'package:galli_maps_kit/galli_maps_kit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GalliMapsKit.initialize(accessToken: 'YOUR_ACCESS_TOKEN');
  runApp(const MyApp());
}
```

Throws a `GalliException` if the access token is empty.

## Deep Links

`GalliAppLink` generates a shareable URL that opens a specific map point inside the GalliMaps app, falling back to the Play Store or App Store if the app is not installed.

```dart
final url = await GalliAppLink.generate(
  latitude: 27.7172,
  longitude: 85.3240,
  name: 'Thamel, Kathmandu',
);
// https://gtiles.gallimap.com/link/?data=<encoded>
// Opens in GalliMaps app, or redirects to Play Store / App Store if not installed
```

`GalliMapsKit.initialize()` must be called before `GalliAppLink.generate()`.

### Parameters

| Parameter   | Type     | Required | Description                                      |
|-------------|----------|----------|--------------------------------------------------|
| `latitude`  | `double` | yes      | Latitude of the point                            |
| `longitude` | `double` | yes      | Longitude of the point                           |
| `name`      | `String` | no       | Display name for the point. Defaults to `Location` |
