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

## Location Preview

`GalliLocationPreview.open()` pushes a full-screen, native map preview of a single point — no WebView. It shows a full-bleed pan/zoom map (MapLibre GL) with a pin marker, a floating bottom sheet with the resolved name/address, and Directions/Share actions that hand off to the GalliMaps app via `GalliAppLink`. A my-location button centers the camera on the device's current position (shown as a blue dot).

```dart
await GalliLocationPreview.open(
  context,
  latitude: 27.7172,
  longitude: 85.3240,
  name: 'Thamel, Kathmandu', // optional — shown immediately, doesn't block on geocoding
);
```

If `name`/`address` aren't supplied, the screen reverse-geocodes the coordinate in the background and fills them in once resolved, without blocking the map from rendering — the resolved name is also used as the label rendered below the marker on the map. If reverse geocoding fails or times out, the raw coordinates are shown instead. If the map fails to load (no or poor internet), a "Whoops!" retry state is shown in place of the map.

`GalliMapsKit.initialize()` must be called before `GalliLocationPreview.open()`.

### Parameters

| Parameter               | Type                   | Required | Description                                                                                                    |
|--------------------------|------------------------|----------|------------------------------------------------------------------------------------------------------------------|
| `context`                | `BuildContext`         | yes      | Used to push the full-screen route                                                                             |
| `latitude`               | `double`               | yes      | Latitude of the point. Must be in `[-90, 90]`                                                                  |
| `longitude`              | `double`               | yes      | Longitude of the point. Must be in `[-180, 180]`                                                               |
| `name`                   | `String`               | no       | Display name shown immediately, before reverse geocoding resolves                                              |
| `address`                | `String`               | no       | Pre-resolved address; skips reverse geocoding for the address line                                             |
| `reverseGeocoder`        | `GalliReverseGeocoder` | no       | Override the default reverse-geocoding implementation (mainly for tests)                                       |
| `showAppBar`             | `bool`                 | no       | Show a native `AppBar` instead of the floating top-left back button. Defaults to `false`                       |
| `showAppBarTitle`        | `bool`                 | no       | Show the resolved name/coordinate as the `AppBar` title, when `showAppBar` is `true`. Defaults to `true`        |
| `showGalliBranding`      | `bool`                 | no       | Show the GalliMaps logo watermark on the map. Defaults to `true`                                                |
| `markerImageUrl`         | `String`               | no       | Custom marker image URL; falls back to the bundled default pin on load failure                                 |
| `markerSize`             | `double`               | no       | On-screen marker height/width in logical pixels, regardless of the source image's resolution. Defaults to `44` |
| `titleColor`             | `Color`                | no       | Color of the title label rendered below the marker on the map. Defaults to `Color(0xFF212121)`                 |
| `directionsButtonStyle`  | `ButtonStyle`          | no       | Style overrides merged over the bottom sheet's default "Directions" button style                               |
| `shareButtonStyle`       | `ButtonStyle`          | no       | Style overrides merged over the bottom sheet's default "Share" button style                                    |

Throws `GalliException` if `GalliMapsKit.initialize()` hasn't been called, or if `latitude`/`longitude` are out of range or `NaN`.

### Multiple markers

`GalliLocationPreview.openMultiple()` pushes the same full-screen preview with any number of markers instead of one. On launch the camera animates to fit every marker in view; tapping a marker centers the camera on it and opens the bottom sheet with that marker's details (no sheet is shown until a marker is tapped). Directions/Share act on whichever marker is currently selected.

```dart
await GalliLocationPreview.openMultiple(
  context,
  markers: [
    GalliLocationMarker(
      latitude: 27.7172,
      longitude: 85.3240,
      name: 'Thamel, Kathmandu',
      address: 'Kathmandu-26, Kathmandu, Bagmati',
    ),
    GalliLocationMarker(latitude: 27.6710, longitude: 85.4298), // name/address reverse-geocoded lazily, on tap
  ],
);
```

Each `GalliLocationMarker` takes:

| Parameter   | Type     | Required | Description                                                                                          |
|-------------|----------|----------|--------------------------------------------------------------------------------------------------------|
| `latitude`  | `double` | yes      | Latitude of the point                                                                                |
| `longitude` | `double` | yes      | Longitude of the point                                                                                |
| `name`      | `String` | no       | Display name. If both `name` and `address` are supplied, this marker skips reverse geocoding entirely |
| `address`   | `String` | no       | Display address. Reverse-geocoded lazily — only when this marker is selected, not eagerly on launch  |

`openMultiple()` takes the same `reverseGeocoder`, `showAppBar`, `showAppBarTitle`, `showGalliBranding`, `markerSize`, `titleColor`, `directionsButtonStyle`, and `shareButtonStyle` parameters as `open()`, plus:

| Parameter        | Type                        | Required | Description                                                                 |
|-------------------|------------------------------|----------|-------------------------------------------------------------------------------|
| `markers`         | `List<GalliLocationMarker>` | yes      | The points to render. Must be non-empty                                     |
| `markerImageUrl`  | `String`                    | no       | Custom marker image URL applied to **every** marker (per-marker images aren't supported) |

Throws `GalliException` if `GalliMapsKit.initialize()` hasn't been called, if `markers` is empty, or if any marker's `latitude`/`longitude` are out of range or `NaN`.

### Platform setup

The map is rendered with [maplibre_gl](https://pub.dev/packages/maplibre_gl), which needs:

- **iOS** — a deployment target of iOS 13.0+ (set `platform :ios, '13.0'` in your app's `ios/Podfile`), and an `NSLocationWhenInUseUsageDescription` key in your app's `Info.plist` (required for the my-location dot; iOS crashes without it, independent of whether permission is actually granted).
- **Android** — `minSdkVersion` 21+. The `INTERNET` permission, `ACCESS_FINE_LOCATION`/`ACCESS_COARSE_LOCATION`, and the package-visibility `<queries>` needed for the Directions/Share hand-off ship in this plugin's own manifest and merge into your app automatically — no action needed.

This package does **not** request location permission itself — it assumes your app has already requested and been granted it before `GalliLocationPreview.open()` is called. Without that permission, the my-location dot and button simply won't do anything (no crash, no error).
