import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../../driver/screens/login_screen.dart';
import '../services/hospital_service.dart';
import '../widgets/dashboard_overview_cards.dart';
import '../widgets/hospital_emergency_card.dart';
import '../widgets/recent_requests_table.dart';
import '../widgets/request_statistics.dart';
import '../widgets/vital_card.dart';
import 'hospital_report_screen.dart';
import 'profile_screen.dart';

class HospitalDashboardScreen extends StatefulWidget {
  const HospitalDashboardScreen({super.key});

  @override
  State<HospitalDashboardScreen> createState() =>
      _HospitalDashboardScreenState();
}

class _HospitalDashboardScreenState extends State<HospitalDashboardScreen> {
  final HospitalService hospitalService = HospitalService();

  // ============================================================
  // CURRENT TEST PATIENT UID
  // ============================================================
  static const String testPatientUid = 'SnbdwapebGPuaZGWB6grSW2OmQO2';

  // ============================================================
  // REALTIME PATIENT VITALS REFERENCE
  // ============================================================
  late final DatabaseReference patientVitalsRef;

  @override
  void initState() {
    super.initState();

    // Directly listen to this patient's realtime vitals.
    //
    // Firebase structure expected:
    //
    // patientVitals
    //   └── SnbdwapebGPuaZGWB6grSW2OmQO2
    //         ├── heartRate: 78
    //         └── temperature: 36.7
    //
    patientVitalsRef = FirebaseDatabase.instance
        .ref('patientVitals')
        .child(testPatientUid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),

      // ========================================================
      // APP BAR
      // ========================================================
      appBar: AppBar(
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Hospital Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          // PROFILE
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),

          // LOGOUT
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              if (!context.mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),

      // ========================================================
      // BODY
      // ========================================================
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==================================================
            // HEADER
            // ==================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.local_hospital,
                      color: Colors.red,
                      size: 30,
                    ),
                  ),
                  SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hospital Control Center',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Monitor active emergency cases',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ==================================================
            // DASHBOARD OVERVIEW
            // ==================================================
            const SizedBox(height: 25),

            const Text(
              'Dashboard Overview',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 5),

            Text(
              'Real-time system statistics',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),

            const SizedBox(height: 15),

            const DashboardOverviewCards(),

            // ==================================================
            // RECENT REQUESTS
            // ==================================================
            const SizedBox(height: 25),

            const Text(
              'Recent Requests',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 5),

            Text(
              'Latest emergency requests',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),

            const SizedBox(height: 15),

            const RecentRequestsTable(),

            // ==================================================
            // REQUEST STATISTICS
            // ==================================================
            const SizedBox(height: 25),

            const Text(
              'Request Statistics',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 5),

            Text(
              'Emergency request status overview',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),

            const SizedBox(height: 15),

            const RequestStatistics(),

            // ==================================================
            // REPORTS
            // ==================================================
            const SizedBox(height: 25),

            const Text(
              'Reports',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 5),

            Text(
              'View and analyze hospital emergency reports',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),

            const SizedBox(height: 15),

            // ==================================================
            // RESPONSIVE REPORT CARD
            // ==================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bool isSmallScreen = constraints.maxWidth < 430;

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // REPORT ICON
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.assessment,
                          color: Colors.red,
                          size: 27,
                        ),
                      ),

                      const SizedBox(width: 14),

                      // TEXT CONTENT
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Emergency Reports',
                              maxLines: isSmallScreen ? 2 : 1,
                              softWrap: true,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'View emergency statistics and detailed reports.',
                              maxLines: 2,
                              softWrap: true,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 10),

                      // VIEW REPORTS BUTTON
                      Flexible(
                        flex: 0,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const HospitalReportScreen(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(
                              horizontal: isSmallScreen ? 9 : 14,
                              vertical: 12,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_forward, size: 17),
                          label: Text(
                            isSmallScreen ? 'Reports' : 'View Reports',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // ==================================================
            // ACTIVE EMERGENCIES
            // ==================================================
            const SizedBox(height: 25),

            const Text(
              'Active Emergencies',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 5),

            Text(
              'Accepted emergency requests',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),

            const SizedBox(height: 15),

            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: hospitalService.getActiveEmergencies(),
              builder: (context, snapshot) {
                // LOADING
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: CircularProgressIndicator(color: Colors.red),
                    ),
                  );
                }

                // ERROR
                if (snapshot.hasError) {
                  return const _ErrorCard(
                    message: 'Unable to load emergency cases.',
                  );
                }

                // DATA
                final emergencies = snapshot.data?.docs ?? [];

                // NO EMERGENCIES
                if (emergencies.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 55,
                          color: Colors.green.shade400,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No Active Emergencies',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'There are currently no active emergencies.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // EMERGENCY LIST
                return Column(
                  children: emergencies.map((document) {
                    final data = document.data();

                    final String patientName = _stringValue(
                      data['patientName'],
                    );

                    final String emergencyType = _stringValue(
                      data['emergencyType'],
                    );

                    final String status = _stringValue(data['status']);

                    final String driverId = _stringValue(data['driverId']);

                    final String location = _getLocation(data);

                    final String time = _formatTimestamp(data['createdAt']);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: HospitalEmergencyCard(
                        emergencyId: document.id,
                        patientName: patientName.isEmpty
                            ? 'Unknown Patient'
                            : patientName,
                        emergencyType: emergencyType.isEmpty
                            ? 'Medical Emergency'
                            : emergencyType,
                        status: status.isEmpty ? 'Unknown' : status,
                        driverId: driverId,
                        location: location,
                        time: time,
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            // ==================================================
            // PATIENT VITALS
            // ==================================================
            const SizedBox(height: 25),

            const Text(
              'Patient Vitals',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 5),

            Text(
              'Live patient health information',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),

            const SizedBox(height: 15),

            // ==================================================
            // DIRECT REAL-TIME FIREBASE DATABASE LISTENER
            // ==================================================
            StreamBuilder<DatabaseEvent>(
              stream: patientVitalsRef.onValue,
              builder: (context, snapshot) {
                String heartRate = '--';
                String temperature = '--';

                // ==================================================
                // REALTIME DATA
                // ==================================================
                if (snapshot.hasData) {
                  final dynamic value = snapshot.data!.snapshot.value;

                  if (value is Map) {
                    final dynamic heartRateValue = value['heartRate'];

                    final dynamic temperatureValue = value['temperature'];

                    if (heartRateValue != null) {
                      heartRate = heartRateValue.toString();
                    }

                    if (temperatureValue != null) {
                      temperature = temperatureValue.toString();
                    }
                  }
                }

                // ==================================================
                // ERROR
                // ==================================================
                if (snapshot.hasError) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.red.shade100),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: Colors.red.shade700),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Unable to load patient vitals.',
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // ==================================================
                // VITAL CARDS
                // ==================================================
                return Row(
                  children: [
                    Expanded(
                      child: VitalCard(
                        title: 'Heart Rate',
                        value: heartRate,
                        unit: 'BPM',
                        icon: Icons.favorite,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: VitalCard(
                        title: 'Temperature',
                        value: temperature,
                        unit: '°C',
                        icon: Icons.thermostat,
                      ),
                    ),
                  ],
                );
              },
            ),

            // ==================================================
            // INFORMATION
            // ==================================================
            const SizedBox(height: 25),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Colors.red.shade400),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Emergency information and patient '
                      'vitals are updated automatically '
                      'from Firebase.',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // STRING HELPER
  // ============================================================

  static String _stringValue(dynamic value) {
    if (value == null) {
      return '';
    }

    return value.toString();
  }

  // ============================================================
  // LOCATION HELPER
  // ============================================================

  static String _getLocation(Map<String, dynamic> data) {
    final dynamic location = data['location'];

    if (location != null && location.toString().trim().isNotEmpty) {
      return location.toString();
    }

    final dynamic latitude = data['patientLatitude'] ?? data['latitude'];

    final dynamic longitude = data['patientLongitude'] ?? data['longitude'];

    if (latitude != null && longitude != null) {
      return '$latitude, $longitude';
    }

    return 'Location unavailable';
  }

  // ============================================================
  // TIMESTAMP HELPER
  // ============================================================

  static String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) {
      return 'Time unavailable';
    }

    if (timestamp is Timestamp) {
      final DateTime dateTime = timestamp.toDate();

      final String hour = dateTime.hour.toString().padLeft(2, '0');

      final String minute = dateTime.minute.toString().padLeft(2, '0');

      return '${dateTime.day}/${dateTime.month}/'
          '${dateTime.year} $hour:$minute';
    }

    return timestamp.toString();
  }
}

// ====================================================================
// ERROR CARD
// ====================================================================

class _ErrorCard extends StatelessWidget {
  final String message;

  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: Colors.red.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
