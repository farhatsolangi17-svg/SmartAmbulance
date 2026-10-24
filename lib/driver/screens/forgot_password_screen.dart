import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  // ============================================================
  // SEND PASSWORD RESET EMAIL
  // ============================================================

  Future<void> _sendResetEmail() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    final String email = _emailController.text.trim();

    try {
      debugPrint('======================================');
      debugPrint('RESET PASSWORD');
      debugPrint('EMAIL: $email');
      debugPrint('RESET EMAIL START');
      debugPrint('======================================');

      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      debugPrint('======================================');
      debugPrint('RESET EMAIL SUCCESS');
      debugPrint('EMAIL: $email');
      debugPrint('======================================');

      if (!mounted) return;

      // --------------------------------------------------------
      // SUCCESS MESSAGE
      // --------------------------------------------------------

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.mark_email_read_outlined, size: 28),
                SizedBox(width: 10),
                Text('Email Sent'),
              ],
            ),
            content: Text(
              'A password reset email has been sent to:\n\n'
              '$email\n\n'
              'Please check your Inbox and Spam/Junk folder. '
              'Open the email and click the reset link to create '
              'a new password.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
    }
    // ==========================================================
    // FIREBASE AUTH ERROR
    // ==========================================================
    on FirebaseAuthException catch (e) {
      debugPrint('======================================');
      debugPrint('RESET EMAIL ERROR');
      debugPrint('ERROR CODE: ${e.code}');
      debugPrint('ERROR MESSAGE: ${e.message}');
      debugPrint('======================================');

      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'invalid-email':
          message =
              'Invalid email address.\n\n'
              'Please enter a valid email.';
          break;

        case 'user-not-found':
          message = 'No Firebase account was found with this email address.';
          break;

        case 'too-many-requests':
          message =
              'Too many password reset requests.\n\n'
              'Please wait for some time and try again.';
          break;

        case 'operation-not-allowed':
          message =
              'Email/password authentication is not enabled '
              'in Firebase Authentication.';
          break;

        case 'network-request-failed':
          message =
              'Network error.\n\n'
              'Please check your internet connection and try again.';
          break;

        default:
          message =
              'Firebase Error: ${e.code}\n\n'
              '${e.message ?? 'Unable to send reset email.'}';
      }

      await showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Password Reset Error'),
            content: SingleChildScrollView(child: Text(message)),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
    }
    // ==========================================================
    // OTHER ERROR
    // ==========================================================
    catch (e) {
      debugPrint('======================================');
      debugPrint('UNKNOWN RESET EMAIL ERROR');
      debugPrint('$e');
      debugPrint('======================================');

      if (!mounted) return;

      await showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Something Went Wrong'),
            content: Text(
              'Unable to send password reset email.\n\n'
              'Error:\n$e',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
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
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot Password')),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 30),

                // ------------------------------------------------
                // ICON
                // ------------------------------------------------
                const Icon(Icons.lock_reset, size: 80),

                const SizedBox(height: 24),

                // ------------------------------------------------
                // TITLE
                // ------------------------------------------------
                const Text(
                  'Reset Your Password',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                // ------------------------------------------------
                // DESCRIPTION
                // ------------------------------------------------
                Text(
                  'Enter your registered email address. '
                  'We will send you a password reset link.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                ),

                const SizedBox(height: 32),

                // ------------------------------------------------
                // EMAIL FIELD
                // ------------------------------------------------
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,

                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    hintText: 'Enter your registered email',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your email.';
                    }

                    final String email = value.trim();

                    if (!email.contains('@') || !email.contains('.')) {
                      return 'Please enter a valid email.';
                    }

                    return null;
                  },

                  onFieldSubmitted: (_) {
                    if (!_isLoading) {
                      _sendResetEmail();
                    }
                  },
                ),

                const SizedBox(height: 24),

                // ------------------------------------------------
                // SEND BUTTON
                // ------------------------------------------------
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _sendResetEmail,

                    child: _isLoading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Send Reset Email',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 16),

                // ------------------------------------------------
                // BACK TO LOGIN
                // ------------------------------------------------
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () {
                          Navigator.pop(context);
                        },
                  child: const Text('Back to Login'),
                ),

                const SizedBox(height: 20),

                // ------------------------------------------------
                // INFO
                // ------------------------------------------------
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'After sending the request, '
                          'check your Inbox and Spam/Junk folder '
                          'for the password reset email.',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
