class AirQualityModel {
  final int? usAqi;
  final int? europeanAqi;
  final double? pm25;
  final double? pm10;
  final double? carbonMonoxide;
  final double? nitrogenDioxide;
  final double? sulphurDioxide;
  final double? ozone;
  final String time;
  final List<HourlyAirQuality> hourlyForecast;

  const AirQualityModel({
    this.usAqi,
    this.europeanAqi,
    this.pm25,
    this.pm10,
    this.carbonMonoxide,
    this.nitrogenDioxide,
    this.sulphurDioxide,
    this.ozone,
    required this.time,
    this.hourlyForecast = const [],
  });

  factory AirQualityModel.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>? ?? {};
    final hourly = json['hourly'] as Map<String, dynamic>? ?? {};

    final times = hourly['time'] as List<dynamic>? ?? [];
    final aqiValues = hourly['us_aqi'] as List<dynamic>? ?? [];
    final pm25Values = hourly['pm2_5'] as List<dynamic>? ?? [];
    final pm10Values = hourly['pm10'] as List<dynamic>? ?? [];

    final forecast = <HourlyAirQuality>[];

    for (int i = 0; i < times.length; i++) {
      forecast.add(
        HourlyAirQuality(
          time: times[i].toString(),
          usAqi: i < aqiValues.length ? (aqiValues[i] as num?)?.toInt() : null,
          pm25: i < pm25Values.length
              ? (pm25Values[i] as num?)?.toDouble()
              : null,
          pm10: i < pm10Values.length
              ? (pm10Values[i] as num?)?.toDouble()
              : null,
        ),
      );
    }

    return AirQualityModel(
      usAqi: (current['us_aqi'] as num?)?.toInt(),
      europeanAqi: (current['european_aqi'] as num?)?.toInt(),
      pm25: (current['pm2_5'] as num?)?.toDouble(),
      pm10: (current['pm10'] as num?)?.toDouble(),
      carbonMonoxide: (current['carbon_monoxide'] as num?)?.toDouble(),
      nitrogenDioxide: (current['nitrogen_dioxide'] as num?)?.toDouble(),
      sulphurDioxide: (current['sulphur_dioxide'] as num?)?.toDouble(),
      ozone: (current['ozone'] as num?)?.toDouble(),
      time: current['time']?.toString() ?? '',
      hourlyForecast: forecast,
    );
  }

  String get aqiCategory {
    if (usAqi == null) return 'Unavailable';
    if (usAqi! <= 50) return 'Good';
    if (usAqi! <= 100) return 'Moderate';
    if (usAqi! <= 150) return 'Unhealthy for Sensitive Groups';
    if (usAqi! <= 200) return 'Unhealthy';
    if (usAqi! <= 300) return 'Very Unhealthy';
    return 'Hazardous';
  }
}

class HourlyAirQuality {
  final String time;
  final int? usAqi;
  final double? pm25;
  final double? pm10;

  const HourlyAirQuality({
    required this.time,
    this.usAqi,
    this.pm25,
    this.pm10,
  });
}
