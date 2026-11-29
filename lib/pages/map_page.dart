import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

import '../models/air_quality_model.dart';
import '../models/location_model.dart';
import '../services/air_quality_service.dart';
import '../services/geocoding_service.dart';
import '../models/map_city.dart';
import '../services/map_marker_service.dart';
import '../services/indonesia_map_marker_service.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();

  static const Color lime = Color(0xFFEAFC5F);
  static const Color charcoal = Color(0xFF212121);
  static const Color deepBlue = Color(0xFF2C3E4C);
  static const Color mapBackground = Color(0xFF223442);
  static const Color blueGray = Color(0xFF899FB0);

  double _zoom = 12;

  late List<MapCity> _cities;
  late LocationModel _selectedLocation;
  late List<MapCity> _localMarkers;
  late List<MapCity> _regionalMarkers;
  late List<MapCity> _provinceMarkers;

  IndonesiaMarkerSet? _indonesiaMarkers;
  LatLngBounds? _visibleBounds;

  List<MapCity> _activeMarkers = [];

  Timer? _markerUpdateTimer;
  int _markerTier = -1;

  LatLng? _userPosition;
  bool _locationLoading = true;
  bool _mapReady = false;
  LatLng? _pendingCameraPosition;

  AirQualityModel? _selectedAirQuality;
  bool _selectedLoading = true;
  String? _selectedError;

  @override
  void initState() {
    super.initState();

    _cities = [MapMarkerService.createFallbackMarker()];
    _localMarkers = MapMarkerService.createLocalMarkers();
    _regionalMarkers = MapMarkerService.createRegionalMarkers();
    _provinceMarkers = MapMarkerService.createProvinceMarkers();

    _selectedLocation = _cities.first.location;

    _loadGlobalMarkers();
    _loadIndonesiaMarkers();
    _initializeUserLocation();
  }

  Future<void> _loadIndonesiaMarkers() async {
    final markers = await IndonesiaMapMarkerService.load();

    if (!mounted) return;

    setState(() {
      _indonesiaMarkers = markers;
    });

    _scheduleMarkerUpdate(_zoom);
  }

  Future<void> _loadGlobalMarkers() async {
    try {
      final markers = await MapMarkerService.loadGlobalMarkers();

      if (!mounted) return;

      setState(() {
        _cities = markers;

        if (_markerTier == 3) {
          _activeMarkers = markers;
        }
      });

      if (_markerTier == 3) {
        _loadMarkerData(markers);
      }
    } catch (e) {
      debugPrint('Failed to load global markers: $e');
    }
  }

  Future<void> _initializeUserLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _handleLocationUnavailable('Location services are disabled');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        _handleLocationUnavailable('Location permission denied');
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        _handleLocationUnavailable('Location permission permanently denied');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;

      final userLocation = LocationModel(
        name: 'My Location',
        country: 'Current GPS Position',
        countryCode: '',
        latitude: position.latitude,
        longitude: position.longitude,
        timezone: 'auto',
      );

      final userPoint = LatLng(position.latitude, position.longitude);

      setState(() {
        _userPosition = userPoint;
        _selectedLocation = userLocation;
        _locationLoading = false;
        _zoom = 12;
      });

      _moveMapTo(userPoint, 12);

      await _loadSelectedLocation(userLocation);
    } catch (e) {
      _handleLocationUnavailable('Unable to get current location');
    }
  }

  void _handleLocationUnavailable(String message) {
    if (!mounted) return;

    final fallback = _cities.first.location;

    setState(() {
      _locationLoading = false;
      _selectedLocation = fallback;
      _zoom = 12;
    });

    _moveMapTo(LatLng(fallback.latitude, fallback.longitude), 12);

    _loadSelectedLocation(fallback);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$message. Showing Makassar instead.')),
    );
  }

  void _moveMapTo(LatLng position, double zoom) {
    _pendingCameraPosition = position;
    _zoom = zoom;

    if (_mapReady) {
      _mapController.move(position, zoom);
      _pendingCameraPosition = null;
    }
  }

  void _onMapReady() {
    _mapReady = true;

    if (_pendingCameraPosition != null) {
      _mapController.move(_pendingCameraPosition!, _zoom);
      _pendingCameraPosition = null;
    }

    _scheduleMarkerUpdate(_zoom);
  }

  bool _isSameLocation(LocationModel a, LocationModel b) {
    return (a.latitude - b.latitude).abs() < 0.01 &&
        (a.longitude - b.longitude).abs() < 0.01;
  }

  MapCity? _findCity(LocationModel location) {
    final allMarkers = [
      ..._cities,
      ..._localMarkers,
      ..._regionalMarkers,
      ..._provinceMarkers,
      ...?_indonesiaMarkers?.provinces,
      ...?_indonesiaMarkers?.regencies,
      ...?_indonesiaMarkers?.districts,
    ];

    for (final city in allMarkers) {
      if (_isSameLocation(city.location, location)) {
        return city;
      }
    }

    return null;
  }

  Future<void> _selectLocation(LocationModel location) async {
    final city = _findCity(location);

    setState(() {
      _selectedLocation = location;
      _selectedAirQuality = city?.airQuality;
      _selectedLoading = city?.airQuality == null;
      _selectedError = city?.error;
    });

    _moveMapTo(LatLng(location.latitude, location.longitude), 12);

    if (city == null) {
      await _loadSelectedLocation(location);
    } else if (city.airQuality == null && !city.isLoading) {
      await _loadSelectedLocation(location);
    }
  }

  Future<void> _loadSelectedLocation(LocationModel location) async {
    setState(() {
      _selectedLoading = true;
      _selectedError = null;
      _selectedAirQuality = null;
    });

    try {
      final data = await AirQualityService.getAirQuality(location);

      if (!mounted || !_isSameLocation(location, _selectedLocation)) {
        return;
      }

      setState(() {
        _selectedAirQuality = data;
        _selectedLoading = false;
        _selectedError = null;

        final city = _findCity(location);

        if (city != null) {
          city.airQuality = data;
          city.isLoading = false;
          city.error = null;
        }
      });
    } catch (e) {
      if (!mounted || !_isSameLocation(location, _selectedLocation)) {
        return;
      }

      setState(() {
        _selectedLoading = false;
        _selectedError = 'Unable to load air quality data';

        final city = _findCity(location);

        if (city != null) {
          city.isLoading = false;
          city.error = 'Unable to load air quality data';
        }
      });
    }
  }

  void _scheduleMarkerUpdate(double zoom) {
    _markerUpdateTimer?.cancel();

    _markerUpdateTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;

      final tier = MapMarkerService.getMarkerTier(zoom);

      List<MapCity> markers;

      if (zoom < MapMarkerService.provinceZoomThreshold ||
          _indonesiaMarkers == null) {
        markers = _cities;

        if (_visibleBounds != null) {
          markers = IndonesiaMapMarkerService.filterByViewport(
            markers: markers,
            bounds: _visibleBounds!,
          );
        }
      } else {
        markers = IndonesiaMapMarkerService.getMarkersForZoom(
          zoom: zoom,
          markers: _indonesiaMarkers!,
        );

        if (_visibleBounds != null) {
          markers = IndonesiaMapMarkerService.filterByViewport(
            markers: markers,
            bounds: _visibleBounds!,
          );
        }
      }

      setState(() {
        _markerTier = tier;
        _activeMarkers = markers;
      });

      _loadMarkerData(markers);
    });
  }

  Future<void> _loadMarkerData(List<MapCity> markers) async {
    final pending = markers
        .where((marker) => marker.airQuality == null && !marker.isLoading)
        .toList();

    if (pending.isEmpty) return;

    final center = _mapReady ? _mapController.camera.center : null;

    pending.sort((a, b) {
      final aSelected = _isSameLocation(a.location, _selectedLocation);
      final bSelected = _isSameLocation(b.location, _selectedLocation);

      if (aSelected != bSelected) {
        return aSelected ? -1 : 1;
      }

      if (center == null) return 0;

      final aDistance =
          (a.location.latitude - center.latitude) *
              (a.location.latitude - center.latitude) +
          (a.location.longitude - center.longitude) *
              (a.location.longitude - center.longitude);

      final bDistance =
          (b.location.latitude - center.latitude) *
              (b.location.latitude - center.latitude) +
          (b.location.longitude - center.longitude) *
              (b.location.longitude - center.longitude);

      return aDistance.compareTo(bDistance);
    });

    const maxRequestsPerUpdate = 10;
    final batch = pending.take(maxRequestsPerUpdate).toList();

    for (final marker in batch) {
      marker.isLoading = true;
      marker.error = null;
    }

    if (mounted) {
      setState(() {});
    }

    var index = 0;

    Future<void> worker() async {
      while (true) {
        if (index >= batch.length) return;

        final currentIndex = index++;
        final city = batch[currentIndex];

        try {
          final data = await AirQualityService.getMarkerAirQuality(
            city.location,
          );

          city.airQuality = data;
          city.error = null;
          city.isLoading = false;

          if (_isSameLocation(city.location, _selectedLocation)) {
            _selectedAirQuality = data;
            _selectedLoading = false;
            _selectedError = null;
          }
        } catch (e) {
          city.error = 'Unable to load AQI';
          city.isLoading = false;

          if (_isSameLocation(city.location, _selectedLocation)) {
            _selectedLoading = false;
            _selectedError = 'Unable to load air quality data';
          }
        }

        if (mounted) {
          setState(() {});
        }
      }
    }

    await Future.wait([worker(), worker(), worker()]);
  }

  Future<void> _searchLocation() async {
    final controller = TextEditingController();

    List<LocationModel> results = [];
    bool isSearching = false;
    String? searchError;

    final result = await showDialog<LocationModel>(
      context: context,
      builder: (dialogContext) {
        final media = MediaQuery.of(dialogContext);
        final availableHeight =
            media.size.height - media.viewInsets.bottom - 32;
        final dialogHeight = availableHeight < 430 ? availableHeight : 430.0;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> performSearch(String query) async {
              if (query.trim().isEmpty || isSearching) return;

              setDialogState(() {
                isSearching = true;
                searchError = null;
                results = [];
              });

              try {
                final locations = await GeocodingService.searchLocations(query);

                if (!dialogContext.mounted) return;

                setDialogState(() {
                  results = locations;
                  isSearching = false;

                  if (locations.isEmpty) {
                    searchError = 'No locations found';
                  }
                });
              } catch (e) {
                if (!dialogContext.mounted) return;

                setDialogState(() {
                  isSearching = false;
                  searchError =
                      'Unable to search locations. Check your connection.';
                });
              }
            }

            return Dialog(
              backgroundColor: deepBlue,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: SizedBox(
                width: 500,
                height: dialogHeight,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Search Location',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Find air quality anywhere in the world',
                        style: TextStyle(color: blueGray, fontSize: 12),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: controller,
                        autofocus: true,
                        style: const TextStyle(color: Colors.white),
                        textInputAction: TextInputAction.search,
                        onSubmitted: performSearch,
                        decoration: InputDecoration(
                          hintText: 'City, country or location',
                          hintStyle: const TextStyle(color: blueGray),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: lime,
                          ),
                          suffixIcon: IconButton(
                            onPressed: () {
                              controller.clear();
                              setDialogState(() {
                                results = [];
                                searchError = null;
                              });
                            },
                            icon: const Icon(Icons.close, color: blueGray),
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.06),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isSearching
                              ? null
                              : () => performSearch(controller.text),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: lime,
                            foregroundColor: charcoal,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Search',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: isSearching
                            ? const Center(
                                child: CircularProgressIndicator(color: lime),
                              )
                            : searchError != null
                            ? Center(
                                child: Text(
                                  searchError!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: blueGray,
                                    fontSize: 13,
                                  ),
                                ),
                              )
                            : results.isEmpty
                            ? const Center(
                                child: Text(
                                  'Search for a city to see results',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: blueGray,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                itemCount: results.length,
                                separatorBuilder: (_, _) => Divider(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  height: 1,
                                ),
                                itemBuilder: (context, index) {
                                  final location = results[index];

                                  return ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    leading: const Icon(
                                      Icons.location_on_outlined,
                                      color: lime,
                                    ),
                                    title: Text(
                                      location.name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    subtitle: Text(
                                      [
                                        if (location.admin1 != null)
                                          location.admin1!,
                                        location.country,
                                      ].join(', '),
                                      style: const TextStyle(
                                        color: blueGray,
                                        fontSize: 11,
                                      ),
                                    ),
                                    onTap: () {
                                      Navigator.pop(dialogContext, location);
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    controller.dispose();

    if (result != null && mounted) {
      await _selectLocation(result);
    }
  }

  void _zoomIn() {
    _zoom = (_zoom + 1).clamp(2, 18);
    _mapController.move(_mapController.camera.center, _zoom);
  }

  void _zoomOut() {
    _zoom = (_zoom - 1).clamp(2, 18);
    _mapController.move(_mapController.camera.center, _zoom);
  }

  void _goToCurrentLocation() {
    if (_userPosition == null) {
      _initializeUserLocation();
      return;
    }

    setState(() {
      _selectedLocation = LocationModel(
        name: 'My Location',
        country: 'Current GPS Position',
        countryCode: '',
        latitude: _userPosition!.latitude,
        longitude: _userPosition!.longitude,
        timezone: 'auto',
      );
    });

    _moveMapTo(_userPosition!, 14);

    _loadSelectedLocation(_selectedLocation);
  }

  Color _aqiColor(int? aqi) {
    if (aqi == null) return blueGray;
    if (aqi <= 50) return lime;
    if (aqi <= 100) return const Color(0xFFFACC15);
    if (aqi <= 150) return const Color(0xFFFB923C);
    if (aqi <= 200) return const Color(0xFFEF4444);
    if (aqi <= 300) return const Color(0xFFB91C1C);
    return const Color(0xFF7E22CE);
  }

  Color _aqiTextColor(int? aqi) {
    if (aqi != null && aqi <= 50) return charcoal;
    return Colors.white;
  }

  String _formatValue(double? value) {
    if (value == null) return '--';
    return value.toStringAsFixed(1);
  }

  String _formatAqi(int? value) {
    return value?.toString() ?? '--';
  }

  String _formatTime(String time) {
    if (time.isEmpty) return 'Time unavailable';

    try {
      final dateTime = DateTime.parse(time);
      return '${dateTime.day.toString().padLeft(2, '0')}/'
          '${dateTime.month.toString().padLeft(2, '0')} '
          '${dateTime.hour.toString().padLeft(2, '0')}:'
          '${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return time;
    }
  }

  String get _locationDetail {
    return [
      if (_selectedLocation.admin1 != null &&
          _selectedLocation.admin1!.isNotEmpty)
        _selectedLocation.admin1!,
      _selectedLocation.country,
    ].join(', ');
  }

  Marker _buildMarker(MapCity city) {
    final aqi = city.airQuality?.usAqi;
    final color = _aqiColor(aqi);
    final isSelected = _isSameLocation(city.location, _selectedLocation);

    return Marker(
      point: LatLng(city.location.latitude, city.location.longitude),
      width: isSelected ? 48 : 38,
      height: isSelected ? 48 : 38,
      child: GestureDetector(
        onTap: () => _selectLocation(city.location),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(
              color: isSelected ? Colors.white : Colors.white70,
              width: isSelected ? 2.5 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.55),
                blurRadius: isSelected ? 14 : 8,
                spreadRadius: isSelected ? 2 : 0,
              ),
            ],
          ),
          child: Center(
            child: city.isLoading
                ? SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: _aqiTextColor(aqi),
                    ),
                  )
                : Text(
                    _formatAqi(aqi),
                    style: TextStyle(
                      color: _aqiTextColor(aqi),
                      fontSize: isSelected ? 11 : 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Marker _buildSelectedMarker() {
    return Marker(
      point: LatLng(_selectedLocation.latitude, _selectedLocation.longitude),
      width: 48,
      height: 48,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: lime.withValues(alpha: 0.16),
          border: Border.all(color: lime, width: 2),
        ),
        child: Center(
          child: Container(
            width: 12,
            height: 12,
            decoration: const BoxDecoration(
              color: lime,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }

  Marker _buildUserLocationMarker() {
    return Marker(
      point: _userPosition!,
      width: 46,
      height: 46,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF4285F4).withValues(alpha: 0.18),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Center(
          child: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: const Color(0xFF4285F4),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4285F4).withValues(alpha: 0.6),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassContainer({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(12),
    BorderRadius? borderRadius,
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: deepBlue.withValues(alpha: 0.92),
        borderRadius: borderRadius ?? BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildHeader() {
    return _glassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      borderRadius: BorderRadius.circular(50),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: lime,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: charcoal,
              size: 21,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _selectedLocation.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _locationDetail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: blueGray,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Material(
            color: Colors.white.withValues(alpha: 0.05),
            shape: const CircleBorder(),
            child: IconButton(
              onPressed: _searchLocation,
              icon: const Icon(Icons.search_rounded, color: Colors.white),
              iconSize: 20,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 38, height: 38),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 9,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildLegend() {
    return _glassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      borderRadius: BorderRadius.circular(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: lime,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'US AQI',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          _legendItem(lime, 'Good 0–50'),
          const SizedBox(height: 5),
          _legendItem(const Color(0xFFFACC15), 'Moderate 51–100'),
          const SizedBox(height: 5),
          _legendItem(const Color(0xFFFB923C), 'Sensitive 101–150'),
          const SizedBox(height: 5),
          _legendItem(const Color(0xFFEF4444), 'Unhealthy 151+'),
        ],
      ),
    );
  }

  Widget _mapControl({
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = Colors.white,
  }) {
    return Material(
      color: deepBlue.withValues(alpha: 0.9),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
      ),
    );
  }

  Widget _buildMapControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _mapControl(
          icon: Icons.layers_outlined,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Additional map layers are not available yet'),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        _mapControl(
          icon: _locationLoading
              ? Icons.gps_not_fixed_rounded
              : Icons.my_location_rounded,
          iconColor: lime,
          onTap: _goToCurrentLocation,
        ),
        const SizedBox(height: 10),
        _glassContainer(
          padding: EdgeInsets.zero,
          borderRadius: BorderRadius.circular(50),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: _zoomIn,
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                iconSize: 21,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 42,
                  height: 42,
                ),
              ),
              Container(
                width: 20,
                height: 1,
                color: Colors.white.withValues(alpha: 0.12),
              ),
              IconButton(
                onPressed: _zoomOut,
                icon: const Icon(Icons.remove_rounded, color: Colors.white),
                iconSize: 21,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 42,
                  height: 42,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pollutantItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: blueGray,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const TextSpan(
                text: ' µg/m³',
                style: TextStyle(color: Colors.white54, fontSize: 8),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAqiCard() {
    final aqi = _selectedAirQuality?.usAqi;
    final color = _aqiColor(aqi);
    final category = _selectedAirQuality?.aqiCategory ?? 'Unavailable';

    return _glassContainer(
      padding: const EdgeInsets.all(15),
      borderRadius: BorderRadius.circular(25),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: lime.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: lime.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_outlined, color: lime, size: 12),
                    SizedBox(width: 5),
                    Text(
                      'MODEL DATA',
                      style: TextStyle(
                        color: lime,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _selectedLocation.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_selectedLoading)
                const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    color: lime,
                    strokeWidth: 1.7,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                _selectedLoading ? '...' : _formatAqi(aqi),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 43,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -2,
                ),
              ),
              const SizedBox(width: 9),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: aqi == null ? blueGray : color,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _selectedLoading ? 'Loading' : category,
                      style: TextStyle(
                        color: _aqiTextColor(aqi),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectedLoading
                        ? 'Fetching air quality'
                        : _selectedError ??
                              (aqi == null
                                  ? 'No AQI data available'
                                  : 'US Air Quality Index'),
                    maxLines: 2,
                    style: const TextStyle(color: blueGray, fontSize: 9),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  children: [
                    _pollutantItem(
                      'PM2.5',
                      _formatValue(_selectedAirQuality?.pm25),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 1,
                      height: 30,
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                    const SizedBox(width: 12),
                    _pollutantItem(
                      'PM10',
                      _formatValue(_selectedAirQuality?.pm10),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.access_time_rounded, color: blueGray, size: 12),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  _selectedAirQuality == null
                      ? 'Updated time unavailable'
                      : 'Data time: ${_formatTime(_selectedAirQuality!.time)}',
                  style: const TextStyle(color: blueGray, fontSize: 9),
                ),
              ),
              const Text(
                'Open-Meteo',
                style: TextStyle(color: Colors.white38, fontSize: 9),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _markerUpdateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final markers = _activeMarkers.map(_buildMarker).toList();

    final selectedMarkerVisible = _activeMarkers.any(
      (city) => _isSameLocation(city.location, _selectedLocation),
    );

    final isGpsSelected =
        _userPosition != null &&
        _isSameLocation(
          _selectedLocation,
          LocationModel(
            name: 'My Location',
            country: 'Current GPS Position',
            countryCode: '',
            latitude: _userPosition!.latitude,
            longitude: _userPosition!.longitude,
            timezone: 'auto',
          ),
        );

    if (!selectedMarkerVisible && !isGpsSelected) {
      markers.add(_buildSelectedMarker());
    }

    if (_userPosition != null) {
      markers.add(_buildUserLocationMarker());
    }

    return Scaffold(
      backgroundColor: mapBackground,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(
                _selectedLocation.latitude,
                _selectedLocation.longitude,
              ),
              initialZoom: _zoom,
              minZoom: 2,
              maxZoom: 18,
              backgroundColor: mapBackground,
              onMapReady: _onMapReady,
              onPositionChanged: (camera, hasGesture) {
                _zoom = camera.zoom;
                _visibleBounds = camera.visibleBounds;
                _scheduleMarkerUpdate(camera.zoom);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.airly.airly',
              ),
              MarkerLayer(markers: markers),
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _buildHeader(),
            ),
          ),
          Positioned(
            top: 112,
            left: 16,
            child: SafeArea(child: _buildLegend()),
          ),
          Positioned(
            top: 112,
            right: 16,
            child: SafeArea(child: _buildMapControls()),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 92,
            child: SafeArea(child: _buildAqiCard()),
          ),
        ],
      ),
    );
  }
}
