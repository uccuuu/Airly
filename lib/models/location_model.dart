class LocationModel {
  final String name;
  final String country;
  final String? admin1;
  final String countryCode;
  final double latitude;
  final double longitude;
  final String timezone;

  const LocationModel({
    required this.name,
    required this.country,
    this.admin1,
    required this.countryCode,
    required this.latitude,
    required this.longitude,
    required this.timezone,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      name: json['name'] ?? '',
      country: json['country'] ?? '',
      admin1: json['admin1'],
      countryCode: json['country_code'] ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timezone: json['timezone'] ?? 'auto',
    );
  }

  String get displayName {
    if (admin1 != null && admin1!.isNotEmpty) {
      return '$name, $admin1, $country';
    }

    return '$name, $country';
  }
}
