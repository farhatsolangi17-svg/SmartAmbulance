import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _nameController = TextEditingController();

  final TextEditingController _phoneController = TextEditingController();

  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // Driver specific
  final TextEditingController _drivingLicenseController =
      TextEditingController();

  bool _isLoading = false;

  // Default role
  String _selectedRole = 'Driver';

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _drivingLicenseController.dispose();

    super.dispose();
  }

  // ============================================================
  // NAME VALIDATION
  // ============================================================

  bool _isValidName(String name) {
    final RegExp nameRegex = RegExp(r"^[A-Za-z]+(?:[ '-][A-Za-z]+)*$");

    return nameRegex.hasMatch(name);
  }

  // ============================================================
  // PHONE VALIDATION
  // ============================================================

  bool _isValidPhone(String phone) {
    // Accept:
    // 03XXXXXXXXX
    // +923XXXXXXXXX

    final RegExp phoneRegex = RegExp(r'^(03\d{9}|\+923\d{9})$');

    return phoneRegex.hasMatch(phone);
  }

  // ============================================================
  // EMAIL VALIDATION
  // ============================================================

  bool _isValidEmail(String email) {
    final String value = email.trim().toLowerCase();

    // Basic email structure
    final RegExp emailRegex = RegExp(
      r'^[a-zA-Z0-9.!#$%&*+/=?^_`{|}~-]+@'
      r'[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$',
    );

    if (!emailRegex.hasMatch(value)) {
      return false;
    }

    // Prevent spaces
    if (value.contains(' ')) {
      return false;
    }

    // Prevent consecutive dots
    if (value.contains('..')) {
      return false;
    }

    // Prevent dot immediately before @
    if (value.contains('.@')) {
      return false;
    }

    // Common email domains
    final List<String> allowedDomains = [
      'gmail.com',
      'yahoo.com',
      'outlook.com',
      'hotmail.com',
      'icloud.com',
      'live.com',
      'proton.me',
      'protonmail.com',
    ];

    final String domain = value.split('@').last;

    return allowedDomains.contains(domain);
  }

  // ============================================================
  // PASSWORD VALIDATION
  // ============================================================

  bool _isValidPassword(String password) {
    // At least:
    // 8 characters
    // 1 uppercase
    // 1 lowercase
    // 1 number

    final RegExp passwordRegex = RegExp(
      r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d).{8,}$',
    );

    return passwordRegex.hasMatch(password);
  }

  // ============================================================
  // DRIVING LICENCE VALIDATION
  // ============================================================

  bool _isValidDrivingLicense(String license) {
    // Allows letters, numbers, spaces and hyphen.
    final RegExp licenseRegex = RegExp(r'^[A-Za-z0-9]+(?:[ -][A-Za-z0-9]+)*$');

    return licenseRegex.hasMatch(license);
  }

  // ============================================================
  // REGISTER
  // ============================================================

  Future<void> _register() async {
    if (_isLoading) return;

    final String name = _nameController.text.trim();
    final String phone = _phoneController.text.trim();
    final String email = _emailController.text.trim();
    final String password = _passwordController.text;
    final String confirmPassword = _confirmPasswordController.text;

    final String drivingLicense = _drivingLicenseController.text.trim();

    // ============================================================
    // REQUIRED FIELDS
    // ============================================================

    if (name.isEmpty) {
      _showMessage('Please enter your full name.');
      return;
    }

    if (phone.isEmpty) {
      _showMessage('Please enter your phone number.');
      return;
    }

    if (email.isEmpty) {
      _showMessage('Please enter your email address.');
      return;
    }

    if (password.isEmpty) {
      _showMessage('Please enter a password.');
      return;
    }

    if (confirmPassword.isEmpty) {
      _showMessage('Please confirm your password.');
      return;
    }

    // ============================================================
    // NAME VALIDATION
    // ============================================================

    if (name.length < 2) {
      _showMessage('Name must contain at least 2 characters.');
      return;
    }

    if (name.length > 60) {
      _showMessage('Name is too long.');
      return;
    }

    if (!_isValidName(name)) {
      _showMessage(
        'Name can contain only letters, spaces, apostrophe or hyphen.',
      );
      return;
    }

    // ============================================================
    // PHONE VALIDATION
    // ============================================================

    if (!_isValidPhone(phone)) {
      _showMessage(
        'Enter a valid Pakistani phone number.\n'
        'Example: 03001234567 or +923001234567',
      );
      return;
    }

    // ============================================================
    // EMAIL VALIDATION
    // ============================================================

    if (!_isValidEmail(email)) {
      _showMessage(
        'Please enter a valid email address.\n'
        'Example: example@gmail.com',
      );
      return;
    }

    // ============================================================
    // DRIVER LICENCE VALIDATION
    // ============================================================

    if (_selectedRole == 'Driver') {
      if (drivingLicense.isEmpty) {
        _showMessage('Please enter your driving licence number.');
        return;
      }

      if (drivingLicense.length < 4) {
        _showMessage('Driving licence number is too short.');
        return;
      }

      if (drivingLicense.length > 30) {
        _showMessage('Driving licence number is too long.');
        return;
      }

      if (!_isValidDrivingLicense(drivingLicense)) {
        _showMessage(
          'Driving licence can contain only letters, numbers, '
          'spaces and hyphens.',
        );
        return;
      }
    }

    // ============================================================
    // PASSWORD VALIDATION
    // ============================================================

    if (password.length < 8) {
      _showMessage('Password must be at least 8 characters.');
      return;
    }

    if (!_isValidPassword(password)) {
      _showMessage(
        'Password must contain at least one uppercase letter, '
        'one lowercase letter and one number.',
      );
      return;
    }

    // ============================================================
    // CONFIRM PASSWORD
    // ============================================================

    if (password != confirmPassword) {
      _showMessage('Passwords do not match.');
      return;
    }

    // ============================================================
    // START REGISTRATION
    // ============================================================

    setState(() {
      _isLoading = true;
    });

    try {
      // ==========================================================
      // CREATE FIREBASE AUTH ACCOUNT
      // ==========================================================

      final UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password)
          .timeout(const Duration(seconds: 15));

      final User? user = userCredential.user;

      if (user == null) {
        throw Exception('User registration failed.');
      }

      // ==========================================================
      // ROLE
      // ==========================================================

      final String role = _selectedRole.toLowerCase();

      // ==========================================================
      // USER DATA
      // ==========================================================

      final Map<String, dynamic> userData = {
        'uid': user.uid,
        'name': name,
        'phone': phone,
        'email': email,
        'role': role,

        // Driver specific field
        'isAvailable': role == 'driver',

        'createdAt': FieldValue.serverTimestamp(),
      };

      // ==========================================================
      // DRIVER LICENCE
      // ==========================================================

      if (role == 'driver') {
        userData['drivingLicense'] = drivingLicense;
      }

      // ==========================================================
      // SAVE TO FIRESTORE
      // ==========================================================

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(userData)
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      // ==========================================================
      // ROLE NAME
      // ==========================================================

      final String roleName;

      if (role == 'driver') {
        roleName = 'Driver';
      } else if (role == 'hospital') {
        roleName = 'Hospital';
      } else {
        roleName = 'Patient';
      }

      // ==========================================================
      // SUCCESS DIALOG
      // ==========================================================

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 30),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Registration Successful',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Text(
              'Your $roleName account has been created successfully.\n\n'
              'Please login with your email and password.',
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                child: const Text(
                  'OK',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      // ==========================================================
      // SIGN OUT AFTER REGISTRATION
      // ==========================================================

      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      // ==========================================================
      // GO TO LOGIN
      // ==========================================================

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Registration timed out. Please check your internet connection.',
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      String message = 'Registration failed.';

      switch (e.code) {
        case 'email-already-in-use':
          message = 'This email is already registered.';
          break;

        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;

        case 'weak-password':
          message = 'Password is too weak.';
          break;

        case 'operation-not-allowed':
          message = 'Email/password registration is not enabled in Firebase.';
          break;

        case 'network-request-failed':
          message = 'Network error. Please check your internet connection.';
          break;

        default:
          message = e.message ?? 'Registration failed.';
      }

      _showMessage(message);
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Database error: '
        '${e.message ?? 'Unable to save user information.'}',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Something went wrong. Please try again.');
    }
  }

  // ============================================================
  // SHOW MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // ==================================================
              // ICON
              // ==================================================
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.person_add_alt_1,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // ==================================================
              // TITLE
              // ==================================================
              const Center(
                child: Text(
                  'Create Account',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                ),
              ),

              const SizedBox(height: 8),

              const Center(
                child: Text(
                  'Register for the Smart Ambulance System',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.grey, fontSize: 14),
                ),
              ),

              const SizedBox(height: 35),

              // ==================================================
              // ROLE
              // ==================================================
              const Text(
                'Register As',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedRole,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(
                        value: 'Driver',
                        child: Row(
                          children: [
                            Icon(Icons.local_shipping_outlined),
                            SizedBox(width: 10),
                            Text('Driver'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'Patient',
                        child: Row(
                          children: [
                            Icon(Icons.person_outline),
                            SizedBox(width: 10),
                            Text('Patient'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'Hospital',
                        child: Row(
                          children: [
                            Icon(Icons.local_hospital_outlined),
                            SizedBox(width: 10),
                            Text('Hospital'),
                          ],
                        ),
                      ),
                    ],
                    onChanged: _isLoading
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() {
                                _selectedRole = value;
                              });
                            }
                          },
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // ==================================================
              // NAME
              // ==================================================
              const Text(
                'Full Name',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              CustomTextField(
                hintText: 'Enter your full name',
                prefixIcon: Icons.person_outline,
                controller: _nameController,
              ),

              const SizedBox(height: 18),

              // ==================================================
              // PHONE
              // ==================================================
              const Text(
                'Phone Number',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              CustomTextField(
                hintText: 'Enter your phone number',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                controller: _phoneController,
              ),

              const SizedBox(height: 18),

              // ==================================================
              // DRIVER LICENCE
              // ==================================================
              if (_selectedRole == 'Driver') ...[
                const Text(
                  'Driving Licence',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 8),

                CustomTextField(
                  hintText: 'Enter your driving licence number',
                  prefixIcon: Icons.badge_outlined,
                  controller: _drivingLicenseController,
                ),

                const SizedBox(height: 18),
              ],

              // ==================================================
              // EMAIL
              // ==================================================
              const Text(
                'Email',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              CustomTextField(
                hintText: 'Enter your email',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                controller: _emailController,
              ),

              const SizedBox(height: 18),

              // ==================================================
              // PASSWORD
              // ==================================================
              const Text(
                'Password',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              CustomTextField(
                hintText: 'Enter password',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                controller: _passwordController,
              ),

              const SizedBox(height: 18),

              // ==================================================
              // CONFIRM PASSWORD
              // ==================================================
              const Text(
                'Confirm Password',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              CustomTextField(
                hintText: 'Confirm your password',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                controller: _confirmPasswordController,
              ),

              const SizedBox(height: 30),

              // ==================================================
              // REGISTER BUTTON
              // ==================================================
              CustomButton(
                text: _isLoading ? 'REGISTERING...' : 'REGISTER',
                onPressed: () {
                  if (!_isLoading) {
                    _register();
                  }
                },
              ),

              const SizedBox(height: 22),

              // ==================================================
              // LOGIN
              // ==================================================
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Already have an account? ',
                      style: TextStyle(color: AppColors.grey),
                    ),
                    GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const LoginScreen(),
                                ),
                              );
                            },
                      child: const Text(
                        'Login',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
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
      ),
    );
  }
}
