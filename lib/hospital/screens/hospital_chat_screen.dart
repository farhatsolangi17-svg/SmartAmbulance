import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/chat_service.dart';

class HospitalChatScreen extends StatefulWidget {
  final String emergencyId;
  final String driverId;
  final String driverName;

  const HospitalChatScreen({
    super.key,
    required this.emergencyId,
    required this.driverId,
    this.driverName = 'Driver',
  });

  @override
  State<HospitalChatScreen> createState() => _HospitalChatScreenState();
}

class _HospitalChatScreenState extends State<HospitalChatScreen> {
  final ChatService _chatService = ChatService();

  final TextEditingController _messageController = TextEditingController();

  final ScrollController _scrollController = ScrollController();

  bool _sending = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markAsRead();
    });
  }

  Future<void> _markAsRead() async {
    try {
      await _chatService.markChatAsRead(widget.emergencyId);
    } catch (_) {
      // Read status fail hone ki wajah se chat break nahi hogi.
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ============================================================
  // SEND MESSAGE
  // ============================================================

  Future<void> _sendMessage() async {
    final String message = _messageController.text.trim();

    if (message.isEmpty || _sending) {
      return;
    }

    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    setState(() {
      _sending = true;
    });

    try {
      await _chatService.sendMessage(
        emergencyId: widget.emergencyId,
        senderId: user.uid,
        senderRole: 'hospital',
        message: message,
        driverName: widget.driverName,
      );

      _messageController.clear();

      await Future.delayed(const Duration(milliseconds: 150));

      if (!mounted) {
        return;
      }

      _scrollToBottom();
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to send message: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  // ============================================================
  // SCROLL TO BOTTOM
  // ============================================================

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

  // ============================================================
  // FORMAT TIME
  // ============================================================

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) {
      return '';
    }

    if (timestamp is Timestamp) {
      final DateTime time = timestamp.toDate();

      final String hour = time.hour.toString().padLeft(2, '0');

      final String minute = time.minute.toString().padLeft(2, '0');

      return '$hour:$minute';
    }

    return '';
  }

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),

      // ========================================================
      // APP BAR
      // ========================================================
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hospital Chat',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            Text(
              widget.driverName,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),

        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),

      // ========================================================
      // BODY
      // ========================================================
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _chatService.getMessages(widget.emergencyId),

              builder: (context, snapshot) {
                // =================================================
                // LOADING
                // =================================================

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.red),
                  );
                }

                // =================================================
                // ERROR
                // =================================================

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load messages.',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  );
                }

                final List<QueryDocumentSnapshot<Map<String, dynamic>>>
                messages = snapshot.data?.docs ?? [];

                // =================================================
                // NO MESSAGES
                // =================================================

                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 55,
                          color: Colors.grey.shade400,
                        ),

                        const SizedBox(height: 12),

                        Text(
                          'No messages yet',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          'Start a conversation '
                          'with the driver.',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // =================================================
                // AUTO SCROLL
                // =================================================

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    _scrollToBottom();
                  }
                });

                // =================================================
                // MESSAGE LIST
                // =================================================

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,

                  itemBuilder: (context, index) {
                    final Map<String, dynamic> data = messages[index].data();

                    final String senderId = data['senderId']?.toString() ?? '';

                    final String message = data['message']?.toString() ?? '';

                    final String senderRole =
                        data['senderRole']?.toString() ?? '';

                    final String time = _formatTime(data['createdAt']);

                    final bool isMe = senderId == currentUser?.uid;

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,

                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),

                        margin: const EdgeInsets.only(bottom: 10),

                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),

                        decoration: BoxDecoration(
                          color: isMe ? Colors.red : Colors.white,

                          borderRadius: BorderRadius.circular(16),

                          border: isMe
                              ? null
                              : Border.all(color: Colors.grey.shade200),
                        ),

                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // =====================================
                            // SENDER ROLE
                            // =====================================

                            if (!isMe)
                              Text(
                                senderRole == 'driver' ? 'Driver' : 'Hospital',
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                            if (!isMe) const SizedBox(height: 3),

                            // =====================================
                            // MESSAGE
                            // =====================================
                            Text(
                              message,
                              style: TextStyle(
                                color: isMe ? Colors.white : Colors.black87,
                                fontSize: 14,
                              ),
                            ),

                            // =====================================
                            // TIME
                            // =====================================
                            if (time.isNotEmpty) ...[
                              const SizedBox(height: 4),

                              Text(
                                time,
                                style: TextStyle(
                                  color: isMe ? Colors.white70 : Colors.grey,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // ======================================================
          // MESSAGE INPUT
          // ======================================================
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),

            decoration: BoxDecoration(
              color: Colors.white,

              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),

            child: Row(
              children: [
                // ================================================
                // TEXT FIELD
                // ================================================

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

                      fillColor: Colors.grey.shade100,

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

                // ================================================
                // SEND BUTTON
                // ================================================
                CircleAvatar(
                  radius: 23,
                  backgroundColor: Colors.red,

                  child: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : IconButton(
                          icon: const Icon(
                            Icons.send,
                            color: Colors.white,
                            size: 20,
                          ),
                          onPressed: _sendMessage,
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
