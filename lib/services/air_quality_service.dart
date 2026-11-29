import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/location_model.dart';
import '../models/air_quality_model.dart';

class AirQualityService {
  static Future<AirQualityModel> getAirQuality(LocationModel location) async {
    final uri = Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
      'latitude': location.latitude.toString(),
      'longitude': location.longitude.toString(),
      'current': [
        'us_aqi',
        'european_aqi',
        'pm10',
        'pm2_5',
        'carbon_monoxide',
        'nitrogen_dioxide',
        'sulphur_dioxide',
        'ozone',
      ].join(','),
      'hourly': 'us_aqi,pm10,pm2_5',
      'forecast_days': '5',
      'timezone': 'auto',
    });

    final response = await http.get(uri).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Failed to retrieve air quality data');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (data['error'] == true) {
      throw Exception(data['reason'] ?? 'Air quality data unavailable');
    }

    return AirQualityModel.fromJson(data);
  }

  static Future<AirQualityModel> getMarkerAirQuality(
    LocationModel location,
  ) async {
    final uri = Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
      'latitude': location.latitude.toString(),
      'longitude': location.longitude.toString(),
      'current': 'us_aqi',
      'timezone': 'auto',
    });

    final response = await http.get(uri).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Failed to retrieve air quality data');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (data['error'] == true) {
      throw Exception(data['reason'] ?? 'Air quality data unavailable');
    }

    return AirQualityModel.fromJson(data);
  }
}
