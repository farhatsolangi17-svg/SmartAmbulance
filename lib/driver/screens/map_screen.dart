import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class MapScreen extends StatefulWidget {
  final String patientName;
  final String patientLocation;
  final double patientLatitude;
  final double patientLongitude;

  const MapScreen({
    super.key,
    required this.patientName,
    required this.patientLocation,
    required this.patientLatitude,
    required this.patientLongitude,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();

  StreamSubscription<Position>? _positionSubscription;

  Position? _currentPosition;

  List<LatLng> _routePoints = [];

  MapCamera? _currentCamera;

  double? _distanceKm;
  double? _etaMinutes;

  bool _locationLoading = true;
  bool _routeLoading = false;
  bool _locationPermissionDenied = false;

  DateTime? _lastRouteUpdate;

  @override
  void initState() {
    super.initState();
    _startLocationTracking();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }

  // ============================================================
  // START GPS LOCATION
  // ============================================================

  Future<void> _startLocationTracking() async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (!mounted) return;

        setState(() {
          _locationLoading = false;
        });

        _showMessage('Please enable location services.');

        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;

        setState(() {
          _locationLoading = false;
          _locationPermissionDenied = true;
        });

        return;
      }

      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
        _locationLoading = false;
      });

      await _calculateRoute(force: true);

      _positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 20,
            ),
          ).listen((Position position) {
            if (!mounted) return;

            setState(() {
              _currentPosition = position;
            });

            _maybeRecalculateRoute();
          });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _locationLoading = false;
      });

      _showMessage('Unable to get current location.');
    }
  }

  // ============================================================
  // ROUTE RECALCULATION
  // ============================================================

  void _maybeRecalculateRoute() {
    if (_currentPosition == null) return;

    if (_lastRouteUpdate != null) {
      final Duration difference = DateTime.now().difference(_lastRouteUpdate!);

      if (difference.inSeconds < 30) {
        return;
      }
    }

    _calculateRoute();
  }

  // ============================================================
  // CALCULATE REAL ROAD ROUTE USING OSRM
  // ============================================================

  Future<void> _calculateRoute({bool force = false}) async {
    if (_currentPosition == null) return;

    if (_routeLoading) return;

    if (!force && _lastRouteUpdate != null) {
      final Duration difference = DateTime.now().difference(_lastRouteUpdate!);

      if (difference.inSeconds < 30) {
        return;
      }
    }

    final double driverLatitude = _currentPosition!.latitude;

    final double driverLongitude = _currentPosition!.longitude;

    final double patientLatitude = widget.patientLatitude;

    final double patientLongitude = widget.patientLongitude;

    setState(() {
      _routeLoading = true;
    });

    try {
      final String url =
          'https://router.project-osrm.org/route/v1/driving/'
          '$driverLongitude,$driverLatitude;'
          '$patientLongitude,$patientLatitude'
          '?overview=full&geometries=geojson';

      final http.Response response = await http.get(
        Uri.parse(url),
        headers: const {'User-Agent': 'com.smartambulance.driver_app'},
      );

      if (response.statusCode != 200) {
        throw Exception('Route server error: ${response.statusCode}');
      }

      final Map<String, dynamic> data = jsonDecode(response.body);

      if (data['code'] != 'Ok') {
        throw Exception('No route found.');
      }

      final List<dynamic> routes = data['routes'] as List<dynamic>;

      if (routes.isEmpty) {
        throw Exception('No route available.');
      }

      final Map<String, dynamic> route = routes.first as Map<String, dynamic>;

      final double distanceMeters = (route['distance'] as num).toDouble();

      final double durationSeconds = (route['duration'] as num).toDouble();

      final List<dynamic> coordinates =
          route['geometry']['coordinates'] as List<dynamic>;

      final List<LatLng> points = coordinates
          .map<LatLng>(
            (dynamic coordinate) => LatLng(
              (coordinate[1] as num).toDouble(),
              (coordinate[0] as num).toDouble(),
            ),
          )
          .toList();

      if (!mounted) return;

      setState(() {
        _routePoints = points;
        _distanceKm = distanceMeters / 1000;
        _etaMinutes = durationSeconds / 60;
        _lastRouteUpdate = DateTime.now();
        _routeLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _routeLoading = false;
      });

      _showMessage('Route calculation failed.');
    }
  }

  // ============================================================
  // RECENTER DRIVER
  // ============================================================

  void _recenterOnDriver() {
    if (_currentPosition == null) {
      _showMessage('Driver location is not available yet.');
      return;
    }

    final LatLng driverLocation = LatLng(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
    );

    _mapController.move(driverLocation, 15.5);
  }

  // ============================================================
  // SHOW COMPLETE ROUTE
  // ============================================================

  void _showRoute() {
    if (_routePoints.length < 2) {
      _showMessage('Route is not available yet.');
      return;
    }

    double minLat = _routePoints.first.latitude;
    double maxLat = _routePoints.first.latitude;
    double minLon = _routePoints.first.longitude;
    double maxLon = _routePoints.first.longitude;

    for (final LatLng point in _routePoints) {
      if (point.latitude < minLat) {
        minLat = point.latitude;
      }

      if (point.latitude > maxLat) {
        maxLat = point.latitude;
      }

      if (point.longitude < minLon) {
        minLon = point.longitude;
      }

      if (point.longitude > maxLon) {
        maxLon = point.longitude;
      }
    }

    final LatLngBounds bounds = LatLngBounds(
      LatLng(minLat, minLon),
      LatLng(maxLat, maxLon),
    );

    _mapController.fitCamera(
      CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(80)),
    );
  }

  // ============================================================
  // DRIVER MARKER
  // ============================================================

  Marker _buildDriverMarker() {
    if (_currentPosition == null) {
      return Marker(
        point: LatLng(widget.patientLatitude, widget.patientLongitude),
        width: 1,
        height: 1,
        child: const SizedBox.shrink(),
      );
    }

    return Marker(
      point: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
      width: 58,
      height: 58,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 8,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Center(
          child: Icon(Icons.local_shipping, color: Colors.red, size: 34),
        ),
      ),
    );
  }

  // ============================================================
  // PATIENT MARKER
  // ============================================================

  Marker _buildPatientMarker() {
    return Marker(
      point: LatLng(widget.patientLatitude, widget.patientLongitude),
      width: 58,
      height: 58,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 8,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Center(
          child: Icon(Icons.person, color: Colors.blue, size: 34),
        ),
      ),
    );
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final LatLng patientPoint = LatLng(
      widget.patientLatitude,
      widget.patientLongitude,
    );

    final LatLng initialCenter = _currentPosition != null
        ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
        : patientPoint;

    return Scaffold(
      body: Stack(
        children: [
          // ======================================================
          // OPEN STREET MAP
          // ======================================================

          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: 14.5,
              minZoom: 3,
              maxZoom: 19,
              onPositionChanged: (MapCamera camera, bool hasGesture) {
                _currentCamera = camera;

                if (mounted) {
                  setState(() {});
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.smartambulance.driver_app',
              ),

              // ==================================================
              // CUSTOM BLUE ROUTE
              // ==================================================
              if (_routePoints.length >= 2)
                IgnorePointer(
                  child: CustomPaint(
                    painter: _RoutePainter(
                      routePoints: _routePoints,
                      camera: _currentCamera,
                    ),
                    size: Size.infinite,
                  ),
                ),

              // ==================================================
              // MARKERS
              // ==================================================
              MarkerLayer(
                markers: [
                  _buildPatientMarker(),
                  if (_currentPosition != null) _buildDriverMarker(),
                ],
              ),
            ],
          ),

          // ======================================================
          // TOP HEADER
          // ======================================================
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  height: 58,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: const Icon(
                          Icons.arrow_back,
                          color: Colors.black87,
                        ),
                      ),
                      const Expanded(
                        child: Text(
                          'Emergency Navigation',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ======================================================
          // DISTANCE + ETA
          // ======================================================
          Positioned(
            left: 20,
            right: 20,
            bottom: 25,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.20),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.route, color: Colors.blue, size: 26),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Distance',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _distanceKm != null
                                    ? '${_distanceKm!.toStringAsFixed(1)} km'
                                    : 'Calculating...',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 40,
                      width: 1,
                      color: Colors.grey.shade300,
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Icon(
                            Icons.access_time,
                            color: Colors.orange,
                            size: 26,
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'ETA',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _etaMinutes != null
                                    ? '${_etaMinutes!.round()} min'
                                    : 'Calculating...',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ======================================================
          // MAP CONTROLS
          // ======================================================
          Positioned(
            right: 15,
            bottom: 125,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  _mapButton(
                    icon: Icons.alt_route,
                    tooltip: 'Show route',
                    onPressed: _showRoute,
                  ),
                  const SizedBox(height: 10),
                  _mapButton(
                    icon: Icons.my_location,
                    tooltip: 'My location',
                    onPressed: _recenterOnDriver,
                  ),
                  const SizedBox(height: 10),
                  _mapButton(
                    icon: Icons.refresh,
                    tooltip: 'Refresh route',
                    onPressed: () {
                      _calculateRoute(force: true);
                    },
                  ),
                ],
              ),
            ),
          ),

          // ======================================================
          // ROUTE LOADING
          // ======================================================
          if (_routeLoading)
            Positioned(
              top: 82,
              right: 20,
              child: SafeArea(
                bottom: false,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Updating route...',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ======================================================
          // LOCATION LOADING
          // ======================================================
          if (_locationLoading)
            Container(
              color: Colors.white.withValues(alpha: 0.85),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text(
                      'Getting driver location...',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ======================================================
          // LOCATION PERMISSION
          // ======================================================
          if (_locationPermissionDenied)
            Positioned(
              left: 20,
              right: 20,
              bottom: 120,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.20),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(Icons.location_off, color: Colors.red, size: 30),
                    const SizedBox(height: 8),
                    const Text(
                      'Location permission is required',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () async {
                        await Geolocator.openAppSettings();
                      },
                      child: const Text('Open Location Settings'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // MAP BUTTON
  // ============================================================

  Widget _mapButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.white,
      elevation: 5,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: Colors.black87, size: 25),
          ),
        ),
      ),
    );
  }
}

