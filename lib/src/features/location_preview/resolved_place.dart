/// A place name/address pair produced by reverse geocoding.
class ResolvedPlace {
  const ResolvedPlace({required this.name, required this.address});

  final String name;
  final String address;

  /// Parses the response shape used by GalliMaps' reverse-geocoding API
  /// (mirrors gallimaps-app's `PlaceDetail` model).
  factory ResolvedPlace.fromJson(Map<String, dynamic> json) {
    final generalName = _str(json['generalName']);
    final roadName = _str(json['roadName']);
    final municipality = _str(json['municipality']);
    final ward = _str(json['ward']);
    final district = _str(json['district']);
    final province = _str(json['province']);

    final address =
        (municipality.isEmpty &&
            ward.isEmpty &&
            district.isEmpty &&
            province.isEmpty)
        ? roadName
        : '$municipality-$ward, $district, $province';

    return ResolvedPlace(name: generalName, address: address);
  }

  static String _str(Object? value) => (value as String?)?.trim() ?? '';
}
