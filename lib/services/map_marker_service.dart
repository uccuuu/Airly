import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/location_model.dart';
import '../models/map_city.dart';

class MapMarkerService {
  static const double localZoomThreshold = 11;
  static const double regionalZoomThreshold = 8;
  static const double provinceZoomThreshold = 5;

  static MapCity createFallbackMarker() {
    return MapCity(
      location: const LocationModel(
        name: 'Makassar',
        country: 'Indonesia',
        admin1: 'South Sulawesi',
        countryCode: 'ID',
        latitude: -5.1477,
        longitude: 119.4327,
        timezone: 'Asia/Makassar',
      ),
    );
  }

  static Future<List<MapCity>> loadGlobalMarkers() async {
    final jsonString = await rootBundle.loadString(
      'assets/data/world_capitals.json',
    );

    final List<dynamic> data = jsonDecode(jsonString);

    final markers = data.map((item) {
      final city = item as Map<String, dynamic>;

      return MapCity(
        location: LocationModel(
          name: city['name'] as String,
          country: city['country'] as String,
          countryCode: city['countryCode'] as String,
          latitude: (city['latitude'] as num).toDouble(),
          longitude: (city['longitude'] as num).toDouble(),
          timezone: city['timezone'] as String? ?? 'auto',
        ),
      );
    }).toList();

    markers.insert(0, createFallbackMarker());

    return markers;
  }

  static List<MapCity> createLocalMarkers() {
    const districts = [
      ('Mariso', -5.1580, 119.4140),
      ('Mamajang', -5.1610, 119.4200),
      ('Tamalate', -5.1850, 119.4160),
      ('Rappocini', -5.1700, 119.4380),
      ('Makassar', -5.1419, 119.4278),
      ('Ujung Pandang', -5.1360, 119.4100),
      ('Wajo', -5.1320, 119.4150),
      ('Bontoala', -5.1330, 119.4260),
      ('Ujung Tanah', -5.1210, 119.4080),
      ('Kepulauan Sangkarrang', -5.0500, 119.3300),
      ('Tallo', -5.1150, 119.4300),
      ('Panakkukang', -5.1600, 119.4450),
      ('Manggala', -5.1750, 119.4700),
      ('Biringkanaya', -5.1000, 119.5100),
      ('Tamalanrea', -5.1100, 119.4800),
    ];

    return districts.map((district) {
      return MapCity(
        location: LocationModel(
          name: district.$1,
          country: 'Indonesia',
          admin1: 'Makassar, South Sulawesi',
          countryCode: 'ID',
          latitude: district.$2,
          longitude: district.$3,
          timezone: 'Asia/Makassar',
        ),
      );
    }).toList();
  }

  static List<MapCity> createRegionalMarkers() {
    const locations = [
      ('Maros', -5.0050, 119.5720),
      ('Gowa', -5.2700, 119.4400),
      ('Takalar', -5.4200, 119.4600),
      ('Pangkep', -4.8400, 119.5000),
      ('Barru', -4.4100, 119.6200),
      ('Parepare', -4.0100, 119.6300),
      ('Bone', -4.5400, 120.3200),
      ('Palopo', -2.9900, 120.2000),
    ];

    return locations.map((item) {
      return MapCity(
        location: LocationModel(
          name: item.$1,
          country: 'Indonesia',
          admin1: 'South Sulawesi',
          countryCode: 'ID',
          latitude: item.$2,
          longitude: item.$3,
          timezone: 'Asia/Makassar',
        ),
      );
    }).toList();
  }

  static List<MapCity> createProvinceMarkers() {
    const locations = [
      ('Makassar', -5.1477, 119.4327, 'South Sulawesi'),
      ('Manado', 1.4748, 124.8421, 'North Sulawesi'),
      ('Gorontalo', 0.5435, 123.0568, 'Gorontalo'),
      ('Palu', -0.8917, 119.8707, 'Central Sulawesi'),
      ('Kendari', -3.9985, 122.5129, 'Southeast Sulawesi'),
      ('Mamuju', -2.6748, 118.8868, 'West Sulawesi'),
    ];

    return locations.map((item) {
      return MapCity(
        location: LocationModel(
          name: item.$1,
          country: 'Indonesia',
          admin1: item.$4,
          countryCode: 'ID',
          latitude: item.$2,
          longitude: item.$3,
          timezone: 'auto',
        ),
      );
    }).toList();
  }

  static int getMarkerTier(double zoom) {
    if (zoom >= localZoomThreshold) return 0;
    if (zoom >= regionalZoomThreshold) return 1;
    if (zoom >= provinceZoomThreshold) return 2;
    return 3;
  }

  static List<MapCity> getMarkersForTier({
    required int tier,
    required List<MapCity> localMarkers,
    required List<MapCity> regionalMarkers,
    required List<MapCity> provinceMarkers,
    required List<MapCity> globalMarkers,
  }) {
    switch (tier) {
      case 0:
        return localMarkers;
      case 1:
        return regionalMarkers;
      case 2:
        return provinceMarkers;
      default:
        return globalMarkers;
    }
  }
}
