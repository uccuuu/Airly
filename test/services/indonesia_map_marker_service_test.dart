import 'package:flutter_test/flutter_test.dart';
import 'package:airly/services/indonesia_map_marker_service.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late IndonesiaMarkerSet markers;

  setUpAll(() async {
    markers = await IndonesiaMapMarkerService.load();
  });

  group('IndonesiaMapMarkerService dataset', () {
    test('loads all hierarchical markers', () {
      expect(markers.provinces.length, 38);
      expect(markers.regencies.length, 514);
      expect(markers.districts.length, 7285);
    });

    test('all marker collections contain locations', () {
      for (final marker in markers.all) {
        expect(marker.location.name, isNotEmpty);
        expect(marker.location.country, 'Indonesia');
        expect(marker.location.countryCode, 'ID');
      }
    });
  });

  group('IndonesiaMapMarkerService zoom level', () {
    test('uses province markers at low zoom', () {
      expect(
        IndonesiaMapMarkerService.getLevelForZoom(4),
        IndonesiaMarkerLevel.province,
      );

      expect(
        IndonesiaMapMarkerService.getLevelForZoom(5),
        IndonesiaMarkerLevel.province,
      );
    });

    test('uses regency markers at regional zoom', () {
      expect(
        IndonesiaMapMarkerService.getLevelForZoom(7),
        IndonesiaMarkerLevel.regency,
      );

      expect(
        IndonesiaMapMarkerService.getLevelForZoom(9),
        IndonesiaMarkerLevel.regency,
      );
    });

    test('uses district markers at local zoom', () {
      expect(
        IndonesiaMapMarkerService.getLevelForZoom(10),
        IndonesiaMarkerLevel.district,
      );

      expect(
        IndonesiaMapMarkerService.getLevelForZoom(12),
        IndonesiaMarkerLevel.district,
      );

      expect(
        IndonesiaMapMarkerService.getLevelForZoom(18),
        IndonesiaMarkerLevel.district,
      );
    });
  });

  group('IndonesiaMapMarkerService marker selection', () {
    test('returns correct markers for zoom level', () {
      expect(
        IndonesiaMapMarkerService.getMarkersForZoom(
          zoom: 5,
          markers: markers,
        ).length,
        38,
      );

      expect(
        IndonesiaMapMarkerService.getMarkersForZoom(
          zoom: 7,
          markers: markers,
        ).length,
        514,
      );

      expect(
        IndonesiaMapMarkerService.getMarkersForZoom(
          zoom: 12,
          markers: markers,
        ).length,
        7285,
      );
    });
  });

  group('IndonesiaMapMarkerService viewport filtering', () {
    test('filters markers within viewport bounds', () {
      final bounds = LatLngBounds(const LatLng(-7, 117), const LatLng(-3, 121));

      final filtered = IndonesiaMapMarkerService.filterByViewport(
        markers: markers.districts,
        bounds: bounds,
      );

      expect(filtered, isNotEmpty);

      for (final marker in filtered) {
        expect(
          bounds.contains(
            LatLng(marker.location.latitude, marker.location.longitude),
          ),
          isTrue,
        );
      }
    });

    test('returns empty list when viewport has no markers', () {
      final bounds = LatLngBounds(const LatLng(40, 40), const LatLng(45, 45));

      final filtered = IndonesiaMapMarkerService.filterByViewport(
        markers: markers.districts,
        bounds: bounds,
      );

      expect(filtered, isEmpty);
    });
  });
}
