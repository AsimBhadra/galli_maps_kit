/// English-only UI strings for [GalliLocationPreview].
///
/// Kept as static fields (rather than inlined literals) so a future
/// localization pass can swap this out for a generated l10n class without
/// touching call sites.
class GalliLocationPreviewStrings {
  GalliLocationPreviewStrings._();

  static const String directions = 'Directions';
  static const String share = 'Share';
  static const String resolvingAddress = 'Resolving address…';
  static const String noInternetTitle = 'Whoops!';
  static const String noInternetMessage =
      'No internet connection found. Check your connection or try again.';
  static const String tryAgain = 'Try again';
  static const String directionsLaunchError = 'Could not open Directions.';
  static const String shareError = 'Could not share this location.';
  static const String myLocationTooltip = 'Center on my location';
}
