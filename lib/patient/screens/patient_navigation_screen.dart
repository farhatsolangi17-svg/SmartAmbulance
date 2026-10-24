import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class PatientNavigationScreen extends StatefulWidget {
  final String emergencyId;

  const PatientNavigationScreen({super.key, required this.emergencyId});

  @override
  State<PatientNavigationScreen> createState() =>
      _PatientNavigationScreenState();
}

class _PatientNavigationScreenState extends State<PatientNavigationScreen> {
  final MapController _mapController = MapController();

  StreamSubscription<DatabaseEvent>? _driverSubscription;

  LatLng? _patientLocation;
  LatLng? _driverLocation;

  List<LatLng> _routePoints = [];

  MapCamera? _currentCamera;

  double? _distanceKm;
  double? _etaMinutes;

  bool _loading = true;
  bool _routeLoading = false;

  DateTime? _lastRouteUpdate;

  @override
  void initState() {
    super.initState();
    _loadEmergency();
  }

  @override
  void dispose() {
    _driverSubscription?.cancel();
    super.dispose();
  }

  // ============================================================
  // LOAD EMERGENCY
  // ============================================================

  Future<void> _loadEmergency() async {
    try {
      final DocumentSnapshot snapshot = await FirebaseFirestore.instance
          .collection('emergencies')
          .doc(widget.emergencyId)
          .get();

      if (!snapshot.exists) {
        if (!mounted) return;

        setState(() {
          _loading = false;
        });

        _showMessage('Emergency not found.');
        return;
      }

      final Map<String, dynamic> data = snapshot.data() as Map<String, dynamic>;

      final dynamic latitude = data['latitude'];
      final dynamic longitude = data['longitude'];
      final String? driverId = data['driverId']?.toString();

      if (latitude == null || longitude == null) {
        if (!mounted) return;

        setState(() {
          _loading = false;
        });

        _showMessage('Patient location not available.');
        return;
      }

      final LatLng patientLocation = LatLng(
        (latitude as num).toDouble(),
        (longitude as num).toDouble(),
      );

      if (!mounted) return;

      setState(() {
        _patientLocation = patientLocation;
        _loading = false;
      });

      // Driver assigned?
      if (driverId != null && driverId.isNotEmpty) {
        _listenToDriverLocation(driverId);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      _showMessage('Unable to load emergency.');
    }
  }

  // ============================================================
  // LISTEN TO DRIVER LOCATION
  // ============================================================

  void _listenToDriverLocation(String driverId) {
    final DatabaseReference reference = FirebaseDatabase.instance.ref(
      'driverLocations/$driverId',
    );

    _driverSubscription = reference.onValue.listen((DatabaseEvent event) {
      final Object? value = event.snapshot.value;

      if (value == null) return;

      final Map<dynamic, dynamic> data = value as Map<dynamic, dynamic>;

      final dynamic latitude = data['latitude'];

      final dynamic longitude = data['longitude'];

      if (latitude == null || longitude == null) {
        return;
      }

      final LatLng newLocation = LatLng(
        (latitude as num).toDouble(),
        (longitude as num).toDouble(),
      );

      if (!mounted) return;

      setState(() {
        _driverLocation = newLocation;
      });

      _maybeRecalculateRoute();
    });
  }

  // ============================================================
  // ROUTE UPDATE
  // ============================================================

  void _maybeRecalculateRoute() {
    if (_driverLocation == null || _patientLocation == null) {
      return;
    }

    if (_lastRouteUpdate == null) {
      _calculateRoute(force: true);
      return;
    }

    final Duration difference = DateTime.now().difference(_lastRouteUpdate!);

    if (difference.inSeconds >= 30) {
      _calculateRoute();
    }
  }

  // ============================================================
  // OSRM ROUTE
  // ============================================================

  Future<void> _calculateRoute({bool force = false}) async {
    if (_driverLocation == null || _patientLocation == null) {
      return;
    }

    if (_routeLoading) return;

    if (!force && _lastRouteUpdate != null) {
      final Duration difference = DateTime.now().difference(_lastRouteUpdate!);

      if (difference.inSeconds < 30) {
        return;
      }
    }

    final double driverLatitude = _driverLocation!.latitude;

    final double driverLongitude = _driverLocation!.longitude;

    final double patientLatitude = _patientLocation!.latitude;

    final double patientLongitude = _patientLocation!.longitude;

    if (!mounted) return;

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
        headers: const {'User-Agent': 'com.smartambulance.patient_app'},
      );

      if (response.statusCode != 200) {
        throw Exception('Route server error');
      }

      final Map<String, dynamic> data = jsonDecode(response.body);

      if (data['code'] != 'Ok') {
        throw Exception('No route found');
      }

      final List<dynamic> routes = data['routes'] as List<dynamic>;

      if (routes.isEmpty) {
        throw Exception('No route available');
      }

      final Map<String, dynamic> route = routes.first as Map<String, dynamic>;

      final double distanceMeters = (route['distance'] as num).toDouble();

      final double durationSeconds = (route['duration'] as num).toDouble();

      final List<dynamic> coordinates =
          route['geometry']['coordinates'] as List<dynamic>;

      final List<LatLng> points = coordinates.map<LatLng>((dynamic coordinate) {
        return LatLng(
          (coordinate[1] as num).toDouble(),
          (coordinate[0] as num).toDouble(),
        );
      }).toList();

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
  // CENTER ON AMBULANCE
  // ============================================================

  void _centerOnAmbulance() {
    if (_driverLocation == null) {
      _showMessage('Ambulance location is not available yet.');
      return;
    }

    _mapController.move(_driverLocation!, 15.5);
  }

  // ============================================================
  // CENTER ON PATIENT
  // ============================================================

  void _centerOnPatient() {
    if (_patientLocation == null) {
      return;
    }

    _mapController.move(_patientLocation!, 15.5);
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
  // REFRESH ROUTE
  // ============================================================

  void _refreshRoute() {
    _lastRouteUpdate = null;

    _calculateRoute(force: true);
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
    final LatLng patientPoint =
        _patientLocation ?? const LatLng(34.1688, 73.2215);

    final LatLng initialCenter = _driverLocation ?? patientPoint;

    return Scaffold(
      body: Stack(
        children: [
          // ======================================================
          // SAME MAP SYSTEM AS DRIVER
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

                userAgentPackageName: 'com.smartambulance.patient_app',
              ),

              // ==================================================
              // SAME CUSTOM ROUTE AS DRIVER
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
                  // Patient
                  if (_patientLocation != null) _buildPatientMarker(),

                  // Ambulance
                  if (_driverLocation != null) _buildAmbulanceMarker(),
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
                          'Ambulance Navigation',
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
          // MAP BUTTONS
          // ======================================================
          Positioned(
            right: 15,
            bottom: 125,

            child: SafeArea(
              top: false,

              child: Column(
                children: [
                  _mapButton(
                    icon: Icons.local_shipping,
                    tooltip: 'Ambulance location',
                    onPressed: _centerOnAmbulance,
                  ),

                  const SizedBox(height: 10),

                  _mapButton(
                    icon: Icons.person,
                    tooltip: 'Patient location',
                    onPressed: _centerOnPatient,
                  ),

                  const SizedBox(height: 10),

                  _mapButton(
                    icon: Icons.alt_route,
                    tooltip: 'Show route',
                    onPressed: _showRoute,
                  ),

                  const SizedBox(height: 10),

                  _mapButton(
                    icon: Icons.refresh,
                    tooltip: 'Refresh route',
                    onPressed: _refreshRoute,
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
          // WAITING FOR AMBULANCE
          // ======================================================
          if (_driverLocation == null)
            Positioned(
              left: 20,
              right: 20,
              top: 85,

              child: Container(
                padding: const EdgeInsets.all(14),

                decoration: BoxDecoration(
                  color: Colors.orange.shade700,

                  borderRadius: BorderRadius.circular(14),
                ),

                child: const Row(
                  children: [
                    Icon(Icons.location_searching, color: Colors.white),

                    SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'Waiting for ambulance location...',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ======================================================
          // LOADING
          // ======================================================
          if (_loading)
            Container(
              color: Colors.white.withValues(alpha: 0.85),

              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    CircularProgressIndicator(),

                    SizedBox(height: 12),

                    Text(
                      'Loading emergency...',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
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
  // AMBULANCE MARKER
  // ============================================================

  Marker _buildAmbulanceMarker() {
    return Marker(
      point: _driverLocation!,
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
      point: _patientLocation!,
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

// ================================================================
// SAME ROUTE PAINTER AS DRIVER
// ================================================================

class _RoutePainter extends CustomPainter {
  final List<LatLng> routePoints;
  final MapCamera? camera;

  _RoutePainter({required this.routePoints, required this.camera});

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    if (camera == null) return;

    if (routePoints.length < 2) {
      return;
    }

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

    // White outline
    final ui.Paint outlinePaint = ui.Paint()
      ..color = Colors.white
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = ui.StrokeCap.round
      ..strokeJoin = ui.StrokeJoin.round;

    canvas.drawPath(path, outlinePaint);

    // Blue route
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
