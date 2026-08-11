import 'dart:async';
import 'dart:typed_data' show Uint8List;
import 'dart:ui' as ui show instantiateImageCodec;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_svg/svg.dart';
import 'package:galli_maps_kit/src/features/location_preview/galli_location_marker.dart';
import 'package:galli_maps_kit/src/features/location_preview/location_preview_strings.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre_gl/maplibre_gl.dart';

/// GalliMaps brand color, used for the "Try again" action.
const Color _primaryColor = Color(0xFFEE6621);

/// Read-only pan/zoom map surface for [GalliLocationPreview].
///
/// Renders a single MapLibre GL (native, no WebView) map with a fixed marker
/// per entry in [markers]. Adapted from GalliMaps app's `GalliMapWidget` +
/// `ViewLocationController` (MapLibreMap config + reverse-geocode-on-style-
/// loaded pattern), simplified to drop the app's Riverpod/theme/asset
/// dependencies that this package doesn't have.
class GalliLocationPreviewMap extends StatefulWidget {
  const GalliLocationPreviewMap({
    required this.markers,
    required this.titles,
    this.selectedIndex,
    this.onMarkerTapped,
    this.titleColor = const Color(0xFF212121),
    this.markerImageUrl,
    this.markerSize = 44,
    this.showGalliBranding = true,
    this.bottomOverlayPadding = 16,
    super.key,
  });

  /// The markers to render. Must be non-empty.
  final List<GalliLocationMarker> markers;

  /// Label rendered below each marker, index-aligned with [markers]. A null
  /// or empty entry hides that marker's label (e.g. its name hasn't been
  /// reverse-geocoded yet). Must be the same length as [markers].
  final List<String?> titles;

  /// Index into [markers] that is currently selected, or null if none is
  /// selected. The camera re-centers on it whenever this changes.
  final int? selectedIndex;

  /// Color of every label in [titles].
  final Color titleColor;

  /// Called with the tapped marker's index into [markers].
  final ValueChanged<int>? onMarkerTapped;

  /// URL of a custom marker image to use instead of the bundled default
  /// (`assets/default-marker.png`) for every marker. Falls back to the
  /// default on load failure.
  final String? markerImageUrl;

  /// On-screen marker height/width, in logical pixels. The source image
  /// (default or custom) is scaled to fit this regardless of its native
  /// resolution, so a large custom image never overwhelms the map.
  final double markerSize;

  /// Whether to overlay the GalliMaps logo watermark on the map.
  final bool showGalliBranding;

  /// Extra space to reserve above the bottom edge for the branding
  /// watermark, my-location button, and camera-bounds padding, so they
  /// aren't covered by (or don't collide with) an overlaid bottom sheet.
  final double bottomOverlayPadding;

  @override
  State<GalliLocationPreviewMap> createState() =>
      _GalliLocationPreviewMapState();
}

class _GalliLocationPreviewMapState extends State<GalliLocationPreviewMap> {
  static const _lightStyleUrl =
      'https://map-init.gallimap.com/styles/light/style.json';
  static const _darkStyleUrl =
      'https://map-init.gallimap.com/styles/dark/style.json';
  static const _initialZoom = 16.0;
  static const _styleLoadTimeout = Duration(seconds: 12);
  static const _defaultMarkerAsset = 'assets/default-marker.png';
  static const _markerImageId = 'galli-location-preview-marker';
  static const _markerAddMaxAttempts = 5;
  static const _markerAddRetryDelay = Duration(milliseconds: 300);
  static const _boundsPadding = 48.0;
  static const _boundsTopPadding = 96.0;

  MapLibreMapController? _controller;
  Timer? _loadTimeoutTimer;
  bool _hasError = false;
  int _reloadKey = 0;
  List<Symbol?>? _symbols;

  bool get _hasMultipleMarkers => widget.markers.length > 1;

  LatLng _latLngOf(int index) {
    final marker = widget.markers[index];
    return LatLng(marker.latitude, marker.longitude);
  }

  /// Initial camera target: the single marker if there's only one (so the
  /// pre-style-loaded frame matches exactly what it always did), otherwise
  /// the centroid of all markers as a reasonable placeholder until
  /// [_fitBounds] snaps to the real bounds once the style loads.
  LatLng get _initialTarget {
    if (!_hasMultipleMarkers) return _latLngOf(0);
    var latSum = 0.0;
    var lngSum = 0.0;
    for (final marker in widget.markers) {
      latSum += marker.latitude;
      lngSum += marker.longitude;
    }
    return LatLng(latSum / widget.markers.length, lngSum / widget.markers.length);
  }

  static String _styleUrlFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkStyleUrl : _lightStyleUrl;

  static String _colorToHex(Color color) {
    final argb = color.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _armLoadTimeout();
  }

