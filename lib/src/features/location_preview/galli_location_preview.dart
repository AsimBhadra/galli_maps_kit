import 'package:flutter/material.dart';
import 'package:galli_maps_kit/src/core/galli_exception.dart';
import 'package:galli_maps_kit/src/core/galli_maps_kit.dart';
import 'package:galli_maps_kit/src/features/location_preview/galli_location_marker.dart';
import 'package:galli_maps_kit/src/features/location_preview/galli_reverse_geocoder.dart';
import 'package:galli_maps_kit/src/features/location_preview/location_preview_screen.dart';

/// A full-screen, native (no WebView) preview of one or more map points:
/// full-bleed pan/zoom map with a fixed pin per point, a floating bottom
/// sheet with the resolved name/address, and Directions/Share hand-off into
/// the GalliMaps app.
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

  /// Pushes the preview screen for a single map point.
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
  ///
  /// [directionsButtonStyle] and [shareButtonStyle] are merged over the
  /// bottom sheet's default button styling, so any unset properties (color,
  /// shape, padding, elevation, text style, ...) fall back to the default.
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
    ButtonStyle? directionsButtonStyle,
    ButtonStyle? shareButtonStyle,
  }) {
    _assertLatLng(latitude, longitude);

    return openMultiple(
      context,
      markers: [
        GalliLocationMarker(
          latitude: latitude,
          longitude: longitude,
          name: name,
          address: address,
        ),
      ],
      reverseGeocoder: reverseGeocoder,
      showAppBar: showAppBar,
      showAppBarTitle: showAppBarTitle,
      showGalliBranding: showGalliBranding,
      markerImageUrl: markerImageUrl,
      markerSize: markerSize,
      titleColor: titleColor,
      directionsButtonStyle: directionsButtonStyle,
      shareButtonStyle: shareButtonStyle,
    );
  }

  /// Pushes the preview screen for multiple map points.
  ///
  /// [markers] must be non-empty. The camera fits all markers on first
  /// launch; tapping a marker centers the camera on it and opens the
  /// bottom sheet with its details (resolved via reverse geocoding when a
  /// marker doesn't already carry both a [GalliLocationMarker.name] and
  /// [GalliLocationMarker.address]). No sheet is shown until a marker is
  /// tapped.
  ///
  /// [markerImageUrl] applies to every marker; per-marker marker images
  /// aren't supported. See [open] for the remaining parameters.
  static Future<void> openMultiple(
    BuildContext context, {
    required List<GalliLocationMarker> markers,
    GalliReverseGeocoder? reverseGeocoder,
    bool showAppBar = false,
    bool showAppBarTitle = true,
    bool showGalliBranding = true,
    String? markerImageUrl,
    double markerSize = 44,
    Color titleColor = const Color(0xFF212121),
    ButtonStyle? directionsButtonStyle,
    ButtonStyle? shareButtonStyle,
  }) async {
    if (!GalliMapsKit.isInitialized) {
      throw const GalliException(
        'GalliMapsKit is not initialized. Call GalliMapsKit.initialize() first.',
      );
    }
    if (markers.isEmpty) {
      throw const GalliException('markers must not be empty.');
    }
    for (final marker in markers) {
      _assertLatLng(marker.latitude, marker.longitude);
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocationPreviewScreen(
          markers: markers,
          reverseGeocoder: reverseGeocoder,
          showAppBar: showAppBar,
          showAppBarTitle: showAppBarTitle,
          showGalliBranding: showGalliBranding,
          markerImageUrl: markerImageUrl,
          markerSize: markerSize,
          titleColor: titleColor,
          directionsButtonStyle: directionsButtonStyle,
          shareButtonStyle: shareButtonStyle,
        ),
      ),
    );
  }

  static void _assertLatLng(double latitude, double longitude) {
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
  }
}
