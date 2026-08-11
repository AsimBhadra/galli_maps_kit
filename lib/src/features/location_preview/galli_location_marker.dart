import 'package:flutter/foundation.dart';

/// A single map point to render in [GalliLocationPreview.openMultiple].
///
/// If both [name] and [address] are provided, reverse geocoding is skipped
/// entirely for this marker. If either is missing, the missing piece(s) are
/// resolved lazily via reverse geocoding the first time this marker is
/// selected (not eagerly for every marker up front).
@immutable
class GalliLocationMarker {
  const GalliLocationMarker({
    required this.latitude,
    required this.longitude,
    this.name,
    this.address,
  });

  final double latitude;
  final double longitude;

  /// Display name shown as the bottom sheet title. Resolved via reverse
  /// geocoding when null and this marker is selected.
  final String? name;

  /// Display address shown as the bottom sheet subtitle. Resolved via
  /// reverse geocoding when null and this marker is selected.
  final String? address;
}
