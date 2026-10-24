import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../driver/utils/app_colors.dart';

class PatientTrackingScreen extends StatefulWidget {
  final String emergencyId;

  const PatientTrackingScreen({super.key, required this.emergencyId});

  @override
  State<PatientTrackingScreen> createState() => _PatientTrackingScreenState();
}

class _PatientTrackingScreenState extends State<PatientTrackingScreen> {
  StreamSubscription<DocumentSnapshot>? emergencySubscription;

  String status = 'Pending';
  String? driverId;

  @override
  void initState() {
    super.initState();
    listenToEmergency();
  }

  void listenToEmergency() {
    emergencySubscription = FirebaseFirestore.instance
        .collection('emergencies')
        .doc(widget.emergencyId)
        .snapshots()
        .listen((snapshot) {
          if (!snapshot.exists || !mounted) return;

          final data = snapshot.data() as Map<String, dynamic>;

          setState(() {
            status = (data['status'] ?? 'Pending').toString();
            driverId = data['driverId']?.toString();
          });
        });
  }

  @override
  void dispose() {
    emergencySubscription?.cancel();
    super.dispose();
  }

  Color getStatusColor() {
    if (status.toLowerCase() == 'accepted') {
      return Colors.green;
    }

    if (status.toLowerCase() == 'completed') {
      return Colors.blue;
    }

    return Colors.orange;
  }

  String getStatusText() {
    if (status.toLowerCase() == 'accepted') {
      return 'Driver Accepted';
    }

    if (status.toLowerCase() == 'completed') {
      return 'Emergency Completed';
    }

    return 'Finding Ambulance...';
  }

  @override
  Widget build(BuildContext context) {
    final bool driverAssigned = driverId != null && driverId!.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        title: const Text(
          'Emergency Tracking',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            children: [
              const SizedBox(height: 20),

              // Status Icon
              CircleAvatar(
                radius: 45,
                backgroundColor: getStatusColor().withValues(alpha: 0.12),
                child: Icon(
                  driverAssigned ? Icons.local_shipping : Icons.emergency,
                  size: 50,
                  color: getStatusColor(),
                ),
              ),

              const SizedBox(height: 20),

              // Status
              Text(
                getStatusText(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                driverAssigned
                    ? 'An ambulance driver has been assigned.'
                    : 'Please wait for a driver to accept your emergency.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: AppColors.grey),
              ),

              const SizedBox(height: 30),

              // Emergency Information
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),

                child: Padding(
                  padding: const EdgeInsets.all(20),

                  child: Column(
                    children: [
                      infoRow(Icons.emergency, 'Emergency Status', status),

                      const Divider(height: 30),

                      infoRow(
                        Icons.local_shipping,
                        'Driver',
                        driverAssigned ? 'Driver Assigned' : 'Searching...',
                      ),

                      const Divider(height: 30),

                      infoRow(
                        Icons.location_on,
                        'Ambulance Location',
                        driverAssigned
                            ? 'Waiting for live location...'
                            : 'Not available yet',
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Live Tracking
              if (driverAssigned)
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),

                  child: const Padding(
                    padding: EdgeInsets.all(20),

                    child: Column(
                      children: [
                        Icon(
                          Icons.my_location,
                          size: 45,
                          color: AppColors.primary,
                        ),

                        SizedBox(height: 12),

                        Text(
                          'Live Ambulance Tracking',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        SizedBox(height: 6),

                        Text(
                          'Open Navigation to see the ambulance on the map.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.grey),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // Emergency ID
              Text(
                'Emergency ID: ${widget.emergencyId}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget infoRow(IconData icon, String title, String value) {
    return Row(
      children: [
        CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.10),
          child: Icon(icon, color: AppColors.primary),
        ),

        const SizedBox(width: 15),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),

              const SizedBox(height: 3),

              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