// ==================================================================
// CUSTOM ROUTE PAINTER
// ==================================================================

class _RoutePainter extends CustomPainter {
  final List<LatLng> routePoints;
  final MapCamera? camera;

  _RoutePainter({required this.routePoints, required this.camera});

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    if (camera == null) return;

    if (routePoints.length < 2) return;

    final ui.Path path = ui.Path();

    bool firstPoint = true;

    for (final LatLng point in routePoints) {
      final Offset screenPoint = camera!.latLngToScreenOffset(point);

      if (firstPoint) {
        path.moveTo(screenPoint.dx, screenPoint.dy);

        firstPoint = false;
      } else {
        path.lineTo(screenPoint.dx, screenPoint.dy);
      }
    }

    // ==========================================================
    // WHITE ROUTE OUTLINE
    // ==========================================================

    final ui.Paint outlinePaint = ui.Paint()
      ..color = Colors.white
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = ui.StrokeCap.round
      ..strokeJoin = ui.StrokeJoin.round;

    canvas.drawPath(path, outlinePaint);

    // ==========================================================
    // BLUE ROUTE
    // ==========================================================

    final ui.Paint routePaint = ui.Paint()
      ..color = Colors.blue
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = ui.StrokeCap.round
      ..strokeJoin = ui.StrokeJoin.round;

    canvas.drawPath(path, routePaint);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) {
    return oldDelegate.routePoints != routePoints ||
        oldDelegate.camera != camera;
  }
}
