import 'package:flutter/material.dart';

import '../models/air_quality_model.dart';
import '../models/location_model.dart';
import '../services/air_quality_service.dart';
import 'search_location_page.dart';

class DashboardPage extends StatefulWidget {
  final VoidCallback? onOpenMap;

  const DashboardPage({super.key, this.onOpenMap});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  LocationModel _location = const LocationModel(
    name: 'Makassar',
    country: 'Indonesia',
    admin1: 'South Sulawesi',
    countryCode: 'ID',
    latitude: -5.1477,
    longitude: 119.4327,
    timezone: 'Asia/Makassar',
  );

  AirQualityModel? _airQuality;
  bool _isLoading = true;
  String? _errorMessage;

  static const Color lime = Color(0xFFEAFC5F);
  static const Color charcoal = Color(0xFF212121);
  static const Color blueGray = Color(0xFF899FB0);
  static const Color deepBlueGray = Color(0xFF2C3E4C);
  static const Color background = Color(0xFFF7FAFC);

  @override
  void initState() {
    super.initState();
    _loadAirQuality();
  }

  Future<void> _loadAirQuality() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await AirQualityService.getAirQuality(_location);

      if (!mounted) return;

      setState(() {
        _airQuality = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to load air quality data.';
        _isLoading = false;
      });
    }
  }

  Future<void> _searchLocation() async {
    final selectedLocation = await Navigator.push<LocationModel>(
      context,
      MaterialPageRoute(builder: (_) => const SearchLocationPage()),
    );

    if (selectedLocation == null || !mounted) return;

    setState(() {
      _location = selectedLocation;
    });

    await _loadAirQuality();
  }

  String get _aqiCategory {
    return _airQuality?.aqiCategory ?? 'Unavailable';
  }

  String get _aqiDescription {
    switch (_aqiCategory) {
      case 'Good':
        return 'Great air\nhere today';
      case 'Moderate':
        return 'Air quality\nis moderate';
      case 'Unhealthy for Sensitive Groups':
        return 'Sensitive groups\nshould take care';
      case 'Unhealthy':
        return 'Limit outdoor\nactivities';
      case 'Very Unhealthy':
        return 'Health alert\nfor everyone';
      case 'Hazardous':
        return 'Avoid outdoor\nactivities';
      default:
        return 'Air quality\nunavailable';
    }
  }

  String get _aqiAdvice {
    switch (_aqiCategory) {
      case 'Good':
        return 'Ideal for outdoor activities and opening windows.';
      case 'Moderate':
        return 'Air quality is acceptable. Sensitive people should be cautious.';
      case 'Unhealthy for Sensitive Groups':
        return 'Sensitive groups should reduce prolonged outdoor activities.';
      case 'Unhealthy':
        return 'Consider limiting outdoor activities and wearing a mask.';
      case 'Very Unhealthy':
        return 'Reduce outdoor exposure and protect your health.';
      case 'Hazardous':
        return 'Avoid outdoor activities and stay in a protected environment.';
      default:
        return 'Air quality information is currently unavailable.';
    }
  }

  Color get _aqiColor {
    final aqi = _airQuality?.usAqi;

    if (aqi == null) return blueGray;
    if (aqi <= 50) return lime;
    if (aqi <= 100) return const Color(0xFFFACC15);
    if (aqi <= 150) return const Color(0xFFFFA366);
    if (aqi <= 200) return const Color(0xFFFF6B6B);
    if (aqi <= 300) return const Color(0xFFB084F5);
    return const Color(0xFF8B1E3F);
  }

  String _formatForecastTime(String time) {
    try {
      final dateTime = DateTime.parse(time);
      return dateTime.hour.toString().padLeft(2, '0');
    } catch (_) {
      return '--';
    }
  }

  List<HourlyAirQuality> get _forecast {
    final data = _airQuality?.hourlyForecast ?? [];

    if (data.isEmpty) return [];

    final now = DateTime.now();

    final upcoming = data
        .where((item) {
          try {
            return DateTime.parse(item.time)
                .isAfter(now.subtract(const Duration(hours: 1)));
          } catch (_) {
            return false;
          }
        })
        .take(24)
        .toList();

    if (upcoming.isEmpty) {
      return data.take(12).toList();
    }

    // Ambil interval sekitar dua jam agar grafik tetap ringkas.
    return [for (int i = 0; i < upcoming.length; i += 2) upcoming[i]]
        .take(12)
        .toList();
  }

  String _pollutantStatus(String name, double? value) {
    if (value == null) return 'DATA UNAVAILABLE';

    switch (name) {
      case 'PM2.5':
        if (value <= 12) return 'LOW LEVEL';
        if (value <= 35.4) return 'MODERATE';
        return 'HIGH LEVEL';
      case 'PM10':
        if (value <= 54) return 'LOW LEVEL';
        if (value <= 154) return 'MODERATE';
        return 'HIGH LEVEL';
      case 'Ozone (O₃)':
        if (value <= 100) return 'LOW LEVEL';
        if (value <= 160) return 'MODERATE';
        return 'HIGH LEVEL';
      case 'NO₂':
        if (value <= 53) return 'LOW LEVEL';
        if (value <= 100) return 'MODERATE';
        return 'HIGH LEVEL';
      case 'SO₂':
        if (value <= 35) return 'LOW LEVEL';
        if (value <= 75) return 'MODERATE';
        return 'HIGH LEVEL';
      case 'CO':
        if (value <= 4.4) return 'LOW LEVEL';
        if (value <= 9.4) return 'MODERATE';
        return 'HIGH LEVEL';
      default:
        return 'AVAILABLE';
    }
  }

  String _formatValue(double? value) {
    if (value == null) return '--';

    if (value.abs() < 10) {
      return value.toStringAsFixed(1);
    }

    return value.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadAirQuality,
          color: charcoal,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildHeader(),
                    const SizedBox(height: 20),
                    _buildLocationBar(),
                    const SizedBox(height: 16),
                    _buildAqiCard(),
                    const SizedBox(height: 16),
                    _buildForecastCard(),
                    const SizedBox(height: 24),
                    _buildSectionHeader(
                      'Atmospheric Sensors',
                      'Pollutant levels',
                    ),
                    const SizedBox(height: 12),
                    _buildPollutantGrid(),
                    const SizedBox(height: 24),
                    _buildMapShortcut(),
                    const SizedBox(height: 20),
                    const Center(
                      child: Text(
                        'Airly • Air Quality Monitor',
                        style: TextStyle(fontSize: 11, color: blueGray),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Text(
          'Airly',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: charcoal,
            letterSpacing: -0.8,
          ),
        ),
        const Spacer(),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Icon(Icons.air_rounded, color: charcoal),
        ),
      ],
    );
  }

  Widget _buildLocationBar() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(40),
              onTap: _searchLocation,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      color: lime,
                      size: 26,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _location.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: charcoal,
                        ),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: _searchLocation,
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFF1F4F6),
            ),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildAqiCard() {
    final aqi = _airQuality?.usAqi;
    final category = _aqiCategory.toUpperCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _aqiColor,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: charcoal.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              _isLoading ? 'LOADING AIR QUALITY' : 'CURRENT AIR QUALITY',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                color: charcoal,
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (_isLoading)
                const SizedBox(
                  width: 62,
                  height: 62,
                  child: CircularProgressIndicator(
                    color: charcoal,
                    strokeWidth: 3,
                  ),
                )
              else
                Text(
                  aqi?.toString() ?? '--',
                  style: const TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w800,
                    height: 0.95,
                    letterSpacing: -4,
                    color: charcoal,
                  ),
                ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'US AQI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: Color(0x99212121),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isLoading ? 'LOADING' : category,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: charcoal,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  _isLoading ? 'Checking\nair quality' : _aqiDescription,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    color: charcoal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(height: 1, color: charcoal.withValues(alpha: 0.12)),
          const SizedBox(height: 12),
          Text(
            _isLoading
                ? 'Retrieving air quality data for ${_location.name}.'
                : _errorMessage ?? _aqiAdvice,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              fontWeight: FontWeight.w500,
              color: Color(0xCC212121),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _loadAirQuality,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              style: TextButton.styleFrom(foregroundColor: charcoal),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildForecastCard() {
    final forecast = _forecast;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: deepBlueGray,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Air Quality Forecast',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Next 24 hours',
            style: TextStyle(color: blueGray, fontSize: 12),
          ),
          const SizedBox(height: 20),
          if (_isLoading)
            const SizedBox(
              height: 100,
              child: Center(child: CircularProgressIndicator(color: lime)),
            )
          else if (forecast.isEmpty)
            const SizedBox(
              height: 100,
              child: Center(
                child: Text(
                  'Forecast data unavailable',
                  style: TextStyle(color: blueGray),
                ),
              ),
            )
          else
            SizedBox(
              height: 100,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: forecast.map((item) {
                  final value = item.usAqi ?? 0;
                  final barHeight = value.clamp(8, 90).toDouble();
                  final moderate = value > 50;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                height: barHeight,
                                width: 8,
                                decoration: BoxDecoration(
                                  color: moderate
                                      ? const Color(0xFFFACC15)
                                      : lime,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            _formatForecastTime(item.time),
                            style: const TextStyle(
                              color: blueGray,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: charcoal,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),
        Text(subtitle, style: const TextStyle(color: blueGray, fontSize: 11)),
      ],
    );
  }

  Widget _buildPollutantGrid() {
    final data = _airQuality;

    final pollutants = [
      ('PM2.5', data?.pm25, 'µg/m³'),
      ('PM10', data?.pm10, 'µg/m³'),
      ('Ozone (O₃)', data?.ozone, 'µg/m³'),
      ('NO₂', data?.nitrogenDioxide, 'µg/m³'),
      ('SO₂', data?.sulphurDioxide, 'µg/m³'),
      ('CO', data?.carbonMonoxide, 'µg/m³'),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: pollutants.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.35,
      ),
      itemBuilder: (context, index) {
        final item = pollutants[index];
        final value = item.$2;

        return _pollutantCard(
          item.$1,
          _isLoading ? '--' : _formatValue(value),
          item.$3,
          _isLoading ? 'Loading data' : _pollutantStatus(item.$1, value),
        );
      },
    );
  }

  Widget _pollutantCard(String name, String value, String unit, String status) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: charcoal,
                  ),
                ),
              ),
              const Icon(Icons.blur_on_rounded, size: 20, color: blueGray),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 28,
                  height: 1,
                  color: charcoal,
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    unit,
                    style: const TextStyle(fontSize: 9, color: blueGray),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            status.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: Color(0xFF687400),
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapShortcut() {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: widget.onOpenMap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: blueGray.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Row(
          children: [
            Icon(Icons.map_outlined, color: charcoal, size: 28),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Explore air quality map',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: charcoal,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'See air quality around you',
                    style: TextStyle(color: Color(0xFF4B5563), fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded),
          ],
        ),
      ),
    );
  }
}
