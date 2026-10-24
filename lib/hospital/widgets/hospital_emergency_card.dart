import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../screens/hospital_chat_screen.dart';

class HospitalEmergencyCard extends StatelessWidget {
  final String emergencyId;
  final String patientName;
  final String emergencyType;
  final String status;
  final String driverId;
  final String location;
  final String time;

  const HospitalEmergencyCard({
    super.key,
    required this.emergencyId,
    required this.patientName,
    required this.emergencyType,
    required this.status,
    required this.driverId,
    required this.location,
    required this.time,
  });

  Color _getStatusColor() {
    if (status.toLowerCase() == 'accepted') {
      return Colors.green;
    }

    if (status.toLowerCase() == 'pending') {
      return Colors.orange;
    }

    return Colors.grey;
  }

  Future<String> _getDriverName() async {
    if (driverId.trim().isEmpty) {
      return 'Not assigned';
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>> document =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(driverId)
              .get();

      if (document.exists) {
        final Map<String, dynamic> data = document.data() ?? {};

        final String name = data['name']?.toString().trim() ?? '';

        if (name.isNotEmpty) {
          return name;
        }
      }

      return driverId;
    } catch (e) {
      return driverId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color statusColor = _getStatusColor();

    final bool driverAssigned = driverId.trim().isNotEmpty;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==========================================================
            // HEADER
            // ==========================================================

            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.emergency,
                    color: Colors.red,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Emergency',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        emergencyType,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            const Divider(),

            const SizedBox(height: 12),

            // ==========================================================
            // PATIENT
            // ==========================================================
            _InfoRow(
              icon: Icons.person_outline,
              title: 'Patient',
              value: patientName,
            ),

            const SizedBox(height: 12),

            // ==========================================================
            // DRIVER
            // ==========================================================
            FutureBuilder<String>(
              future: _getDriverName(),
              builder: (context, snapshot) {
                String driverName = 'Loading...';

                if (snapshot.connectionState == ConnectionState.done) {
                  driverName = snapshot.data ?? driverId;
                }

                if (!driverAssigned) {
                  driverName = 'Not assigned';
                }

                return _InfoRow(
                  icon: Icons.local_shipping_outlined,
                  title: 'Driver',
                  value: driverName,
                );
              },
            ),

            const SizedBox(height: 12),

            // ==========================================================
            // LOCATION
            // ==========================================================
            _InfoRow(
              icon: Icons.location_on_outlined,
              title: 'Location',
              value: location,
            ),

            const SizedBox(height: 12),

            // ==========================================================
            // TIME
            // ==========================================================
            _InfoRow(icon: Icons.access_time, title: 'Time', value: time),

            const SizedBox(height: 18),

            // ==========================================================
            // HOSPITAL CHAT BUTTON
            // ==========================================================
            FutureBuilder<String>(
              future: _getDriverName(),
              builder: (context, snapshot) {
                final String driverName = snapshot.data ?? driverId;

                return SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: driverAssigned
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => HospitalChatScreen(
                                  emergencyId: emergencyId,
                                  driverId: driverId,
                                  driverName: driverName,
                                ),
                              ),
                            );
                          }
                        : null,
                    icon: const Icon(Icons.chat_outlined, size: 20),
                    label: Text(
                      driverAssigned ? 'Hospital Chat' : 'Driver Not Assigned',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade200,
                      disabledForegroundColor: Colors.grey.shade500,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ====================================================================
// INFO ROW
// ====================================================================

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade700),
        const SizedBox(width: 10),
        SizedBox(
          width: 75,
          child: Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
