import 'dart:developer' show log;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:galli_maps_kit/src/core/galli_exception.dart';
import 'package:galli_maps_kit/src/features/app_links/galli_app_link.dart';
import 'package:galli_maps_kit/src/features/location_preview/galli_location_marker.dart';
import 'package:galli_maps_kit/src/features/location_preview/galli_reverse_geocoder.dart';
import 'package:galli_maps_kit/src/features/location_preview/location_preview_map.dart';
import 'package:galli_maps_kit/src/features/location_preview/location_preview_strings.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// GalliMaps brand color, used for the primary "Directions" action.
const Color _primaryColor = Color(0xFFEE6621);

/// Full-screen, read-only preview of one or more map points: full-bleed
/// pan/zoom map with a fixed pin per marker, and a floating bottom sheet
/// showing the resolved name/address plus Directions/Share hand-off into
/// the GalliMaps app. Pushed via `GalliLocationPreview.open` /
/// `GalliLocationPreview.openMultiple`.
///
/// With a single marker, its bottom sheet is shown immediately. With
/// multiple markers, the camera fits all of them on load and no sheet is
/// shown until one is tapped.
class LocationPreviewScreen extends StatefulWidget {
  LocationPreviewScreen({
    required this.markers,
    this.reverseGeocoder,
    this.showAppBar = false,
    this.showAppBarTitle = true,
    this.showGalliBranding = true,
    this.markerImageUrl,
    this.markerSize = 44,
    this.titleColor = const Color(0xFF212121),
    this.directionsButtonStyle,
    this.shareButtonStyle,
    super.key,
  }) : assert(markers.isNotEmpty, 'markers must not be empty.');

  final List<GalliLocationMarker> markers;

  /// Overridable seam for DI/testing; defaults to [GalliHttpReverseGeocoder].
  final GalliReverseGeocoder? reverseGeocoder;

  /// Whether to render an [AppBar] at all.
  final bool showAppBar;

  /// Whether the [AppBar] (when [showAppBar] is true) shows the resolved
  /// name/coordinate as its title.
  final bool showAppBarTitle;

  /// Whether to overlay the GalliMaps logo watermark on the map.
  final bool showGalliBranding;

  /// URL of a custom marker image; falls back to the bundled default marker
  /// when null or on load failure. Applies to every marker.
  final String? markerImageUrl;

  /// On-screen marker height/width, in logical pixels.
  final double markerSize;

  /// Color of the title label rendered below the selected marker on the map.
  final Color titleColor;

  /// Style overrides for the primary "Directions" button, merged over the
  /// package's default [FilledButton] style.
  final ButtonStyle? directionsButtonStyle;

  /// Style overrides for the "Share" button, merged over the package's
  /// default [OutlinedButton] style.
  final ButtonStyle? shareButtonStyle;

  @override
  State<LocationPreviewScreen> createState() => _LocationPreviewScreenState();
}

class _LocationPreviewScreenState extends State<LocationPreviewScreen> {
  late final GalliReverseGeocoder _geocoder =
      widget.reverseGeocoder ?? GalliHttpReverseGeocoder();

  bool get _isSingleMarker => widget.markers.length == 1;

  int? _selectedIndex;
  final Map<int, String?> _names = {};
  final Map<int, String?> _addresses = {};
  final Set<int> _resolvingIndices = {};

  bool _directionsInFlight = false;
  bool _shareInFlight = false;

