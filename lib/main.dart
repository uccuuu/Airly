import 'package:flutter/material.dart';

import 'pages/dashboard_page.dart';
import 'pages/map_page.dart';

void main() {
  runApp(const AirlyApp());
}

class AirlyApp extends StatelessWidget {
  const AirlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Airly',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7FAFC),
        fontFamily: 'Lufga',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFEAFC5F),
          surface: const Color(0xFFF7FAFC),
        ),
      ),
      home: const AirlyHomePage(),
    );
  }
}

class AirlyHomePage extends StatefulWidget {
  const AirlyHomePage({super.key});

  @override
  State<AirlyHomePage> createState() => _AirlyHomePageState();
}

class _AirlyHomePageState extends State<AirlyHomePage> {
  int _selectedIndex = 1;

  void _changePage(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: _selectedIndex == 1
              ? DashboardPage(
                  key: const ValueKey('dashboard'),
                  onOpenMap: () => _changePage(0),
                )
              : const MapPage(key: ValueKey('map')),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 12,
          child: SafeArea(top: false, child: _buildBottomNavigation()),
        ),
      ],
    );
  }

  Widget _buildBottomNavigation() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF212121),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _navButton(
              icon: Icons.grid_view_rounded,
              index: 1,
              tooltip: 'Dashboard',
            ),
            const SizedBox(width: 6),
            _navButton(icon: Icons.map_outlined, index: 0, tooltip: 'Map'),
          ],
        ),
      ),
    );
  }

  Widget _navButton({
    required IconData icon,
    required int index,
    required String tooltip,
  }) {
    final selected = _selectedIndex == index;

    return IconButton(
      tooltip: tooltip,
      onPressed: () => _changePage(index),
      style: IconButton.styleFrom(
        backgroundColor: selected
            ? const Color(0xFFEAFC5F)
            : Colors.transparent,
        foregroundColor: selected ? const Color(0xFF212121) : Colors.white70,
        fixedSize: const Size(48, 48),
      ),
      icon: Icon(icon, size: 23),
    );
  }
}
