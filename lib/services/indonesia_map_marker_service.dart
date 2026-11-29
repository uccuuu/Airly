import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/indonesia_region_model.dart';
import '../models/map_city.dart';
import 'indonesia_region_service.dart';

enum IndonesiaMarkerLevel { province, regency, district }

class IndonesiaMarkerSet {
  final List<MapCity> provinces;
  final List<MapCity> regencies;
  final List<MapCity> districts;

  const IndonesiaMarkerSet({
    required this.provinces,
    required this.regencies,
    required this.districts,
  });

  List<MapCity> get all => [...provinces, ...regencies, ...districts];

  List<MapCity> forLevel(IndonesiaMarkerLevel level) {
    switch (level) {
      case IndonesiaMarkerLevel.province:
        return provinces;
      case IndonesiaMarkerLevel.regency:
        return regencies;
      case IndonesiaMarkerLevel.district:
        return districts;
    }
  }
}

class IndonesiaMapMarkerService {
  static const double provinceZoomThreshold = 4;
  static const double regencyZoomThreshold = 6;
  static const double districtZoomThreshold = 9;

  static Future<IndonesiaMarkerSet>? _loadFuture;

  static Future<IndonesiaMarkerSet> load() {
    return _loadFuture ??= _loadMarkers();
  }

  static Future<IndonesiaMarkerSet> _loadMarkers() async {
    final regions = await IndonesiaRegionService.load();

    return IndonesiaMarkerSet(
      provinces: _convertRegions(regions.provinces),
      regencies: _convertRegions(regions.regencies),
      districts: _convertRegions(regions.districts),
    );
  }

  static List<MapCity> _convertRegions(List<IndonesiaRegionModel> regions) {
    return regions.map((region) {
      return MapCity(location: region.toLocationModel());
    }).toList();
  }

  static IndonesiaMarkerLevel getLevelForZoom(double zoom) {
    if (zoom > districtZoomThreshold) {
      return IndonesiaMarkerLevel.district;
    }

    if (zoom > regencyZoomThreshold) {
      return IndonesiaMarkerLevel.regency;
    }

    return IndonesiaMarkerLevel.province;
  }

  static List<MapCity> getMarkersForZoom({
    required double zoom,
    required IndonesiaMarkerSet markers,
  }) {
    final level = getLevelForZoom(zoom);
    return markers.forLevel(level);
  }

  static List<MapCity> filterByViewport({
    required List<MapCity> markers,
    required LatLngBounds bounds,
  }) {
    return markers.where((marker) {
      final location = marker.location;

      return bounds.contains(LatLng(location.latitude, location.longitude));
    }).toList();
  }
}
