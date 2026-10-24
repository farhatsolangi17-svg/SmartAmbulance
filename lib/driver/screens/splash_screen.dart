import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../hospital/screens/hospital_dashboard_screen.dart';
import '../../patient/screens/patient_home_screen.dart';
import '../utils/app_colors.dart';
import 'driver_home_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _timer = Timer(
      const Duration(seconds: 3),
      _checkLoginStatus,
    );
  }

  Future<void> _checkLoginStatus() async {
    if (!mounted) return;

    try {
      // =========================================================
      // CHECK FIREBASE LOGIN
      // =========================================================

      final User? user = FirebaseAuth.instance.currentUser;

      // ---------------------------------------------------------
      // USER NOT LOGGED IN
      // ---------------------------------------------------------

      if (user == null) {
        _openLogin();
        return;
      }

      // =========================================================
      // GET USER ROLE FROM FIRESTORE
      // =========================================================

      final DocumentSnapshot<Map<String, dynamic>> userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get()
              .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      // ---------------------------------------------------------
      // USER PROFILE NOT FOUND
      // ---------------------------------------------------------

      if (!userDoc.exists) {
        await FirebaseAuth.instance.signOut();

        if (!mounted) return;

        _openLogin();
        return;
      }

      final Map<String, dynamic>? data = userDoc.data();

      if (data == null) {
        await FirebaseAuth.instance.signOut();

        if (!mounted) return;

        _openLogin();
        return;
      }

      // =========================================================
      // GET ROLE
      // =========================================================

      final String role = (data['role'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      // =========================================================
      // DRIVER
      // =========================================================

      if (role == 'driver') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const DriverHomeScreen(),
          ),
        );

        return;
      }

      // =========================================================
      // PATIENT
      // =========================================================

      if (role == 'patient') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const PatientHomeScreen(),
          ),
        );

        return;
      }

      // =========================================================
      // HOSPITAL
      // =========================================================

      if (role == 'hospital') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const HospitalDashboardScreen(),
          ),
        );

        return;
      }

      // =========================================================
      // UNKNOWN ROLE
      // =========================================================

      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      _openLogin();
    } catch (e) {
      // Agar Firebase/Internet ka temporary issue ho
      // to user ko login screen par bhej dein.
      if (!mounted) return;

      _openLogin();
    }
  }

  // =============================================================
  // OPEN LOGIN
  // =============================================================

  void _openLogin() {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // =============================================================
  // UI
  // =============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(
                Icons.local_shipping_rounded,
                size: 65,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(height: 25),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'SMART AMBULANCE & EMERGENCY RESPONSE SYSTEM',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),

            const SizedBox(height: 40),

            const SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}