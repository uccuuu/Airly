import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/location_model.dart';

class GeocodingService {
  static Future<List<LocationModel>> searchLocations(String query) async {
    if (query.trim().isEmpty) {
      return [];
    }

    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': query.trim(),
      'count': '10',
      'language': 'en',
      'format': 'json',
    });

    final response = await http.get(uri).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Failed to search locations');
    }

    final data = jsonDecode(response.body);
    final results = data['results'] as List<dynamic>? ?? [];

    return results
        .map((item) => LocationModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
