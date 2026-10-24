import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../driver/screens/login_screen.dart';
import '../../driver/utils/app_colors.dart';
import '../widgets/patient_sos_button.dart';
import 'patient_chat_screen.dart';
import 'patient_navigation_screen.dart';
import 'profile_screen.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _emergencySubscription;

  Timer? _completedTimer;

  String? _emergencyId;

  String _emergencyStatus = 'No active emergency';

  String? _driverId;

  bool _isLoggingOut = false;

  static const List<String> _activeStatuses = [
    'pending',
    'Pending',
    'accepted',
    'Accepted',
    'active',
    'Active',
    'in progress',
    'In Progress',
  ];

  @override
  void initState() {
    super.initState();

    _listenToEmergency();
  }

  // ============================================================
  // LISTEN TO PATIENT EMERGENCY
  // ============================================================

  void _listenToEmergency() {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    _emergencySubscription?.cancel();

    _emergencySubscription = FirebaseFirestore.instance
        .collection('emergencies')
        .where('patientId', isEqualTo: user.uid)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted || _isLoggingOut) {
              return;
            }

            // ========================================================
            // FIRST FIND ACTIVE EMERGENCY
            // ========================================================

            QueryDocumentSnapshot<Map<String, dynamic>>? activeEmergency;

            for (final doc in snapshot.docs) {
              final Map<String, dynamic> data = doc.data();

              final String status = data['status']?.toString().trim() ?? '';

              if (_activeStatuses.contains(status)) {
                activeEmergency = doc;
                break;
              }
            }

            // ========================================================
            // ACTIVE EMERGENCY FOUND
            // ========================================================

            if (activeEmergency != null) {
              _completedTimer?.cancel();

              final Map<String, dynamic> data = activeEmergency.data();

              if (!mounted) return;

              setState(() {
                _emergencyId = activeEmergency!.id;

                _emergencyStatus = data['status']?.toString() ?? 'pending';

                _driverId = data['driverId']?.toString();
              });

              return;
            }

            // ========================================================
            // NO ACTIVE EMERGENCY
            // FIND COMPLETED EMERGENCY
            // ========================================================

            QueryDocumentSnapshot<Map<String, dynamic>>? completedEmergency;

            Timestamp? latestCompletedTime;

            for (final doc in snapshot.docs) {
              final Map<String, dynamic> data = doc.data();

              final String status =
                  data['status']?.toString().trim().toLowerCase() ?? '';

              if (status != 'completed') {
                continue;
              }

              final dynamic completedAt = data['completedAt'];

              Timestamp? completedTime;

              if (completedAt is Timestamp) {
                completedTime = completedAt;
              }

              if (completedEmergency == null) {
                completedEmergency = doc;
                latestCompletedTime = completedTime;
              } else if (completedTime != null &&
                  latestCompletedTime != null &&
                  completedTime.compareTo(latestCompletedTime) > 0) {
                completedEmergency = doc;
                latestCompletedTime = completedTime;
              } else if (completedTime != null && latestCompletedTime == null) {
                completedEmergency = doc;
                latestCompletedTime = completedTime;
              }
            }

            // ========================================================
            // SHOW COMPLETED FOR 2 SECONDS
            // ========================================================

            if (completedEmergency != null) {
              _completedTimer?.cancel();

              final Map<String, dynamic> data = completedEmergency.data();

              setState(() {
                _emergencyId = completedEmergency!.id;

                _emergencyStatus = 'completed';

                _driverId = data['driverId']?.toString();
              });

              _completedTimer = Timer(const Duration(seconds: 2), () {
                if (!mounted) return;

                setState(() {
                  _emergencyId = null;
                  _driverId = null;
                  _emergencyStatus = 'No active emergency';
                });
              });

              return;
            }

            // ========================================================
            // NOTHING
            // SHOW NORMAL SOS
            // ========================================================

            setState(() {
              _emergencyId = null;
              _driverId = null;
              _emergencyStatus = 'No active emergency';
            });
          },
          onError: (error) {
            if (!mounted || _isLoggingOut) {
              return;
            }

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Emergency update error: $error'),
                backgroundColor: Colors.red,
              ),
            );
          },
        );
  }

  @override
  void dispose() {
    _emergencySubscription?.cancel();
    _completedTimer?.cancel();

    super.dispose();
  }

  // ============================================================
  // SHOW MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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
      await _emergencySubscription?.cancel();

      _emergencySubscription = null;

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
  // OPEN PROFILE
  // ============================================================

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  // ============================================================
  // OPEN NAVIGATION
  // ============================================================

  void _openNavigation() {
    final bool hasEmergency = _emergencyId != null;

    final String status = _emergencyStatus.toLowerCase();

    final bool driverAccepted =
        (status == 'accepted' ||
            status == 'active' ||
            status == 'in progress') &&
        _driverId != null &&
        _driverId!.isNotEmpty;

    if (!hasEmergency) {
      _showMessage('Please create an emergency first.');

      return;
    }

    if (!driverAccepted) {
      _showMessage('Please wait for a driver to accept.');

      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            PatientNavigationScreen(emergencyId: _emergencyId!),
      ),
    );
  }

  // ============================================================
  // OPEN DRIVER CHAT
  // ============================================================

  void _openDriverChat(bool driverAccepted) {
    if (!driverAccepted) {
      _showMessage('Chat will be available after driver acceptance.');

      return;
    }

    if (_emergencyId == null) {
      _showMessage('No active emergency found.');

      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PatientChatScreen(
          emergencyId: _emergencyId!,
          otherUserName: 'Ambulance Driver',
          currentRole: 'patient',
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final String status = _emergencyStatus.toLowerCase();

    final bool driverAccepted =
        (status == 'accepted' ||
            status == 'active' ||
            status == 'in progress') &&
        _driverId != null &&
        _driverId!.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),

      // ========================================================
      // APP BAR
      // ========================================================
      appBar: AppBar(
        title: const Text(
          'Patient Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // ====================================================
          // PROFILE BUTTON
          // ====================================================

          IconButton(
            tooltip: 'Profile',
            onPressed: _openProfile,
            icon: const Icon(Icons.person_outline),
          ),

          // ====================================================
          // LOGOUT BUTTON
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

      // ========================================================
      // BODY
      // ========================================================
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 15, 20, 25),
          child: Column(
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Emergency Assistance',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),

              const SizedBox(height: 6),

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Get emergency help quickly when you need it.',
                  style: TextStyle(color: AppColors.grey, fontSize: 14),
                ),
              ),

              const SizedBox(height: 25),

              // ==================================================
              // SOS / PENDING / ACCEPTED / COMPLETED
              // ==================================================
              const Text(
                'Emergency SOS',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              PatientSOSButton(status: _emergencyStatus),

              const SizedBox(height: 30),

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Quick Actions',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),

              const SizedBox(height: 12),

              // ==================================================
              // NAVIGATION + CHAT
              // ==================================================
              Row(
                children: [
                  Expanded(
                    child: _actionCard(
                      icon: Icons.navigation_rounded,
                      title: 'Navigation',
                      onTap: _openNavigation,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: _actionCard(
                      icon: Icons.chat_rounded,
                      title: 'Chat Driver',
                      onTap: () {
                        _openDriverChat(driverAccepted);
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ACTION CARD
  // ============================================================

  Widget _actionCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        height: 125,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 27, color: AppColors.primary),
            ),

            const SizedBox(height: 10),

            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
