import 'location_model.dart';

enum IndonesiaRegionLevel { province, regency, district }

class IndonesiaRegionModel {
  final String id;
  final String name;
  final IndonesiaRegionLevel level;
  final String? provinceId;
  final String? provinceName;
  final String? regencyId;
  final String? regencyName;
  final double latitude;
  final double longitude;

  const IndonesiaRegionModel({
    required this.id,
    required this.name,
    required this.level,
    this.provinceId,
    this.provinceName,
    this.regencyId,
    this.regencyName,
    required this.latitude,
    required this.longitude,
  });

  factory IndonesiaRegionModel.fromProvinceJson(Map<String, dynamic> json) {
    return IndonesiaRegionModel(
      id: json['id'].toString(),
      name: json['name'] as String,
      level: IndonesiaRegionLevel.province,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }

  factory IndonesiaRegionModel.fromRegencyJson(Map<String, dynamic> json) {
    return IndonesiaRegionModel(
      id: json['id'].toString(),
      name: json['name'] as String,
      level: IndonesiaRegionLevel.regency,
      provinceId: json['province_id'].toString(),
      provinceName: json['province_name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }

  factory IndonesiaRegionModel.fromDistrictJson(
    Map<String, dynamic> json, {
    String? provinceName,
  }) {
    return IndonesiaRegionModel(
      id: json['id'].toString(),
      name: json['name'] as String,
      level: IndonesiaRegionLevel.district,
      regencyId: json['regency_id'].toString(),
      regencyName: json['regency_name'] as String,
      provinceId: json['province_id'].toString(),
      provinceName: provinceName,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }

  String get displayName {
    switch (level) {
      case IndonesiaRegionLevel.province:
        return name;
      case IndonesiaRegionLevel.regency:
        return '$name, $provinceName';
      case IndonesiaRegionLevel.district:
        return '$name, $regencyName, $provinceName';
    }
  }

  String get levelLabel {
    switch (level) {
      case IndonesiaRegionLevel.province:
        return 'Provinsi';
      case IndonesiaRegionLevel.regency:
        return 'Kabupaten/Kota';
      case IndonesiaRegionLevel.district:
        return 'Kecamatan';
    }
  }

  LocationModel toLocationModel() {
    return LocationModel(
      name: name,
      country: 'Indonesia',
      admin1: provinceName,
      countryCode: 'ID',
      latitude: latitude,
      longitude: longitude,
      timezone: 'auto',
    );
  }
}
