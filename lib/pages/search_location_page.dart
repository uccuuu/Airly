import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/location_model.dart';
import '../services/geocoding_service.dart';

class SearchLocationPage extends StatefulWidget {
  const SearchLocationPage({super.key});

  @override
  State<SearchLocationPage> createState() => _SearchLocationPageState();
}

class _SearchLocationPageState extends State<SearchLocationPage> {
  final TextEditingController _searchController = TextEditingController();

  Timer? _debounce;

  List<LocationModel> _searchResults = [];
  List<LocationModel> _searchHistory = [];

  bool _isLoading = false;
  bool _isHistoryLoading = true;
  String? _errorMessage;
  bool _hasSearched = false;

  static const Color backgroundColor = Color(0xFFF7FAFC);
  static const Color primaryColor = Color(0xFFEAFC5F);
  static const Color darkColor = Color(0xFF212121);
  static const Color secondaryColor = Color(0xFF899FB0);

  static const String _historyKey = 'airly_search_history';
  static const int _maxHistory = 10;

  final List<String> _popularCities = [
    'Tokyo',
    'London',
    'New York',
    'Paris',
    'Seoul',
    'Jakarta',
    'Singapore',
    'Makassar',
    'Sydney',
    'Dubai',
  ];

  @override
  void initState() {
    super.initState();
    _loadSearchHistory();
  }

  Future<void> _loadSearchHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedHistory = prefs.getStringList(_historyKey) ?? [];

