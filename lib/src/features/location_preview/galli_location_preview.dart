import 'package:flutter/material.dart';
import 'package:galli_maps_kit/src/core/galli_exception.dart';
import 'package:galli_maps_kit/src/core/galli_maps_kit.dart';
import 'package:galli_maps_kit/src/features/location_preview/galli_reverse_geocoder.dart';
import 'package:galli_maps_kit/src/features/location_preview/location_preview_screen.dart';

/// A full-screen, native (no WebView) preview of a single map point:
/// full-bleed pan/zoom map with a fixed pin, a floating bottom sheet with
/// the resolved name/address, and Directions/Share hand-off into the
/// GalliMaps app.
///
/// Requires [GalliMapsKit.initialize] to have been called first.
///
/// Example:
/// ```dart
/// await GalliLocationPreview.open(
///   context,
///   latitude: 27.7172,
///   longitude: 85.3240,
///   name: 'Thamel, Kathmandu',
/// );
/// ```
final class GalliLocationPreview {
  GalliLocationPreview._();

  /// Pushes the preview screen.
  ///
  /// [showAppBar] controls whether an [AppBar] is rendered at all; it
  /// defaults to false since the bottom sheet has its own close button.
  /// [showAppBarTitle] controls whether that [AppBar] (when shown) displays
  /// the resolved name/coordinate as its title.
  ///
  /// [showGalliBranding] toggles the GalliMaps logo watermark on the map.
  ///
  /// [markerImageUrl] overrides the bundled default pin marker with a
  /// custom image loaded from that URL; falls back to the default marker
  /// if null or if the image fails to load. [markerSize] is the on-screen
  /// height/width (in logical pixels) the marker is scaled to, regardless
  /// of the source image's native resolution. [titleColor] colors the
  /// title label rendered below the marker on the map.
  static Future<void> open(
    BuildContext context, {
    required double latitude,
    required double longitude,
    String? name,
    String? address,
    GalliReverseGeocoder? reverseGeocoder,
    bool showAppBar = false,
    bool showAppBarTitle = true,
    bool showGalliBranding = true,
    String? markerImageUrl,
    double markerSize = 44,
    Color titleColor = const Color(0xFF212121),
  }) async {
    if (!GalliMapsKit.isInitialized) {
      throw const GalliException(
        'GalliMapsKit is not initialized. Call GalliMapsKit.initialize() first.',
      );
    }
    if (latitude.isNaN || latitude < -90 || latitude > 90) {
      throw const GalliException(
        'latitude must be a finite number between -90 and 90.',
      );
    }
    if (longitude.isNaN || longitude < -180 || longitude > 180) {
      throw const GalliException(
        'longitude must be a finite number between -180 and 180.',
      );
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocationPreviewScreen(
          latitude: latitude,
          longitude: longitude,
          name: name,
          address: address,
          reverseGeocoder: reverseGeocoder,
          showAppBar: showAppBar,
          showAppBarTitle: showAppBarTitle,
          showGalliBranding: showGalliBranding,
          markerImageUrl: markerImageUrl,
          markerSize: markerSize,
          titleColor: titleColor,
        ),
      ),
    );
  }
}
