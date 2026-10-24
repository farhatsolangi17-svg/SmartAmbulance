import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/emergency_service.dart';
import '../utils/app_colors.dart';
import 'active_emergency_screen.dart';

class EmergencyDetailsScreen extends StatefulWidget {
  final String emergencyId;
  final String patientName;
  final String location;
  final String emergencyType;
  final String requestTime;
  final double patientLatitude;
  final double patientLongitude;

  const EmergencyDetailsScreen({
    super.key,
    required this.emergencyId,
    this.patientName = 'Emergency Patient',
    this.location = 'Patient Location',
    this.emergencyType = 'Medical Emergency',
    this.requestTime = 'Just now',
    this.patientLatitude = 34.1688,
    this.patientLongitude = 73.2215,
  });

  @override
  State<EmergencyDetailsScreen> createState() => _EmergencyDetailsScreenState();
}

class _EmergencyDetailsScreenState extends State<EmergencyDetailsScreen> {
  final EmergencyService _emergencyService = EmergencyService();

  bool _isProcessing = false;

  String? get driverId => FirebaseAuth.instance.currentUser?.uid;

  // ============================================================
  // ACCEPT EMERGENCY
  // ============================================================

  Future<void> _acceptEmergency() async {
    final currentDriverId = driverId;

    if (currentDriverId == null) {
      _showMessage('Driver is not logged in.', isError: true);
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      // This changes:
      // pending -> Active
      //
      // It DOES NOT complete the emergency.
      await _emergencyService.acceptEmergency(
        emergencyId: widget.emergencyId,
        driverId: currentDriverId,
      );

      if (!mounted) {
        return;
      }

      // Replace Emergency Details with Active Emergency.
      //
      // This is better than Navigator.push() followed by
      // Navigator.pop(), because it keeps the navigation stack clean.
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ActiveEmergencyScreen(
            emergencyId: widget.emergencyId,
            patientName: widget.patientName,
            location: widget.location,
            emergencyType: widget.emergencyType,
            patientLatitude: widget.patientLatitude,
            patientLongitude: widget.patientLongitude,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      _showMessage(e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // ============================================================
  // REJECT EMERGENCY
  // ============================================================

  Future<void> _rejectEmergency() async {
    final currentDriverId = driverId;

    if (currentDriverId == null) {
      _showMessage('Driver is not logged in.', isError: true);
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      await _emergencyService.rejectEmergency(
        emergencyId: widget.emergencyId,
        driverId: currentDriverId,
      );

      if (!mounted) {
        return;
      }

      // Return to Driver Dashboard.
      Navigator.pop(context, false);
    } catch (e) {
      if (!mounted) {
        return;
      }

      _showMessage(e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // ============================================================
  // SHOW MESSAGE
  // ============================================================

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,

      // ========================================================
      // APP BAR
      // ========================================================
      appBar: AppBar(
        title: const Text(
          'Emergency Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      // ========================================================
      // BODY
      // ========================================================
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ==================================================
              // EMERGENCY HEADER
              // ==================================================

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.emergency,
                        color: Colors.red.shade700,
                        size: 30,
                      ),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.emergencyType,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade700,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            'Emergency request received',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ==================================================
              // PATIENT INFORMATION
              // ==================================================
              const Text(
                'Patient Information',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              _infoContainer(
                icon: Icons.person,
                title: 'Patient Name',
                value: widget.patientName,
              ),

              const SizedBox(height: 10),

              _infoContainer(
                icon: Icons.access_time,
                title: 'Request Time',
                value: widget.requestTime,
              ),

              const SizedBox(height: 20),

              // ==================================================
              // LOCATION DETAILS
              // ==================================================
              const Text(
                'Location Details',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              _locationCard(
                icon: Icons.location_on,
                title: 'Patient Location',
                value: widget.location,
              ),

              const SizedBox(height: 10),

              _locationCard(
                icon: Icons.local_hospital,
                title: 'Destination Hospital',
                value: 'Nearest available hospital',
              ),

              const SizedBox(height: 20),

              // ==================================================
              // GPS COORDINATES
              // ==================================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.gps_fixed, color: Colors.blue.shade700),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Patient GPS Coordinates',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),

                          const SizedBox(height: 5),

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
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // ==================================================
              // ACCEPT EMERGENCY
              // ==================================================
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _acceptEmergency,
                  icon: _isProcessing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle, color: Colors.white),
                  label: Text(
                    _isProcessing ? 'Processing...' : 'Accept Emergency',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    disabledBackgroundColor: Colors.green.shade300,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ==================================================
              // REJECT EMERGENCY
              // ==================================================
              SizedBox(
                width: double.infinity,
                height: 50,
                child: TextButton(
                  onPressed: _isProcessing ? null : _rejectEmergency,
                  child: const Text(
                    'Reject Emergency',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.red,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // INFO CONTAINER
  // ============================================================

  Widget _infoContainer({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 25),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LOCATION CARD
  // ============================================================

  Widget _locationCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 26),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),

                const SizedBox(height: 5),

                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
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