      final history = savedHistory.map((item) {
        final data = jsonDecode(item) as Map<String, dynamic>;

        return LocationModel(
          name: data['name'] ?? '',
          country: data['country'] ?? '',
          admin1: data['admin1'],
          countryCode: data['countryCode'],
          latitude: (data['latitude'] as num).toDouble(),
          longitude: (data['longitude'] as num).toDouble(),
          timezone: data['timezone'],
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _searchHistory = history;
        _isHistoryLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _searchHistory = [];
        _isHistoryLoading = false;
      });
    }
  }

  Future<void> _saveSearchHistory(LocationModel location) async {
    final prefs = await SharedPreferences.getInstance();

    final locationKey =
        '${location.name.toLowerCase()}_${location.country.toLowerCase()}';

    final updatedHistory = _searchHistory.where((item) {
      final itemKey =
          '${item.name.toLowerCase()}_${item.country.toLowerCase()}';

      return itemKey != locationKey;
    }).toList();

    updatedHistory.insert(0, location);

    if (updatedHistory.length > _maxHistory) {
      updatedHistory.removeRange(_maxHistory, updatedHistory.length);
    }

    final encodedHistory = updatedHistory.map((item) {
      return jsonEncode({
        'name': item.name,
        'country': item.country,
        'admin1': item.admin1,
        'countryCode': item.countryCode,
        'latitude': item.latitude,
        'longitude': item.longitude,
        'timezone': item.timezone,
      });
    }).toList();

    await prefs.setStringList(_historyKey, encodedHistory);

    if (!mounted) return;

    setState(() {
      _searchHistory = updatedHistory;
    });
  }

  Future<void> _removeHistoryItem(LocationModel location) async {
    final prefs = await SharedPreferences.getInstance();

    final updatedHistory = _searchHistory.where((item) {
      return !(item.name.toLowerCase() == location.name.toLowerCase() &&
          item.country.toLowerCase() == location.country.toLowerCase());
    }).toList();

    final encodedHistory = updatedHistory.map((item) {
      return jsonEncode({
        'name': item.name,
        'country': item.country,
        'admin1': item.admin1,
        'countryCode': item.countryCode,
        'latitude': item.latitude,
        'longitude': item.longitude,
        'timezone': item.timezone,
      });
    }).toList();

    await prefs.setStringList(_historyKey, encodedHistory);

    if (!mounted) return;

    setState(() {
      _searchHistory = updatedHistory;
    });
  }

  Future<void> _clearSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);

    if (!mounted) return;

    setState(() {
      _searchHistory = [];
    });
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();

    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isLoading = false;
        _errorMessage = null;
        _hasSearched = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    _debounce = Timer(const Duration(milliseconds: 450), () {
      _searchLocations(query.trim());
    });
  }

  Future<void> _searchLocations(String query) async {
    try {
      final results = await GeocodingService.searchLocations(query);

      if (!mounted) return;

      setState(() {
        _searchResults = results;
        _isLoading = false;
        _hasSearched = true;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _searchResults = [];
        _isLoading = false;
        _hasSearched = true;
        _errorMessage = 'Unable to search locations. Please try again.';
      });
    }
  }

  Future<void> _selectLocation(LocationModel location) async {
    await _saveSearchHistory(location);

    if (!mounted) return;

    Navigator.pop(context, location);
  }

  void _searchPopularCity(String city) {
    _searchController.text = city;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: city.length),
    );

    _onSearchChanged(city);
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');

    setState(() {});
  }

  void _showGpsUnavailable() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('GPS location will be available in a later update.'),
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCurrentLocation(),
                    const SizedBox(height: 28),
                    if (hasQuery) ...[
                      _buildSearchResults(),
                    ] else ...[
                      _buildSearchHistory(),
                      const SizedBox(height: 28),
                      _buildPopularCities(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 18),
      decoration: const BoxDecoration(
        color: backgroundColor,
        border: Border(bottom: BorderSide(color: Color(0xFFE8EDF1), width: 1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE8EDF1)),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: darkColor,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Search Location',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: darkColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE1E8ED)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  color: secondaryColor,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (query) {
                      _debounce?.cancel();

                      if (query.trim().isNotEmpty) {
                        _searchLocations(query.trim());
                      }
                    },
                    style: const TextStyle(
                      color: darkColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Search city or country...',
                      hintStyle: TextStyle(color: secondaryColor, fontSize: 14),
                      border: InputBorder.none,
                      isCollapsed: true,
                    ),
                  ),
                ),
                if (_searchController.text.isNotEmpty)
                  GestureDetector(
                    onTap: _clearSearch,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: secondaryColor,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentLocation() {
    return GestureDetector(
      onTap: _showGpsUnavailable,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE8EDF1)),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.near_me_rounded,
                color: darkColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Current Location',
                    style: TextStyle(
                      color: darkColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Use GPS to detect your location',
                    style: TextStyle(color: secondaryColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: secondaryColor,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Searches',
              style: TextStyle(
                color: darkColor,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (_searchHistory.isNotEmpty)
              GestureDetector(
                onTap: _clearSearchHistory,
                child: const Text(
                  'Clear',
                  style: TextStyle(
                    color: secondaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (_isHistoryLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: darkColor,
                ),
              ),
            ),
          )
        else if (_searchHistory.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE8EDF1)),
            ),
            child: const Column(
              children: [
                Icon(Icons.history_rounded, color: secondaryColor, size: 30),
                SizedBox(height: 8),
                Text(
                  'No recent searches',
                  style: TextStyle(
                    color: darkColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Your searched locations will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: secondaryColor, fontSize: 12),
                ),
              ],
            ),
          )
        else
          ..._searchHistory.map(_buildHistoryItem),
      ],
    );
  }

  Widget _buildHistoryItem(LocationModel location) {
    return GestureDetector(
      onTap: () => _selectLocation(location),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4F7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.history_rounded,
                color: secondaryColor,
                size: 21,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    location.name,
                    style: const TextStyle(
                      color: darkColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (location.admin1 != null &&
                          location.admin1!.isNotEmpty)
                        location.admin1!,
                      location.country,
                    ].join(', '),
                    style: const TextStyle(color: secondaryColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _removeHistoryItem(location),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.close_rounded,
                  color: secondaryColor,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Search Results',
          style: TextStyle(
            color: darkColor,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: CircularProgressIndicator(
                color: darkColor,
                strokeWidth: 2.5,
              ),
            ),
          )
        else if (_errorMessage != null)
          _buildMessage(icon: Icons.wifi_off_rounded, message: _errorMessage!)
        else if (_hasSearched && _searchResults.isEmpty)
          _buildMessage(
            icon: Icons.location_off_outlined,
            message: 'No locations found. Try another city or country.',
          )
        else
          ..._searchResults.map(_buildLocationResult),
      ],
    );
  }

  Widget _buildLocationResult(LocationModel location) {
    return GestureDetector(
      onTap: () => _selectLocation(location),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4F7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.location_on_outlined,
                color: secondaryColor,
                size: 21,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    location.name,
                    style: const TextStyle(
                      color: darkColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (location.admin1 != null &&
                          location.admin1!.isNotEmpty)
                        location.admin1!,
                      location.country,
                    ].join(', '),
                    style: const TextStyle(color: secondaryColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: secondaryColor,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularCities() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Explore Popular Cities',
          style: TextStyle(
            color: darkColor,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Search air quality in cities around the world.',
          style: TextStyle(color: secondaryColor, fontSize: 13),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 12,
          children: _popularCities.map((city) {
            return GestureDetector(
              onTap: () => _searchPopularCity(city),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE8EDF1)),
                ),
                child: Text(
                  city,
                  style: const TextStyle(
                    color: darkColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMessage({required IconData icon, required String message}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 36, color: secondaryColor),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: secondaryColor, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
