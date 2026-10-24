import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DashboardOverviewCards extends StatelessWidget {
  const DashboardOverviewCards({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('drivers').snapshots(),
      builder: (context, driverSnapshot) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('emergencies')
              .snapshots(),
          builder: (context, emergencySnapshot) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('role', isEqualTo: 'patient')
                  .snapshots(),
              builder: (context, patientSnapshot) {
                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('role', isEqualTo: 'hospital')
                      .snapshots(),
                  builder: (context, hospitalSnapshot) {
                    final drivers = driverSnapshot.data?.docs ?? [];

                    final emergencies = emergencySnapshot.data?.docs ?? [];

                    final patients = patientSnapshot.data?.docs ?? [];

                    final hospitals = hospitalSnapshot.data?.docs ?? [];

                    final totalAmbulances = drivers.length;

                    final onlineDrivers = drivers.where((driver) {
                      return driver.data()['isOnline'] == true;
                    }).length;

                    final activeRequests = emergencies.where((emergency) {
                      final status = emergency
                          .data()['status']
                          ?.toString()
                          .toLowerCase();

                      return status == 'pending' || status == 'accepted';
                    }).length;

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final double availableWidth = constraints.maxWidth;

                        // On very narrow phones, use one card per row.
                        // On normal/wider screens, use two cards per row.
                        final bool isVeryNarrow = availableWidth < 360;

                        final double spacing = 12;

                        final double cardWidth = isVeryNarrow
                            ? availableWidth
                            : (availableWidth - spacing) / 2;

                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            _OverviewCard(
                              width: cardWidth,
                              title: 'Total Ambulances',
                              value: totalAmbulances.toString(),
                              icon: Icons.local_shipping,
                              iconColor: Colors.blue,
                            ),
                            _OverviewCard(
                              width: cardWidth,
                              title: 'Active Requests',
                              value: activeRequests.toString(),
                              icon: Icons.emergency,
                              iconColor: Colors.red,
                            ),
                            _OverviewCard(
                              width: cardWidth,
                              title: 'Patients',
                              value: patients.length.toString(),
                              icon: Icons.people,
                              iconColor: Colors.purple,
                            ),
                            _OverviewCard(
                              width: cardWidth,
                              title: 'Connected Hospitals',
                              value: hospitals.length.toString(),
                              icon: Icons.local_hospital,
                              iconColor: Colors.green,
                            ),
                            _OverviewCard(
                              width: cardWidth,
                              title: 'Online Drivers',
                              value: onlineDrivers.toString(),
                              icon: Icons.person_pin_circle,
                              iconColor: Colors.orange,
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final double width;
  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;

  const _OverviewCard({
    required this.width,
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        constraints: const BoxConstraints(minHeight: 92),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 25),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                      height: 1.2,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 23,
                      height: 1.1,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
