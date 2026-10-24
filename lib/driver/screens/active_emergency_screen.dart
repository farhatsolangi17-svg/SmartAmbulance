import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../services/emergency_service.dart';
import 'driver_hospital_chat_screen.dart';
import 'driver_home_screen.dart';
import 'map_screen.dart';
import 'driver_chat_screen.dart';

class ActiveEmergencyScreen extends StatefulWidget {
  final String emergencyId;
  final String patientName;
  final String location;
  final String emergencyType;
  final double patientLatitude;
  final double patientLongitude;

  const ActiveEmergencyScreen({
    super.key,
    required this.emergencyId,
    required this.patientName,
    required this.location,
    required this.emergencyType,
    required this.patientLatitude,
    required this.patientLongitude,
  });

  @override
  State<ActiveEmergencyScreen> createState() => _ActiveEmergencyScreenState();
}

class _ActiveEmergencyScreenState extends State<ActiveEmergencyScreen> {
  final EmergencyService _emergencyService = EmergencyService();

  StreamSubscription<Position>? _positionSubscription;

  Position? _currentPosition;
  Position? _previousPosition;

  bool _locationLoading = true;
  bool _emergencyStarting = true;
  bool _emergencyActive = false;
  bool _completingEmergency = false;

  String _locationStatus = 'Getting driver location...';

  double? _distanceKm;
  int? _etaMinutes;

  double _totalDistanceMeters = 0;

  @override
  void initState() {
    super.initState();
    _startEmergency();
  }

  // ============================================================
  // START EMERGENCY
  // ============================================================

