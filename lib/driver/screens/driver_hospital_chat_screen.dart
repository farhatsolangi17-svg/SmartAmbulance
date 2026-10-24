import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../hospital/services/chat_service.dart';

class DriverHospitalChatScreen extends StatefulWidget {
  final String emergencyId;

  const DriverHospitalChatScreen({super.key, required this.emergencyId});

  @override
  State<DriverHospitalChatScreen> createState() =>
      _DriverHospitalChatScreenState();
}

class _DriverHospitalChatScreenState extends State<DriverHospitalChatScreen> {
  final ChatService _chatService = ChatService();

  final TextEditingController _messageController = TextEditingController();

  final ScrollController _scrollController = ScrollController();

  bool _sending = false;

  // ==========================================
  // GET DRIVER / EMERGENCY DETAILS
  // ==========================================

  Future<Map<String, String>> _getChatDetails(User user) async {
    String driverName = 'Driver';
    String patientName = 'Unknown Patient';
    String emergencyType = 'Emergency';

    try {
      // ------------------------------
      // GET DRIVER NAME
      // ------------------------------

      final DocumentSnapshot<Map<String, dynamic>> driverDocument =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

      if (driverDocument.exists) {
        final Map<String, dynamic> driverData = driverDocument.data() ?? {};

        final String name = driverData['name']?.toString().trim() ?? '';

        if (name.isNotEmpty) {
          driverName = name;
        }
      }

      // ------------------------------
      // GET EMERGENCY DETAILS
      // ------------------------------

      final DocumentSnapshot<Map<String, dynamic>> emergencyDocument =
          await FirebaseFirestore.instance
              .collection('emergencies')
              .doc(widget.emergencyId)
              .get();

      if (emergencyDocument.exists) {
        final Map<String, dynamic> emergencyData =
            emergencyDocument.data() ?? {};

        final String patient =
            emergencyData['patientName']?.toString().trim() ?? '';

        final String type =
            emergencyData['emergencyType']?.toString().trim() ?? '';

        if (patient.isNotEmpty) {
          patientName = patient;
        }

        if (type.isNotEmpty) {
          emergencyType = type;
        }
      }
    } catch (_) {
      // Keep default values if details cannot be loaded.
    }

    return {
      'driverName': driverName,
      'patientName': patientName,
      'emergencyType': emergencyType,
    };
  }

  // ==========================================
  // SEND MESSAGE TO HOSPITAL
  // ==========================================

  Future<void> _sendMessage() async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    final String message = _messageController.text.trim();

    if (message.isEmpty || _sending) {
      return;
    }

    setState(() {
      _sending = true;
    });

    try {
      final Map<String, String> chatDetails = await _getChatDetails(user);

      await _chatService.sendMessage(
        emergencyId: widget.emergencyId,
        senderId: user.uid,
        senderRole: 'driver',
        message: message,
        driverName: chatDetails['driverName'] ?? 'Driver',
        patientName: chatDetails['patientName'] ?? 'Unknown Patient',
        emergencyType: chatDetails['emergencyType'] ?? 'Emergency',
      );

      _messageController.clear();

      await Future.delayed(const Duration(milliseconds: 150));

      _scrollToBottom();
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Message failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  // ==========================================
  // SCROLL TO BOTTOM
  // ==========================================

  void _scrollToBottom() {
    if (!_scrollController.hasClients) {
      return;
    }

    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  // ==========================================
  // FORMAT TIME
  // ==========================================

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) {
      return 'Sending...';
    }

    if (timestamp is! Timestamp) {
      return '';
    }

    final DateTime time = timestamp.toDate();

    final int hour = time.hour;
    final int minute = time.minute;

    final String period = hour >= 12 ? 'PM' : 'AM';

    final int displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),

      // ========================================
      // APP BAR
      // ========================================
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hospital',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              'Hospital Chat',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),

      // ========================================
      // BODY
      // ========================================
      body: Column(
        children: [
          // ====================================
          // MESSAGES
          // ====================================

          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _chatService.getMessages(widget.emergencyId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.red),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Unable to load messages.\n'
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final messages = snapshot.data?.docs ?? [];

                if (messages.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 60,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No messages yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Start a conversation '
                          'with the hospital.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToBottom();
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data();

                    final String senderId = data['senderId']?.toString() ?? '';

                    final String message = data['message']?.toString() ?? '';

                    final String senderRole =
                        data['senderRole']?.toString() ?? '';

                    final bool isMine = senderId == currentUser?.uid;

                    final String time = _formatTime(data['createdAt']);

                    return Align(
                      alignment: isMine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 300),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isMine ? Colors.red : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isMine)
                              Text(
                                senderRole == 'hospital'
                                    ? 'Hospital'
                                    : senderRole,
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                            if (!isMine) const SizedBox(height: 3),

                            Text(
                              message,
                              style: TextStyle(
                                color: isMine ? Colors.white : Colors.black87,
                                fontSize: 15,
                              ),
                            ),

                            const SizedBox(height: 5),

                            Text(
                              time,
                              style: TextStyle(
                                color: isMine ? Colors.white70 : Colors.grey,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // ====================================
          // MESSAGE INPUT
          // ====================================
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 5,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) {
                        if (!_sending) {
                          _sendMessage();
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: const Color(0xFFF1F3F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.red,
                    child: IconButton(
                      onPressed: _sending ? null : _sendMessage,
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send,
                              color: Colors.white,
                              size: 20,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
