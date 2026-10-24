import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../hospital/screens/hospital_dashboard_screen.dart';
import '../../notifications/services/notification_service.dart';
import '../../patient/screens/patient_home_screen.dart';
import '../utils/app_colors.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import 'driver_home_screen.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final NotificationService _notificationService = NotificationService();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // LOGIN
  // ============================================================

  Future<void> _login() async {
    if (_isLoading) return;

    final String email = _emailController.text.trim();
    final String password = _passwordController.text.trim();

    if (email.isEmpty) {
      _showMessage('Please enter email.');
      return;
    }

    if (password.isEmpty) {
      _showMessage('Please enter password.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // --------------------------------------------------------
      // FIREBASE LOGIN
      // --------------------------------------------------------

      final UserCredential result = await _auth
          .signInWithEmailAndPassword(email: email, password: password)
          .timeout(const Duration(seconds: 15));

      final User? user = result.user;

      if (!mounted) return;

      if (user == null) {
        _showMessage('Login failed.');
        return;
      }

      // --------------------------------------------------------
      // GET USER DOCUMENT
      // --------------------------------------------------------

      final DocumentSnapshot<Map<String, dynamic>> userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get()
              .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      // --------------------------------------------------------
      // USER DOCUMENT NOT FOUND
      // --------------------------------------------------------

      if (!userDoc.exists) {
        await _auth.signOut();

        if (!mounted) return;

        _showMessage('User profile not found. Please contact administrator.');

        return;
      }

      final Map<String, dynamic>? data = userDoc.data();

      if (data == null) {
        await _auth.signOut();

        if (!mounted) return;

        _showMessage('User profile data is missing.');

        return;
      }

      // --------------------------------------------------------
      // GET ROLE
      // --------------------------------------------------------

      final String role = (data['role'] ?? '').toString().trim().toLowerCase();

      // --------------------------------------------------------
      // NOTIFICATION TOKEN
      // --------------------------------------------------------

      try {
        await _notificationService.initialize();
      } catch (_) {
        // Notification failure should not stop login.
      }

      if (!mounted) return;

      // ========================================================
      // DRIVER
      // ========================================================

      if (role == 'driver') {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DriverHomeScreen()),
          (route) => false,
        );

        return;
      }

      // ========================================================
      // PATIENT
      // ========================================================

      if (role == 'patient') {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const PatientHomeScreen()),
          (route) => false,
        );

        return;
      }

      // ========================================================
      // HOSPITAL
      // ========================================================

      if (role == 'hospital') {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HospitalDashboardScreen()),
          (route) => false,
        );

        return;
      }

      // ========================================================
      // UNKNOWN ROLE
      // ========================================================

      await _auth.signOut();

      if (!mounted) return;

      _showMessage('Invalid account role. Please contact administrator.');
    }
    // ==========================================================
    // TIMEOUT
    // ==========================================================
    on TimeoutException {
      if (!mounted) return;

      _showMessage('Login timed out. Please check your internet connection.');
    }
    // ==========================================================
    // FIREBASE AUTH ERROR
    // ==========================================================
    on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message = 'Login failed.';

      switch (e.code) {
        case 'invalid-credential':
          message = 'Invalid email or password.';
          break;

        case 'user-not-found':
          message = 'No account found with this email.';
          break;

        case 'wrong-password':
          message = 'Incorrect password.';
          break;

        case 'invalid-email':
          message = 'Please enter a valid email.';
          break;

        case 'user-disabled':
          message = 'This account has been disabled.';
          break;

        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          break;

        case 'network-request-failed':
          message = 'Network error. Please check your internet connection.';
          break;

        default:
          message = e.message ?? 'Login failed.';
      }

      _showMessage(message);
    }
    // ==========================================================
    // FIREBASE ERROR
    // ==========================================================
    on FirebaseException catch (e) {
      if (!mounted) return;

      _showMessage(
        'Unable to load account information: '
        '${e.message ?? 'Please try again.'}',
      );
    }
    // ==========================================================
    // OTHER ERROR
    // ==========================================================
    catch (e) {
      if (!mounted) return;

      _showMessage('Something went wrong. Please try again.');
    }
    // ==========================================================
    // FINALLY
    // ==========================================================
    finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // SHOW MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
      );
  }

  // ============================================================
  // OPEN FORGOT PASSWORD
  // ============================================================

  void _openForgotPassword() {
    if (_isLoading) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),

      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // ==================================================
              // TOP HEADER
              // ==================================================

              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 35, 24, 38),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(35),
                    bottomRight: Radius.circular(35),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Icon(
                        Icons.local_shipping_rounded,
                        color: AppColors.primary,
                        size: 46,
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Smart Ambulance &',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3,
                      ),
                    ),

                    const SizedBox(height: 7),

                    const Text(
                      'Emergency Response System',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              // ==================================================
              // LOGIN CARD
              // ==================================================
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 25, 20, 20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(22, 25, 22, 25),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ------------------------------------------
                      // TITLE
                      // ------------------------------------------

                      const Center(
                        child: Text(
                          'Welcome',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF20242A),
                          ),
                        ),
                      ),

                      const SizedBox(height: 7),

                      const Center(
                        child: Text(
                          'Login to continue to your account',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.grey, fontSize: 14),
                        ),
                      ),

                      const SizedBox(height: 30),

                      // ------------------------------------------
                      // EMAIL
                      // ------------------------------------------
                      const Text(
                        'Email Address',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 8),

                      CustomTextField(
                        hintText: 'Enter your email',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        controller: _emailController,
                      ),

                      const SizedBox(height: 20),

                      // ------------------------------------------
                      // PASSWORD
                      // ------------------------------------------
                      const Text(
                        'Password',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 8),

                      CustomTextField(
                        hintText: 'Enter your password',
                        prefixIcon: Icons.lock_outline,
                        obscureText: _obscurePassword,
                        controller: _passwordController,
                      ),

                      const SizedBox(height: 5),

                      // ------------------------------------------
                      // FORGOT PASSWORD
                      // ------------------------------------------
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _isLoading ? null : _openForgotPassword,
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),

                      // ------------------------------------------
                      // SHOW / HIDE PASSWORD
                      // ------------------------------------------
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: _isLoading
                              ? null
                              : () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 18,
                          ),
                          label: Text(
                            _obscurePassword
                                ? 'Show Password'
                                : 'Hide Password',
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      // ------------------------------------------
                      // LOGIN BUTTON
                      // ------------------------------------------
                      SizedBox(
                        width: double.infinity,
                        child: CustomButton(
                          text: _isLoading ? 'LOGGING IN...' : 'LOGIN',
                          onPressed: _isLoading ? () {} : _login,
                        ),
                      ),

                      const SizedBox(height: 25),

                      // ------------------------------------------
                      // OR
                      // ------------------------------------------
                      Row(
                        children: [
                          Expanded(child: Divider(color: Colors.grey.shade300)),

                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'OR',
                              style: TextStyle(
                                color: AppColors.grey,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),

                          Expanded(child: Divider(color: Colors.grey.shade300)),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // ------------------------------------------
                      // REGISTER
                      // ------------------------------------------
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Don't have an account? ",
                              style: TextStyle(
                                color: AppColors.grey,
                                fontSize: 14,
                              ),
                            ),

                            GestureDetector(
                              onTap: _isLoading
                                  ? null
                                  : () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const RegisterScreen(),
                                        ),
                                      );
                                    },
                              child: Text(
                                'Register',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ==================================================
              // FOOTER
              // ==================================================
              const Padding(
                padding: EdgeInsets.only(left: 20, right: 20, bottom: 25),
                child: Text(
                  'Fast • Reliable • Emergency Response',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.grey, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
