import 'package:flutter/material.dart';

class ErrorPage extends StatefulWidget {
  final VoidCallback onRetry;
  final VoidCallback onSearchAnotherCity;

  const ErrorPage({
    super.key,
    required this.onRetry,
    required this.onSearchAnotherCity,
  });

  @override
  State<ErrorPage> createState() => _ErrorPageState();
}

class _ErrorPageState extends State<ErrorPage> {
  bool _isRetrying = false;

  static const Color backgroundColor = Color(0xFFF7FAFC);
  static const Color darkColor = Color(0xFF212121);
  static const Color mutedColor = Color(0xFF4B5563);
  static const Color secondaryContainer = Color(0xFFCCE3F5);
  static const Color errorColor = Color(0xFFBA1A1A);
  static const Color errorContainer = Color(0xFFFFDAD6);

  void _handleRetry() {
    setState(() {
      _isRetrying = true;
    });

    widget.onRetry();

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _isRetrying = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: _buildErrorCard(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildIconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.pop(context),
          ),
          _buildIconButton(
            icon: Icons.info_outline_rounded,
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Station Network Info'),
                  content: const Text(
                    'Airly is currently unable to retrieve sensor data '
                    'from the selected location. The connection may be '
                    'temporarily unavailable.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: darkColor, size: 21),
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2C3E4C).withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildErrorIllustration(),
          const SizedBox(height: 20),
          _buildErrorBadge(),
          const SizedBox(height: 16),
          const Text(
            'Unable to Retrieve Sensor Data',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: darkColor,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              height: 1.25,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'The atmospheric telemetry node at this location is '
            'currently offline or unreachable. No live air index '
            'values can be verified.',
            textAlign: TextAlign.center,
            style: TextStyle(color: mutedColor, fontSize: 14, height: 1.7),
          ),
          const SizedBox(height: 28),
          _buildRetryButton(),
          const SizedBox(height: 12),
          _buildSearchButton(),
        ],
      ),
    );
  }

  Widget _buildErrorIllustration() {
    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: errorContainer.withOpacity(0.45),
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F4F6),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              Icons.cloud_off_rounded,
              size: 43,
              color: darkColor,
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: const Color(0xFFF87171),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Center(
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: errorContainer.withOpacity(0.55),
        borderRadius: BorderRadius.circular(30),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: errorColor),
          SizedBox(width: 8),
          Text(
            'HTTP 503 · Network Timeout',
            style: TextStyle(
              color: Color(0xFF93000A),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRetryButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _handleRetry,
        style: ElevatedButton.styleFrom(
          backgroundColor: darkColor,
          foregroundColor: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(50),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedRotation(
              turns: _isRetrying ? 0.5 : 0,
              duration: const Duration(milliseconds: 500),
              child: const Icon(Icons.refresh_rounded, size: 21),
            ),
            const SizedBox(width: 8),
            const Text(
              'Retry Request',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: widget.onSearchAnotherCity,
        style: ElevatedButton.styleFrom(
          backgroundColor: secondaryContainer,
          foregroundColor: const Color(0xFF344958),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(50),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_rounded, size: 21),
            SizedBox(width: 8),
            Text(
              'Search Another City',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
