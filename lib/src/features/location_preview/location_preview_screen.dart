import 'dart:developer' show log;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:galli_maps_kit/src/core/galli_exception.dart';
import 'package:galli_maps_kit/src/features/app_links/galli_app_link.dart';
import 'package:galli_maps_kit/src/features/location_preview/galli_reverse_geocoder.dart';
import 'package:galli_maps_kit/src/features/location_preview/location_preview_map.dart';
import 'package:galli_maps_kit/src/features/location_preview/location_preview_strings.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// GalliMaps brand color, used for the primary "Directions" action.
const Color _primaryColor = Color(0xFFEE6621);

/// Full-screen, read-only preview of a single map point: full-bleed pan/zoom
/// map with a fixed pin, and a floating bottom sheet showing the resolved
/// name/address plus Directions/Share hand-off into the GalliMaps app.
/// Pushed via `GalliLocationPreview.open`.
class LocationPreviewScreen extends StatefulWidget {
  const LocationPreviewScreen({
    required this.latitude,
    required this.longitude,
    this.name,
    this.address,
    this.reverseGeocoder,
    this.showAppBar = false,
    this.showAppBarTitle = true,
    this.showGalliBranding = true,
    this.markerImageUrl,
    this.markerSize = 44,
    this.titleColor = const Color(0xFF212121),
    super.key,
  });

  final double latitude;
  final double longitude;
  final String? name;
  final String? address;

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
  /// when null or on load failure.
  final String? markerImageUrl;

  /// On-screen marker height/width, in logical pixels.
  final double markerSize;

  /// Color of the title label rendered below the marker on the map.
  final Color titleColor;

  @override
  State<LocationPreviewScreen> createState() => _LocationPreviewScreenState();
}

class _LocationPreviewScreenState extends State<LocationPreviewScreen> {
  late final GalliReverseGeocoder _geocoder =
      widget.reverseGeocoder ?? GalliHttpReverseGeocoder();

  String? _name;
  String? _address;
  bool _resolvingAddress = false;
  bool _directionsInFlight = false;
  bool _shareInFlight = false;

  final GlobalKey _sheetKey = GlobalKey();
  // A reasonable starting guess so the map overlay buttons aren't briefly
  // stuck behind the sheet before its real height is first measured.
  double _sheetHeight = 180;

  @override
  void initState() {
    super.initState();
    _name = _nonEmpty(widget.name);
    _address = _nonEmpty(widget.address);
    if (_name == null || _address == null) {
      _resolveAddress();
    }
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  String get _coordinateLabel =>
      '${widget.latitude.toStringAsFixed(6)}, ${widget.longitude.toStringAsFixed(6)}';

  Future<void> _resolveAddress() async {
    setState(() => _resolvingAddress = true);
    try {
      final resolved = await _geocoder.reverseGeocode(
        latitude: widget.latitude,
        longitude: widget.longitude,
      );
      if (!mounted) return;
      setState(() {
        _name ??= _nonEmpty(resolved.name);
        _address ??= _nonEmpty(resolved.address);
        _resolvingAddress = false;
      });
    } catch (e, st) {
      if (kDebugMode) {
        log(
          'Failed to resolve address for ${widget.latitude}, ${widget.longitude}: $e',
          stackTrace: st,
        );
      }
      // Graceful fallback: keep whatever coordinate label is already shown.
      if (!mounted) return;
      setState(() => _resolvingAddress = false);
    }
  }

  Future<void> _onDirections() async {
    if (_directionsInFlight) return;
    setState(() => _directionsInFlight = true);
    try {
      final url = await GalliAppLink.generate(
        latitude: widget.latitude,
        longitude: widget.longitude,
        name: _name,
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
    if (_shareInFlight) return;
    setState(() => _shareInFlight = true);
    try {
      final url = await GalliAppLink.generate(
        latitude: widget.latitude,
        longitude: widget.longitude,
        name: _name,
      );
      await SharePlus.instance.share(
        ShareParams(uri: Uri.parse(url), subject: _name),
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
    final primaryLabel = _name ?? _coordinateLabel;
    final secondaryLabel =
        _address ??
        (_resolvingAddress
            ? GalliLocationPreviewStrings.resolvingAddress
            : (_name == null ? null : _coordinateLabel));

    WidgetsBinding.instance.addPostFrameCallback((_) => _measureSheet());

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: widget.showAppBarTitle
                  ? Text(
                      primaryLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : null,
            )
          : null,
      body: Stack(
        children: [
          Positioned.fill(
            child: GalliLocationPreviewMap(
              latitude: widget.latitude,
              longitude: widget.longitude,
              title: primaryLabel,
              titleColor: widget.titleColor,
              showGalliBranding: widget.showGalliBranding,
              markerImageUrl: widget.markerImageUrl,
              markerSize: widget.markerSize,
              bottomOverlayPadding: _sheetHeight + 16,
            ),
          ),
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
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool directionsInFlight;
  final VoidCallback onDirections;
  final bool shareInFlight;
  final VoidCallback onShare;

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
                      ),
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
                    ),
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
