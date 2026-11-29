import 'air_quality_model.dart';
import 'location_model.dart';

class MapCity {
  final LocationModel location;

  AirQualityModel? airQuality;
  bool isLoading = false;
  String? error;

  MapCity({required this.location});
}