  Future<void> _startEmergency() async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _emergencyStarting = false;
        _locationLoading = false;
        _locationStatus = 'Driver is not logged in.';
      });
      return;
    }

    try {
      await _emergencyService.startEmergency(
        emergencyId: widget.emergencyId,
        driverId: user.uid,
      );

      if (!mounted) return;

      setState(() {
        _emergencyActive = true;
        _emergencyStarting = false;
      });

      await _startLiveLocation();
    } catch (e) {
      // If emergency is already Active, allow driver to continue.
      try {
        final DocumentSnapshot<Map<String, dynamic>> emergency =
            await FirebaseFirestore.instance
                .collection('emergencies')
                .doc(widget.emergencyId)
                .get();

        final Map<String, dynamic> data = emergency.data() ?? {};

        final String status = data['status']?.toString() ?? '';
        final String driverId = data['driverId']?.toString() ?? '';

        if (status == 'Active' && driverId == user.uid) {
          if (!mounted) return;

          setState(() {
            _emergencyActive = true;
            _emergencyStarting = false;
          });

          await _startLiveLocation();
          return;
        }
      } catch (_) {}

      if (!mounted) return;

      setState(() {
        _emergencyStarting = false;
        _locationLoading = false;
        _locationStatus = 'Unable to start emergency.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to start emergency: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ============================================================
  // LIVE DRIVER LOCATION
  // ============================================================

  Future<void> _startLiveLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (!mounted) return;

        setState(() {
          _locationLoading = false;
          _locationStatus = 'Please turn on GPS/location service.';
        });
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
          _locationStatus = 'Location permission denied.';
        });
        return;
      }

      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      _previousPosition = position;

      await _updateDriverLocation(position);

      _updateDistanceEta(position);

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
        _locationLoading = false;
        _locationStatus = 'Live GPS active • Firebase connected';
      });

      _positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
            ),
          ).listen(
            (position) async {
              if (!_emergencyActive || _completingEmergency) {
                return;
              }

              _calculateTravelledDistance(position);

              try {
                await _updateDriverLocation(position);
              } catch (_) {
                // Error already handled by _updateDriverLocation.
              }

              _updateDistanceEta(position);

              if (!mounted || !_emergencyActive) return;

              setState(() {
                _currentPosition = position;
                _locationStatus = 'Live GPS active • Firebase connected';
              });
            },
            onError: (error) {
              if (!mounted || _completingEmergency) return;

              setState(() {
                _locationStatus = 'GPS stream error: $error';
              });
            },
          );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _locationLoading = false;
        _locationStatus = 'GPS/Firebase error: $e';
      });
    }
  }

  // ============================================================
  // CALCULATE TRAVELLED DISTANCE
  // ============================================================

  void _calculateTravelledDistance(Position position) {
    if (_previousPosition == null) {
      _previousPosition = position;
      return;
    }

    final double meters = Geolocator.distanceBetween(
      _previousPosition!.latitude,
      _previousPosition!.longitude,
      position.latitude,
      position.longitude,
    );

    if (meters > 0 && meters < 100) {
      _totalDistanceMeters += meters;
    }

    _previousPosition = position;
  }

  // ============================================================
  // UPDATE DRIVER LOCATION
  // REALTIME DATABASE
  // ============================================================

  Future<void> _updateDriverLocation(Position position) async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Driver is not logged in.');
    }

    try {
      await FirebaseDatabase.instance.ref('driverLocations/${user.uid}').set({
        'driverId': user.uid,
        'emergencyId': widget.emergencyId,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracy': position.accuracy,
        'speed': position.speed,
        'heading': position.heading,
        'totalDistanceMeters': _totalDistanceMeters,
        'timestamp': ServerValue.timestamp,
        'isActive': true,
      });
    } catch (e) {
      if (mounted && !_completingEmergency) {
        setState(() {
          _locationStatus = 'Firebase location update failed: $e';
        });
      }

      rethrow;
    }
  }

  // ============================================================
  // DISTANCE + ETA
  // ============================================================

  void _updateDistanceEta(Position position) {
    final double meters = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      widget.patientLatitude,
      widget.patientLongitude,
    );

    final double distanceKm = meters / 1000;

    double speed = position.speed * 3.6;

    // If GPS speed is too low/unavailable,
    // use 40 km/h as estimated ambulance speed.
    if (speed < 10) {
      speed = 40;
    }

    final int eta = ((distanceKm / speed) * 60).ceil();

    if (!mounted || _completingEmergency) return;

    setState(() {
      _distanceKm = distanceKm;
      _etaMinutes = eta < 1 ? 1 : eta;
    });
  }

  // ============================================================
  // COMPLETE EMERGENCY
  // Active → Completed → Driver Home
  // ============================================================

  Future<void> _completeEmergency() async {
    if (_completingEmergency) {
      return;
    }

    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Driver is not logged in.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (!mounted) return;

    setState(() {
      _completingEmergency = true;
      _emergencyActive = false;
    });

    // Stop GPS stream immediately.
    await _positionSubscription?.cancel();
    _positionSubscription = null;

    try {
      // ----------------------------------------------------------
      // 1. Mark driver location inactive
      // ----------------------------------------------------------

      try {
        await FirebaseDatabase.instance
            .ref('driverLocations/${user.uid}')
            .update({
              'totalDistanceMeters': _totalDistanceMeters,
              'isActive': false,
              'timestamp': ServerValue.timestamp,
            });
      } catch (_) {
        // Do not stop emergency completion if location cleanup fails.
      }

      // ----------------------------------------------------------
      // 2. Complete emergency in Firestore
      // ----------------------------------------------------------

      await _emergencyService.completeEmergency(
        emergencyId: widget.emergencyId,
        driverId: user.uid,
      );

      // ----------------------------------------------------------
      // 3. Save final distance
      // ----------------------------------------------------------

      try {
        await FirebaseFirestore.instance
            .collection('emergencies')
            .doc(widget.emergencyId)
            .update({
              'totalDistanceMeters': _totalDistanceMeters,
              'totalDistanceKm': _totalDistanceMeters / 1000,
            });
      } catch (_) {
        // Emergency is already completed, so don't block navigation.
      }

      if (!mounted) return;

      // ----------------------------------------------------------
      // 4. DIRECTLY REPLACE ACTIVE SCREEN WITH DRIVER HOME
      // ----------------------------------------------------------

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DriverHomeScreen()),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _completingEmergency = false;
        _emergencyActive = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to complete emergency: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  // ============================================================
  // CONFIRM END EMERGENCY
  // ============================================================

  Future<void> _confirmEndEmergency() async {
    if (_completingEmergency || !_emergencyActive) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('End Emergency?'),
          content: const Text(
            'Are you sure you want to complete this emergency?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('End Emergency'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;

    if (confirmed == true) {
      await _completeEmergency();
    }
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }

  // ============================================================
  // GPS CARD
  // ============================================================

  Widget _gpsCard() {
    if (_locationLoading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 14),
              Text('Getting driver GPS...'),
            ],
          ),
        ),
      );
    }

    if (_currentPosition == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(_locationStatus),
        ),
      );
    }

    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.gps_fixed, color: Colors.green),
                SizedBox(width: 10),
                Text(
                  'Driver Live GPS',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Lat: ${_currentPosition!.latitude.toStringAsFixed(6)}'),
            Text('Lng: ${_currentPosition!.longitude.toStringAsFixed(6)}'),
            Text(
              'Accuracy: '
              '${_currentPosition!.accuracy.toStringAsFixed(1)} m',
            ),
            Text(
              'Speed: '
              '${(_currentPosition!.speed * 3.6).toStringAsFixed(1)} km/h',
            ),
            const SizedBox(height: 5),
            Text(
              _locationStatus,
              style: TextStyle(
                color:
                    _locationStatus.contains('failed') ||
                        _locationStatus.contains('error')
                    ? Colors.red
                    : Colors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final double coveredKm = _totalDistanceMeters / 1000;

    if (_emergencyStarting) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Active Emergency'),
          centerTitle: true,
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.red),
              SizedBox(height: 16),
              Text(
                'Starting emergency...',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: !_completingEmergency,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Active Emergency'),
          centerTitle: true,
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --------------------------------------------------
              // EMERGENCY STATUS
              // --------------------------------------------------

              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.emergency, color: Colors.red, size: 35),
                      const SizedBox(width: 12),
                      Text(
                        _emergencyActive
                            ? 'Emergency Active'
                            : 'Completing Emergency...',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // --------------------------------------------------
              // PATIENT INFORMATION
              // --------------------------------------------------
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Patient Information',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text('Patient: ${widget.patientName}'),
                      const SizedBox(height: 8),
                      Text('Location: ${widget.location}'),
                      const SizedBox(height: 8),
                      Text('Emergency: ${widget.emergencyType}'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // --------------------------------------------------
              // PATIENT GPS
              // --------------------------------------------------
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Patient GPS Location',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Latitude: '
                        '${widget.patientLatitude.toStringAsFixed(6)}',
                      ),
                      Text(
                        'Longitude: '
                        '${widget.patientLongitude.toStringAsFixed(6)}',
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // --------------------------------------------------
              // DRIVER GPS
              // --------------------------------------------------
              _gpsCard(),

              const SizedBox(height: 16),

              // --------------------------------------------------
              // OPEN NAVIGATION
              // --------------------------------------------------
              ElevatedButton.icon(
                onPressed: _completingEmergency
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MapScreen(
                              patientName: widget.patientName,
                              patientLocation: widget.location,
                              patientLatitude: widget.patientLatitude,
                              patientLongitude: widget.patientLongitude,
                            ),
                          ),
                        );
                      },
                icon: const Icon(Icons.navigation),
                label: const Text('Open Navigation'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),

              const SizedBox(height: 16),

              // --------------------------------------------------
              // DISTANCE + ETA
              // --------------------------------------------------
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.route,
                              color: Colors.blue,
                              size: 30,
                            ),
                            const SizedBox(height: 5),
                            const Text('Distance to Patient'),
                            const SizedBox(height: 3),
                            Text(
                              _distanceKm == null
                                  ? 'Calculating...'
                                  : '${_distanceKm!.toStringAsFixed(2)} km',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 55,
                        width: 1,
                        color: Colors.grey.shade300,
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.access_time,
                              color: Colors.orange,
                              size: 30,
                            ),
                            const SizedBox(height: 5),
                            const Text('ETA'),
                            const SizedBox(height: 3),
                            Text(
                              _etaMinutes == null
                                  ? 'Calculating...'
                                  : '$_etaMinutes min',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // --------------------------------------------------
              // DISTANCE COVERED
              // --------------------------------------------------
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.directions_car,
                        color: Colors.green,
                        size: 30,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Distance Covered',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        '${coveredKm.toStringAsFixed(2)} km',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              // --------------------------------------------------
              // HOSPITAL CHAT
              // --------------------------------------------------
              Card(
                child: ListTile(
                  leading: const Icon(Icons.chat, color: Colors.blue),
                  title: const Text('Hospital Chat'),
                  subtitle: const Text('Chat with hospital during emergency'),
                  onTap: _completingEmergency
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DriverHospitalChatScreen(
                                emergencyId: widget.emergencyId,
                              ),
                            ),
                          );
                        },
                ),
              ),

              // --------------------------------------------------
              // CHAT WITH PATIENT
              // --------------------------------------------------
              Card(
                child: ListTile(
                  leading: const Icon(Icons.chat_rounded, color: Colors.green),
                  title: const Text('Chat with Patient'),
                  subtitle: const Text('Send messages to the patient'),
                  onTap: _completingEmergency
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DriverChatScreen(
                                emergencyId: widget.emergencyId,
                                patientName: widget.patientName,
                              ),
                            ),
                          );
                        },
                ),
              ),

              const SizedBox(height: 20),

              // --------------------------------------------------
              // END EMERGENCY
              // --------------------------------------------------
              ElevatedButton.icon(
                onPressed: (_emergencyActive && !_completingEmergency)
                    ? _confirmEndEmergency
                    : null,
                icon: _completingEmergency
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.stop_circle),
                label: Text(
                  _completingEmergency
                      ? 'Ending Emergency...'
                      : 'End Emergency',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey,
                  disabledForegroundColor: Colors.white70,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
