import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class MyLocationScreen extends StatefulWidget {
  const MyLocationScreen({super.key});

  @override
  State<MyLocationScreen> createState() => _MyLocationScreenState();
}

class _MyLocationScreenState extends State<MyLocationScreen> {
  Position? _currentPosition;

  bool _isLoading = false;

  String _message = 'Tap the button to get your current location.';

  @override
  void initState() {
    super.initState();

    // Screen open hote hi location automatically try karega.
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _message = 'Getting your GPS location...';
    });

    try {
      // Check whether phone GPS/location is ON.
      final bool serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (!mounted) return;

        setState(() {
          _isLoading = false;
          _message =
              'Location/GPS is OFF. Please turn it ON.';
        });

        return;
      }

      // Check permission.
      LocationPermission permission =
          await Geolocator.checkPermission();

      // Ask for permission if not already granted.
      if (permission == LocationPermission.denied) {
        permission =
            await Geolocator.requestPermission();
      }

      // Permission denied.
      if (permission == LocationPermission.denied) {
        if (!mounted) return;

        setState(() {
          _isLoading = false;
          _message =
              'Location permission was denied.';
        });

        return;
      }

      // Permission permanently denied.
      if (permission ==
          LocationPermission.deniedForever) {
        if (!mounted) return;

        setState(() {
          _isLoading = false;
          _message =
              'Location permission is blocked. Open App Settings and allow Location.';
        });

        return;
      }

      // Get actual current GPS position.
      final Position position =
          await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(
        const Duration(seconds: 20),
      );

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
        _isLoading = false;
        _message = 'Current location found.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _message =
            'Unable to get GPS location. Make sure Location is ON.';
      });
    }
  }

  Future<void> _openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  Future<void> _openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  @override
  Widget build(BuildContext context) {
    final position = _currentPosition;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Location',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: RefreshIndicator(
        onRefresh: _getCurrentLocation,

        child: ListView(
          physics:
              const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.all(20),

          children: [
            const SizedBox(height: 20),

            // Location icon
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.green.withValues(
                  alpha: 0.12,
                ),
              ),
              child: const Icon(
                Icons.location_on,
                size: 55,
                color: Colors.green,
              ),
            ),

            const SizedBox(height: 25),

            const Center(
              child: Text(
                'Driver Current Location',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 10),

            Center(
              child: Text(
                _message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 14,
                ),
              ),
            ),

            const SizedBox(height: 30),

            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(),
              ),

            if (position != null &&
                !_isLoading) ...[
              _locationCard(
                icon: Icons.my_location,
                title: 'Latitude',
                value:
                    position.latitude.toStringAsFixed(6),
              ),

              const SizedBox(height: 12),

              _locationCard(
                icon: Icons.explore,
                title: 'Longitude',
                value:
                    position.longitude.toStringAsFixed(6),
              ),

              const SizedBox(height: 12),

              _locationCard(
                icon: Icons.gps_fixed,
                title: 'GPS Accuracy',
                value:
                    '${position.accuracy.toStringAsFixed(1)} meters',
              ),

              const SizedBox(height: 12),

              _locationCard(
                icon: Icons.speed,
                title: 'Speed',
                value:
                    '${position.speed.toStringAsFixed(1)} m/s',
              ),

              const SizedBox(height: 25),

              Container(
                padding:
                    const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius:
                      BorderRadius.circular(14),
                  color: Colors.green.withValues(
                    alpha: 0.08,
                  ),
                  border: Border.all(
                    color: Colors.green,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Driver GPS location is available.',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 25),

            // Refresh location
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed:
                    _isLoading
                        ? null
                        : _getCurrentLocation,
                icon: const Icon(
                  Icons.refresh,
                ),
                label: const Text(
                  'Get My Location',
                  style: TextStyle(
                    fontSize: 16,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Open GPS settings
            OutlinedButton.icon(
              onPressed:
                  _openLocationSettings,
              icon: const Icon(
                Icons.location_searching,
              ),
              label: const Text(
                'Open Location Settings',
              ),
            ),

            const SizedBox(height: 8),

            // Open app permission settings
            TextButton(
              onPressed:
                  _openAppSettings,
              child: const Text(
                'Open App Permission Settings',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _locationCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius:
            BorderRadius.circular(14),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: Colors.green,
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        Colors.grey.shade600,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}