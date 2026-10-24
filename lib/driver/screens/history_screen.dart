import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'active_emergency_screen.dart';

class EmergencyHistoryScreen extends StatelessWidget {
  const EmergencyHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Emergency History')),
        body: const Center(child: Text('Please login again.')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Emergency History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('emergencies')
            .where('driverId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.red),
            );
          }

          if (snapshot.hasError) {
            return _errorView(
              'Unable to load emergency history.\n'
              '${snapshot.error}',
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _emptyView();
          }

          final List<QueryDocumentSnapshot<Map<String, dynamic>>> emergencies =
              [...snapshot.data!.docs];

          // Newest first.
          emergencies.sort((a, b) {
            final Timestamp? timeA = a.data()['createdAt'] as Timestamp?;

            final Timestamp? timeB = b.data()['createdAt'] as Timestamp?;

            if (timeA == null && timeB == null) {
              return 0;
            }

            if (timeA == null) {
              return 1;
            }

            if (timeB == null) {
              return -1;
            }

            return timeB.compareTo(timeA);
          });

          return RefreshIndicator(
            color: Colors.red,
            onRefresh: () async {
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(18),
              itemCount: emergencies.length,
              itemBuilder: (context, index) {
                final data = emergencies[index].data();

                return _historyCard(context, data, emergencies[index].id);
              },
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // HISTORY CARD
  // ============================================================

  Widget _historyCard(
    BuildContext context,
    Map<String, dynamic> data,
    String emergencyId,
  ) {
    final String rawStatus = data['status']?.toString() ?? 'Unknown';

    final String status = _displayStatus(rawStatus);

    final String patientName =
        data['patientName']?.toString() ?? 'Unknown Patient';

    final String emergencyType =
        data['emergencyType']?.toString() ?? 'Medical Emergency';

    final String location =
        data['location']?.toString() ?? 'Location unavailable';

    final double patientLatitude = _toDouble(
      data['patientLatitude'] ?? data['latitude'],
    );

    final double patientLongitude = _toDouble(
      data['patientLongitude'] ?? data['longitude'],
    );

    final double totalDistance = _toDouble(data['totalDistanceMeters']);

    final String dateTime = _formatDateTime(
      data['completedAt'] ??
          data['acceptedAt'] ??
          data['rejectedAt'] ??
          data['createdAt'],
    );

    final bool isCompleted = rawStatus == 'completed';

    final bool isActive =
        rawStatus == 'Active' ||
        rawStatus == 'active' ||
        rawStatus == 'Accepted' ||
        rawStatus == 'accepted';

    final bool isRejected = rawStatus == 'rejected' || rawStatus == 'Rejected';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==================================================
            // TOP ROW
            // ==================================================

            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? Colors.green.withValues(alpha: 0.10)
                        : isActive
                        ? Colors.orange.withValues(alpha: 0.10)
                        : Colors.red.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    isCompleted
                        ? Icons.check_circle_rounded
                        : isActive
                        ? Icons.pending_actions_rounded
                        : Icons.cancel_rounded,
                    color: isCompleted
                        ? Colors.green
                        : isActive
                        ? Colors.orange
                        : Colors.red,
                    size: 27,
                  ),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Emergency Request',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateTime,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                _statusBadge(status),
              ],
            ),

            const SizedBox(height: 18),

            const Divider(),

            const SizedBox(height: 15),

            // ==================================================
            // PATIENT
            // ==================================================
            _infoRow(Icons.person_rounded, 'Patient', patientName),

            const SizedBox(height: 12),

            // ==================================================
            // EMERGENCY TYPE
            // ==================================================
            _infoRow(
              Icons.medical_services_rounded,
              'Emergency Type',
              emergencyType,
            ),

            const SizedBox(height: 12),

            // ==================================================
            // LOCATION
            // ==================================================
            _infoRow(Icons.location_on_rounded, 'Location', location),

            // ==================================================
            // DISTANCE
            // ==================================================
            if (isCompleted) ...[
              const SizedBox(height: 12),
              _infoRow(
                Icons.route_rounded,
                'Distance Covered',
                '${(totalDistance / 1000).toStringAsFixed(2)} km',
              ),
            ],

            const SizedBox(height: 15),

            // ==================================================
            // EMERGENCY ID
            // ==================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.tag_rounded, size: 17, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Emergency ID: $emergencyId',
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // ==================================================
            // RESUME ACTIVE
            // ==================================================
            if (isActive) ...[
              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ActiveEmergencyScreen(
                          emergencyId: emergencyId,
                          patientName: patientName,
                          location: location,
                          emergencyType: emergencyType,
                          patientLatitude: patientLatitude,
                          patientLongitude: patientLongitude,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text(
                    'Resume Emergency',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],

            // ==================================================
            // COMPLETED
            // ==================================================
            if (isCompleted) ...[
              const SizedBox(height: 15),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Emergency completed successfully.',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ==================================================
            // REJECTED
            // ==================================================
            if (isRejected) ...[
              const SizedBox(height: 15),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.cancel, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Emergency request was rejected.',
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DISPLAY STATUS
  // ============================================================

  String _displayStatus(String status) {
    switch (status) {
      case 'Active':
      case 'active':
      case 'Accepted':
      case 'accepted':
        return 'Active';

      case 'completed':
      case 'Completed':
        return 'Completed';

      case 'rejected':
      case 'Rejected':
        return 'Rejected';

      case 'pending':
        return 'Pending';

      default:
        return status;
    }
  }

  // ============================================================
  // STATUS BADGE
  // ============================================================

  Widget _statusBadge(String status) {
    final bool completed = status == 'Completed';

    final bool active = status == 'Active';

    final Color backgroundColor;
    final Color textColor;

    if (completed) {
      backgroundColor = Colors.green.shade100;
      textColor = Colors.green.shade700;
    } else if (active) {
      backgroundColor = Colors.orange.shade100;
      textColor = Colors.orange.shade700;
    } else {
      backgroundColor = Colors.red.shade100;
      textColor = Colors.red.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  // ============================================================
  // INFO ROW
  // ============================================================

  Widget _infoRow(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.red),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // EMPTY VIEW
  // ============================================================

  Widget _emptyView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.history_rounded,
                size: 50,
                color: Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No Emergency History',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Active, completed or rejected emergency requests will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ERROR VIEW
  // ============================================================

  Widget _errorView(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.red,
              size: 60,
            ),
            const SizedBox(height: 15),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DOUBLE CONVERTER
  // ============================================================

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '0') ?? 0;
  }

  // ============================================================
  // DATE FORMAT
  // ============================================================

  String _formatDateTime(dynamic value) {
    if (value is Timestamp) {
      final DateTime date = value.toDate();

      final String day = date.day.toString().padLeft(2, '0');

      final String month = date.month.toString().padLeft(2, '0');

      final String year = date.year.toString();

      int hour = date.hour;

      final String minute = date.minute.toString().padLeft(2, '0');

      final String period = hour >= 12 ? 'PM' : 'AM';

      hour = hour % 12;

      if (hour == 0) {
        hour = 12;
      }

      return '$day/$month/$year  '
          '$hour:$minute $period';
    }

    return 'Date unavailable';
  }
}
