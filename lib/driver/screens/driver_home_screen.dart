import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../services/emergency_service.dart';
import '../widgets/emergency_card.dart';
import 'active_emergency_screen.dart';
import 'emergency_details_screen.dart';
import 'history_screen.dart';
import 'login_screen.dart';
import 'my_location_screen.dart';
import 'profile_screen.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  final EmergencyService _emergencyService = EmergencyService();

  StreamSubscription<Position>? _locationSubscription;

  bool _isLoggingOut = false;

  String? get driverId => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _startLiveLocation();
  }

  // ============================================================
  // START GPS LOCATION
  // ============================================================

  Future<void> _startLiveLocation() async {
    final currentDriverId = driverId;

    if (currentDriverId == null) {
      return;
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        debugPrint('Location service is disabled.');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        debugPrint('Location permission denied.');
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('Location permission permanently denied.');
        return;
      }

      final Position currentPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      await _updateDriverLocation(currentDriverId, currentPosition);

      const LocationSettings locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      );

      _locationSubscription =
          Geolocator.getPositionStream(locationSettings: locationSettings)
              .listen((Position position) async {
                await _updateDriverLocation(currentDriverId, position);
              });
    } catch (e) {
      debugPrint('Location error: $e');
    }
  }

  // ============================================================
  // UPDATE DRIVER LOCATION
  // ============================================================

  Future<void> _updateDriverLocation(
    String currentDriverId,
    Position position,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(currentDriverId)
          .set({
            'latitude': position.latitude,
            'longitude': position.longitude,
            'isOnline': true,
            'lastLocationUpdate': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      debugPrint(
        'Driver location updated: '
        '${position.latitude}, ${position.longitude}',
      );
    } catch (e) {
      debugPrint('Unable to update driver location: $e');
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _locationSubscription?.cancel();
    super.dispose();
  }

  // ============================================================
  // OPEN PROFILE
  // ============================================================

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> _logout() async {
    if (_isLoggingOut) {
      return;
    }

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await _locationSubscription?.cancel();

      _locationSubscription = null;

      await FirebaseAuth.instance.signOut();

      if (!mounted) {
        return;
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoggingOut = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Firebase Logout Error: '
            '${e.code} - '
            '${e.message ?? 'Unknown error'}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoggingOut = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ============================================================
  // OPEN EMERGENCY DETAILS
  // ============================================================

  Future<void> _openEmergencyDetails(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> emergency,
  ) async {
    final data = emergency.data();

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EmergencyDetailsScreen(
          emergencyId: emergency.id,
          patientName: data['patientName'] ?? 'Emergency Patient',
          location: data['location'] ?? 'Patient Location',
          emergencyType: data['emergencyType'] ?? 'Medical Emergency',
          requestTime: _formatRequestTime(data['createdAt']),
          patientLatitude:
              (data['patientLatitude'] as num?)?.toDouble() ?? 34.1688,
          patientLongitude:
              (data['patientLongitude'] as num?)?.toDouble() ?? 73.2215,
        ),
      ),
    );

    if (!context.mounted) {
      return;
    }

    if (result == false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Emergency request rejected.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  // ============================================================
  // OPEN / RESUME ACTIVE EMERGENCY
  // ============================================================

  void _resumeActiveEmergency(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> emergency,
  ) {
    final data = emergency.data();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ActiveEmergencyScreen(
          emergencyId: emergency.id,
          patientName: data['patientName'] ?? 'Emergency Patient',
          location: data['location'] ?? 'Patient Location',
          emergencyType: data['emergencyType'] ?? 'Medical Emergency',
          patientLatitude:
              (data['patientLatitude'] as num?)?.toDouble() ?? 34.1688,
          patientLongitude:
              (data['patientLongitude'] as num?)?.toDouble() ?? 73.2215,
        ),
      ),
    );
  }

  // ============================================================
  // FORMAT REQUEST TIME
  // ============================================================

  String _formatRequestTime(dynamic timestamp) {
    if (timestamp is Timestamp) {
      final dateTime = timestamp.toDate();

      final hour = dateTime.hour.toString().padLeft(2, '0');

      final minute = dateTime.minute.toString().padLeft(2, '0');

      return '$hour:$minute';
    }

    return 'Just now';
  }

  // ============================================================
  // UPDATE AMBULANCE STATUS
  // ============================================================

  Future<void> _updateAmbulanceStatus(String status) async {
    final currentDriverId = driverId;

    if (currentDriverId == null) {
      return;
    }

    try {
      await _emergencyService.updateAmbulanceStatus(
        driverId: currentDriverId,
        status: status,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ambulance status updated to $status'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update ambulance status.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final currentDriverId = driverId;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Driver Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          // ====================================================
          // PROFILE
          // ====================================================

          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: _openProfile,
          ),

          // ====================================================
          // LOGOUT
          // ====================================================
          IconButton(
            tooltip: 'Logout',
            onPressed: _isLoggingOut ? null : _logout,
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.logout),
          ),
        ],
      ),
      body: currentDriverId == null
          ? const Center(
              child: Text(
                'Driver is not logged in.',
                style: TextStyle(fontSize: 16),
              ),
            )
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _emergencyService.getPendingEmergencies(currentDriverId),
              builder: (context, pendingSnapshot) {
                if (pendingSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (pendingSnapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Unable to load emergency requests.\n'
                        '${pendingSnapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final pendingEmergencies = (pendingSnapshot.data?.docs ?? [])
                    .where(
                      (doc) =>
                          doc
                              .data()['status']
                              ?.toString()
                              .toLowerCase()
                              .trim() ==
                          'pending',
                    )
                    .toList();

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _emergencyService.getActiveEmergencies(
                    currentDriverId,
                  ),
                  builder: (context, activeSnapshot) {
                    if (activeSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (activeSnapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Unable to load active emergency.\n'
                            '${activeSnapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    final activeEmergencies = (activeSnapshot.data?.docs ?? [])
                        .where(
                          (doc) =>
                              doc
                                  .data()['status']
                                  ?.toString()
                                  .toLowerCase()
                                  .trim() ==
                              'active',
                        )
                        .toList();

                    return _buildDashboard(
                      context,
                      pendingEmergencies,
                      activeEmergencies,
                    );
                  },
                );
              },
            ),
      bottomNavigationBar: _buildBottomActions(context),
    );
  }

  // ============================================================
  // DASHBOARD
  // ============================================================

  Widget _buildDashboard(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> pendingEmergencies,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> activeEmergencies,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildDriverStatusCard(),

          if (activeEmergencies.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Active Emergency',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...activeEmergencies.map((emergency) {
              final data = emergency.data();

              final patientName = data['patientName'] ?? 'Emergency Patient';

              final location = data['location'] ?? 'Patient Location';

              return Card(
                color: Colors.red.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.red.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.emergency,
                            color: Colors.red,
                            size: 32,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Emergency Active',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Patient: $patientName',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Location: $location',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            _resumeActiveEmergency(context, emergency);
                          },
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Resume Active Emergency'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],

          if (pendingEmergencies.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Emergency Requests',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...pendingEmergencies.map((emergency) {
              final data = emergency.data();

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: EmergencyCard(
                  patientName: data['patientName'] ?? 'Emergency Patient',
                  location: data['location'] ?? 'Patient Location',
                  status: data['status'] ?? 'pending',
                  onAccept: () {
                    _openEmergencyDetails(context, emergency);
                  },
                ),
              );
            }),
          ],

          if (pendingEmergencies.isEmpty && activeEmergencies.isEmpty)
            _buildNoEmergencyContent(),
        ],
      ),
    );
  }

  // ============================================================
  // NO EMERGENCY CONTENT
  // ============================================================

  Widget _buildNoEmergencyContent() {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Column(
        children: [
          Icon(
            Icons.local_hospital_outlined,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 20),
          const Text(
            'No Emergency Requests',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'You will see new emergency requests here automatically.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DRIVER STATUS CARD
  // ============================================================

  Widget _buildDriverStatusCard() {
    final currentDriverId = driverId;

    if (currentDriverId == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('drivers')
          .doc(currentDriverId)
          .snapshots(),
      builder: (context, snapshot) {
        String ambulanceStatus = 'Available';

        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data();

          if (data != null) {
            final savedStatus = data['ambulanceStatus'];

            if (savedStatus != null && savedStatus.toString().isNotEmpty) {
              ambulanceStatus = savedStatus.toString();
            }
          }
        }

        final statusColor = _getStatusColor(ambulanceStatus);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: statusColor),
            color: statusColor.withValues(alpha: 0.04),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(radius: 8, backgroundColor: statusColor),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Driver Online',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Waiting for emergency requests',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Switch(value: true, onChanged: null),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    color: statusColor,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Ambulance Status',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ambulanceStatus,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _isValidStatus(ambulanceStatus)
                    ? ambulanceStatus
                    : 'Available',
                decoration: InputDecoration(
                  labelText: 'Change Status',
                  prefixIcon: Icon(Icons.sync_alt, color: statusColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Available',
                    child: Text('Available'),
                  ),
                  DropdownMenuItem(value: 'On Route', child: Text('On Route')),
                  DropdownMenuItem(value: 'Busy', child: Text('Busy')),
                  DropdownMenuItem(
                    value: 'Maintenance',
                    child: Text('Maintenance'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }

                  _updateAmbulanceStatus(value);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // VALID STATUS
  // ============================================================

  bool _isValidStatus(String status) {
    const validStatuses = ['Available', 'On Route', 'Busy', 'Maintenance'];

    return validStatuses.contains(status);
  }

  // ============================================================
  // STATUS COLOR
  // ============================================================

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Available':
        return Colors.green;

      case 'On Route':
        return Colors.blue;

      case 'Busy':
        return Colors.orange;

      case 'Maintenance':
        return Colors.red;

      default:
        return Colors.grey;
    }
  }

  // ============================================================
  // BOTTOM ACTIONS
  // ============================================================

  Widget _buildBottomActions(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const MyLocationScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.location_on_outlined),
                label: const Text('My Location'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const EmergencyHistoryScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.history),
                label: const Text('History'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