  final GlobalKey _sheetKey = GlobalKey();
  // A reasonable starting guess so the map overlay buttons aren't briefly
  // stuck behind the sheet before its real height is first measured.
  double _sheetHeight = 180;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < widget.markers.length; i++) {
      final marker = widget.markers[i];
      _names[i] = _nonEmpty(marker.name);
      _addresses[i] = _nonEmpty(marker.address);
    }
    // A single marker always shows its sheet; with multiple markers, none
    // is selected until the user taps one.
    if (_isSingleMarker) {
      _selectMarker(0);
    }
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  String _coordinateLabelFor(GalliLocationMarker marker) =>
      '${marker.latitude.toStringAsFixed(6)}, ${marker.longitude.toStringAsFixed(6)}';

  void _selectMarker(int index) {
    setState(() => _selectedIndex = index);
    if (_names[index] == null || _addresses[index] == null) {
      _resolveAddress(index);
    }
  }

  Future<void> _resolveAddress(int index) async {
    if (_resolvingIndices.contains(index)) return;
    final marker = widget.markers[index];
    setState(() => _resolvingIndices.add(index));
    try {
      final resolved = await _geocoder.reverseGeocode(
        latitude: marker.latitude,
        longitude: marker.longitude,
      );
      if (!mounted) return;
      setState(() {
        _names[index] ??= _nonEmpty(resolved.name);
        _addresses[index] ??= _nonEmpty(resolved.address);
        _resolvingIndices.remove(index);
      });
    } catch (e, st) {
      if (kDebugMode) {
        log(
          'Failed to resolve address for ${marker.latitude}, ${marker.longitude}: $e',
          stackTrace: st,
        );
      }
      // Graceful fallback: keep whatever coordinate label is already shown.
      if (!mounted) return;
      setState(() => _resolvingIndices.remove(index));
    }
  }

  Future<void> _onDirections() async {
    final index = _selectedIndex;
    if (index == null || _directionsInFlight) return;
    setState(() => _directionsInFlight = true);
    try {
      final marker = widget.markers[index];
      final url = await GalliAppLink.generate(
        latitude: marker.latitude,
        longitude: marker.longitude,
        name: _names[index],
      );
      final launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw const GalliException(
          GalliLocationPreviewStrings.directionsLaunchError,
        );
      }
    } catch (_) {
      _showError(GalliLocationPreviewStrings.directionsLaunchError);
    } finally {
      if (mounted) setState(() => _directionsInFlight = false);
    }
  }

  Future<void> _onShare() async {
    final index = _selectedIndex;
    if (index == null || _shareInFlight) return;
    setState(() => _shareInFlight = true);
    try {
      final marker = widget.markers[index];
      final url = await GalliAppLink.generate(
        latitude: marker.latitude,
        longitude: marker.longitude,
        name: _names[index],
      );
      await SharePlus.instance.share(
        ShareParams(uri: Uri.parse(url), subject: _names[index]),
      );
    } catch (_) {
      _showError(GalliLocationPreviewStrings.shareError);
    } finally {
      if (mounted) setState(() => _shareInFlight = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _measureSheet() {
    if (!mounted) return;
    final height = _sheetKey.currentContext?.size?.height;
    if (height != null && height != _sheetHeight) {
      setState(() => _sheetHeight = height);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _selectedIndex;
    final selectedMarker = selectedIndex == null
        ? null
        : widget.markers[selectedIndex];

    final primaryLabel = selectedMarker == null
        ? null
        : (_names[selectedIndex] ?? _coordinateLabelFor(selectedMarker));
    final secondaryLabel = selectedMarker == null
        ? null
        : (_addresses[selectedIndex] ??
              (_resolvingIndices.contains(selectedIndex)
                  ? GalliLocationPreviewStrings.resolvingAddress
                  : (_names[selectedIndex] == null
                        ? null
                        : _coordinateLabelFor(selectedMarker))));

    final showSheet = selectedIndex != null && primaryLabel != null;

    WidgetsBinding.instance.addPostFrameCallback((_) => _measureSheet());

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: widget.showAppBarTitle && primaryLabel != null
                  ? Text(
                      primaryLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : null,
            )
          : null,
      // SizedBox.expand forces the Stack to fill the Scaffold body
      // regardless of which optional children (sheet, back button) are
      // present. Scaffold.body gives loose constraints, and a bare Stack
      // sizes itself to its largest non-Positioned child (Positioned.fill
      // doesn't count) -- without this, the map would shrink to fit just
      // the back button whenever the sheet isn't shown.
      body: SizedBox.expand(
        child: Stack(
          children: [
            Positioned.fill(
              child: GalliLocationPreviewMap(
                markers: widget.markers,
                titles: [
                  for (var i = 0; i < widget.markers.length; i++) _names[i],
                ],
                selectedIndex: selectedIndex,
                titleColor: widget.titleColor,
                onMarkerTapped: _selectMarker,
                showGalliBranding: widget.showGalliBranding,
                markerImageUrl: widget.markerImageUrl,
                markerSize: widget.markerSize,
                bottomOverlayPadding: showSheet ? _sheetHeight + 16 : 16,
              ),
            ),
            if (showSheet)
              Align(
                alignment: Alignment.bottomCenter,
                child: _LocationPreviewSheet(
                  key: _sheetKey,
                  title: primaryLabel,
                  subtitle: secondaryLabel,
                  directionsInFlight: _directionsInFlight,
                  onDirections: _onDirections,
                  shareInFlight: _shareInFlight,
                  onShare: _onShare,
                  directionsButtonStyle: widget.directionsButtonStyle,
                  shareButtonStyle: widget.shareButtonStyle,
                ),
              ),
            if (!widget.showAppBar)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _FloatingBackButton(
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LocationPreviewSheet extends StatelessWidget {
  const _LocationPreviewSheet({
    required this.title,
    required this.subtitle,
    required this.directionsInFlight,
    required this.onDirections,
    required this.shareInFlight,
    required this.onShare,
    this.directionsButtonStyle,
    this.shareButtonStyle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool directionsInFlight;
  final VoidCallback onDirections;
  final bool shareInFlight;
  final VoidCallback onShare;
  final ButtonStyle? directionsButtonStyle;
  final ButtonStyle? shareButtonStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      elevation: 8,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _primaryColor,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ).merge(directionsButtonStyle),
                      onPressed: directionsInFlight ? null : onDirections,
                      icon: const Icon(Icons.near_me),
                      label: const Text(GalliLocationPreviewStrings.directions),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      foregroundColor: colors.onSurface,
                      side: BorderSide(color: colors.outlineVariant),
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 16,
                      ),
                    ).merge(shareButtonStyle),
                    onPressed: shareInFlight ? null : onShare,
                    icon: const Icon(Icons.share),
                    label: const Text(GalliLocationPreviewStrings.share),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A circular floating back button overlaid on the map's top-left corner,
/// shown in place of an [AppBar] back button when
/// [LocationPreviewScreen.showAppBar] is false.
class _FloatingBackButton extends StatelessWidget {
  const _FloatingBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(Icons.chevron_left, color: colors.onSurface),
        ),
      ),
    );
  }
}