  @override
  void dispose() {
    _loadTimeoutTimer?.cancel();
    _controller?.onSymbolTapped.remove(_handleSymbolTapped);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant GalliLocationPreviewMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex) {
      _animateToSelected();
    }
    // Diffed and updated one symbol at a time: the plugin's annotation
    // manager re-uploads the *entire* symbol layer's GeoJSON data on every
    // update, which makes every marker on screen flicker briefly. Touching
    // only the markers whose label actually changed keeps that flicker from
    // firing on every selection change.
    for (var i = 0; i < widget.titles.length; i++) {
      if (widget.titles[i] != oldWidget.titles[i] ||
          widget.titleColor != oldWidget.titleColor) {
        _updateSymbolTitle(i, widget.titles[i]);
      }
    }
  }

  Future<void> _animateToSelected() async {
    final index = widget.selectedIndex;
    final controller = _controller;
    if (index == null || controller == null) return;
    try {
      await controller.animateCamera(CameraUpdate.newLatLng(_latLngOf(index)));
    } catch (_) {
      // Non-fatal: leave the map where it is.
    }
  }

  Future<void> _updateSymbolTitle(int index, String? title) async {
    final controller = _controller;
    final symbols = _symbols;
    if (controller == null || symbols == null) return;
    final symbol = symbols[index];
    if (symbol == null) return;
    final hasTitle = title != null && title.isNotEmpty;
    try {
      await controller.updateSymbol(
        symbol,
        SymbolOptions(
          textField: hasTitle ? title : '',
          textAnchor: 'top',
          textOffset: const Offset(0, 0),
          textSize: 13,
          textColor: _colorToHex(widget.titleColor),
          textHaloColor: '#FFFFFF',
          textHaloWidth: 1.2,
        ),
      );
    } catch (_) {
      // Non-fatal: the marker icon itself is unaffected.
    }
  }

  void _armLoadTimeout() {
    _loadTimeoutTimer?.cancel();
    _loadTimeoutTimer = Timer(_styleLoadTimeout, () {
      if (mounted && _controller == null) {
        setState(() => _hasError = true);
      }
    });
  }

  void _retry() {
    setState(() {
      _hasError = false;
      _controller = null;
      _symbols = null;
      _reloadKey++;
    });
    _armLoadTimeout();
  }

  Future<void> _onStyleLoaded() async {
    _loadTimeoutTimer?.cancel();
    final controller = _controller;
    if (controller == null || !mounted) return;
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    try {
      final bytes = await _loadMarkerBytes();
      final iconSize = await _iconSizeFor(bytes, devicePixelRatio);
      await _addMarkersWithRetry(controller, bytes, iconSize);
    } catch (_) {
      // Non-fatal: the map itself still rendered even if the markers didn't.
    }
    if (_hasMultipleMarkers) {
      await _fitBounds(controller);
    }
  }

  /// Registers the shared marker image and places every marker symbol,
  /// retrying briefly on failure.
  ///
  /// Immediately after `onStyleLoaded` fires, the native style can still
  /// briefly report itself as not fully ready (sprite/glyph resources still
  /// resolving), which makes a same-tick `addImage` call fail. A short
  /// retry loop absorbs that race instead of silently dropping the markers.
  Future<void> _addMarkersWithRetry(
    MapLibreMapController controller,
    Uint8List bytes,
    double iconSize,
  ) async {
    for (var attempt = 1; attempt <= _markerAddMaxAttempts; attempt++) {
      try {
        await controller.addImage(_markerImageId, bytes);

        final options = <SymbolOptions>[
          for (var i = 0; i < widget.markers.length; i++)
            _symbolOptionsFor(i, iconSize),
        ];

        final symbols = await controller.addSymbols(options, [
          for (var i = 0; i < widget.markers.length; i++) {'index': i},
        ]);
        _symbols = symbols;
        return;
      } catch (_) {
        if (attempt == _markerAddMaxAttempts) rethrow;
        await Future<void>.delayed(_markerAddRetryDelay);
      }
    }
  }

  SymbolOptions _symbolOptionsFor(int index, double iconSize) {
    final title = widget.titles[index];
    final showsTitle = title != null && title.isNotEmpty;
    return SymbolOptions(
      geometry: _latLngOf(index),
      iconImage: _markerImageId,
      iconSize: iconSize,
      iconAnchor: 'bottom',
      textField: showsTitle ? title : null,
      textAnchor: showsTitle ? 'top' : null,
      textOffset: showsTitle ? const Offset(0, 0) : null,
      textSize: showsTitle ? 13 : null,
      textColor: showsTitle ? _colorToHex(widget.titleColor) : null,
      textHaloColor: showsTitle ? '#FFFFFF' : null,
      textHaloWidth: showsTitle ? 1.2 : null,
    );
  }

  /// Animates the camera so every marker in [widget.markers] is visible,
  /// padding the bounds so markers don't sit flush against the screen edges
  /// or under an overlaid bottom sheet.
  Future<void> _fitBounds(MapLibreMapController controller) async {
    var minLat = widget.markers.first.latitude;
    var maxLat = minLat;
    var minLng = widget.markers.first.longitude;
    var maxLng = minLng;
    for (final marker in widget.markers.skip(1)) {
      if (marker.latitude < minLat) minLat = marker.latitude;
      if (marker.latitude > maxLat) maxLat = marker.latitude;
      if (marker.longitude < minLng) minLng = marker.longitude;
      if (marker.longitude > maxLng) maxLng = marker.longitude;
    }
    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
    try {
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          bounds,
          left: _boundsPadding,
          top: _boundsTopPadding,
          right: _boundsPadding,
          bottom: widget.bottomOverlayPadding + _boundsPadding,
        ),
      );
    } catch (_) {
      // Non-fatal: leave the map at its initial camera position.
    }
  }

  /// Computes the `iconSize` multiplier that renders [bytes] at
  /// [GalliLocationPreviewMap.markerSize] logical pixels on screen,
  /// regardless of the source image's native resolution.
  Future<double> _iconSizeFor(Uint8List bytes, double devicePixelRatio) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final maxDimension = frame.image.width > frame.image.height
        ? frame.image.width
        : frame.image.height;
    frame.image.dispose();
    if (maxDimension <= 0) return 1.0;
    return (widget.markerSize * devicePixelRatio) / maxDimension;
  }

  Future<Uint8List> _loadMarkerBytes() async {
    final customUrl = widget.markerImageUrl;
    if (customUrl != null && customUrl.isNotEmpty) {
      try {
        final response = await http
            .get(Uri.parse(customUrl))
            .timeout(const Duration(seconds: 8));
        if (response.statusCode == 200) {
          return response.bodyBytes;
        }
      } catch (_) {
        // Fall through to the bundled default marker below.
      }
    }
    final data = await rootBundle.load(
      'packages/galli_maps_kit/$_defaultMarkerAsset',
    );
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  void _handleSymbolTapped(Symbol symbol) {
    final index = symbol.data?['index'] as int?;
    if (index != null) widget.onMarkerTapped?.call(index);
  }

  /// Centers the camera on the device's current location.
  ///
  /// Assumes the host app has already requested and been granted location
  /// permission — this package doesn't request it itself.
  Future<void> _onMyLocationPressed() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      LatLng? position = await controller.requestMyLocationLatLng();
      // The location layer may not have a fix ready yet; give it a brief
      // moment and try once more.
      if (position == null) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        position = await controller.requestMyLocationLatLng();
      }
      if (position == null) return;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(position, _initialZoom),
      );
    } catch (_) {
      // Non-fatal: leave the map where it is.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return _NoInternetError(onRetry: _retry);
    }

    final brightness = Theme.of(context).brightness;

    return Stack(
      children: [
        MapLibreMap(
          key: ValueKey('$_reloadKey-$brightness'),
          styleString: _styleUrlFor(brightness),
          initialCameraPosition: CameraPosition(
            target: _initialTarget,
            zoom: _initialZoom,
          ),
          myLocationEnabled: true,
          myLocationRenderMode: MyLocationRenderMode.normal,
          compassViewPosition: CompassViewPosition.topRight,
          onMapCreated: (controller) {
            _controller = controller;
            controller.onSymbolTapped.add(_handleSymbolTapped);
          },
          onStyleLoadedCallback: _onStyleLoaded,
        ),
        if (widget.showGalliBranding)
          Positioned(
            left: 16,
            bottom: widget.bottomOverlayPadding,
            child: SvgPicture.asset(
              'assets/galli-app-full-icon.svg',
              package: 'galli_maps_kit',
              height: 32,
              width: 32,
            ),
          ),
        Positioned(
          right: 16,
          bottom: widget.bottomOverlayPadding,
          child: _MyLocationButton(onPressed: _onMyLocationPressed),
        ),
      ],
    );
  }
}

class _MyLocationButton extends StatelessWidget {
  const _MyLocationButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: GalliLocationPreviewStrings.myLocationTooltip,
      child: Material(
        color: colors.surface,
        shape: const CircleBorder(),
        elevation: 3,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Icon(Icons.my_location, color: colors.onSurface),
          ),
        ),
      ),
    );
  }
}

/// Shown in place of the map when it fails to load — almost always because
/// of no or poor internet connectivity.
class _NoInternetError extends StatelessWidget {
  const _NoInternetError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ColoredBox(
      color: colors.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _CloudOffIllustration(),
              const SizedBox(height: 24),
              Text(
                GalliLocationPreviewStrings.noInternetTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                GalliLocationPreviewStrings.noInternetMessage,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: onRetry,
                  child: const Text(GalliLocationPreviewStrings.tryAgain),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A cloud-with-a-"no wifi"-badge illustration built from Material icons
/// (no bundled art needed) for [_NoInternetError].
class _CloudOffIllustration extends StatelessWidget {
  const _CloudOffIllustration();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.cloud_off_outlined, size: 88, color: colors.outline),
          Positioned(
            right: 2,
            top: 2,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.wifi_off, size: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
