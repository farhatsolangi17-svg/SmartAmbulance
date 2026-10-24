import 'package:flutter/material.dart';

import '../services/patient_service.dart';

class PatientSOSButton extends StatefulWidget {
  final String status;

  const PatientSOSButton({super.key, required this.status});

  @override
  State<PatientSOSButton> createState() => _PatientSOSButtonState();
}

class _PatientSOSButtonState extends State<PatientSOSButton>
    with SingleTickerProviderStateMixin {
  bool _isLoading = false;

  late final AnimationController _animationController;
  late final Animation<double> _pulseAnimation;
  late final Animation<double> _glowAnimation;

  String get _status => widget.status.toLowerCase().trim();

  bool get _isPending => _status == 'pending';

  bool get _isAccepted =>
      _status == 'accepted' || _status == 'active' || _status == 'in progress';

  bool get _isCompleted => _status == 'completed';

  bool get _isDisabled =>
      _isLoading || _isPending || _isAccepted || _isCompleted;

  @override
  void initState() {
    super.initState();

    // ============================================================
    // SOS PULSE ANIMATION
    // ============================================================

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 0.12, end: 0.30).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();

    super.dispose();
  }

  // ============================================================
  // SEND SOS
  // ============================================================

  Future<void> _sendSOS() async {
    if (_isDisabled) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final PatientService service = PatientService();

      final String? result = await service.createEmergency();

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      // ==========================================================
      // SUCCESS
      // ==========================================================

      if (result != null && result.startsWith('SUCCESS:')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Emergency request sent successfully.'),
            backgroundColor: Colors.green,
          ),
        );

        return;
      }

      // ==========================================================
      // ERROR
      // ==========================================================

      String message = result ?? 'Something went wrong.';

      if (message.startsWith('ERROR:')) {
        message = message.substring(6);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Something went wrong: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    // ============================================================
    // PENDING
    // ============================================================

    if (_isPending) {
      return _statusButton(
        color: Colors.orange,
        icon: Icons.hourglass_top_rounded,
        title: 'PENDING',
        subtitle: 'Waiting for driver',
      );
    }

    // ============================================================
    // ACCEPTED / ACTIVE
    // ============================================================

    if (_isAccepted) {
      return _statusButton(
        color: Colors.green,
        icon: Icons.local_shipping_rounded,
        title: 'ACCEPTED',
        subtitle: 'Driver is on the way',
      );
    }

    // ============================================================
    // COMPLETED
    // ============================================================

    if (_isCompleted) {
      return _statusButton(
        color: Colors.blue,
        icon: Icons.check_circle_rounded,
        title: 'COMPLETED',
        subtitle: 'Emergency completed',
      );
    }

    // ============================================================
    // NORMAL SOS
    // ============================================================

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        final double pulseScale = _pulseAnimation.value;

        final double outerScale = 1.0 + ((_animationController.value * 0.08));

        return SizedBox(
          width: 210,
          height: 210,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // ==================================================
              // OUTER PULSE RING
              // ==================================================

              Transform.scale(
                scale: outerScale,
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.red.withValues(alpha: _glowAnimation.value),
                  ),
                ),
              ),

              // ==================================================
              // SECOND SOFT RING
              // ==================================================
              Transform.scale(
                scale: 1.0 + ((_animationController.value * 0.05)),
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.18),
                      width: 3,
                    ),
                  ),
                ),
              ),

              // ==================================================
              // MAIN SOS BUTTON
              // ==================================================
              Transform.scale(
                scale: pulseScale,
                child: Container(
                  width: 155,
                  height: 155,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.red,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withValues(
                          alpha: _glowAnimation.value,
                        ),
                        blurRadius: 22,
                        spreadRadius: 6,
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: _isLoading ? null : _sendSOS,
                      customBorder: const CircleBorder(),
                      child: Center(
                        child: _isLoading
                            ? const SizedBox(
                                width: 38,
                                height: 38,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 4,
                                ),
                              )
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.emergency_rounded,
                                    size: 52,
                                    color: Colors.white,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'SOS',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 25,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Emergency',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // STATUS BUTTON
  // ============================================================

  Widget _statusButton({
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return SizedBox(
      width: 190,
      height: 190,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.08),
        ),
        child: Center(
          child: Container(
            width: 155,
            height: 155,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.25),
                  blurRadius: 15,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 48, color: Colors.white),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
