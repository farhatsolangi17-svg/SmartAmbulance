import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'hospital_chat_screen.dart';

class HospitalChatListScreen extends StatelessWidget {
  const HospitalChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Hospital user is not logged in.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),

      appBar: AppBar(
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Chats',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('chats').snapshots(),

        builder: (context, snapshot) {
          // =========================================
          // LOADING
          // =========================================

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.red),
            );
          }

          // =========================================
          // ERROR
          // =========================================

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load chats.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final List<QueryDocumentSnapshot<Map<String, dynamic>>> chats =
              List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
                snapshot.data?.docs ?? [],
              );

          // =========================================
          // REMOVE INVALID CHATS
          // =========================================

          chats.removeWhere((doc) {
            final Map<String, dynamic> data = doc.data();

            final String driverId = data['driverId']?.toString().trim() ?? '';

            return driverId.isEmpty;
          });

          // =========================================
          // SORT BY LAST MESSAGE
          // =========================================

          chats.sort((a, b) {
            final dynamic aTime = a.data()['lastMessageTime'];
            final dynamic bTime = b.data()['lastMessageTime'];

            if (aTime is Timestamp && bTime is Timestamp) {
              return bTime.compareTo(aTime);
            }

            if (aTime is Timestamp) {
              return -1;
            }

            if (bTime is Timestamp) {
              return 1;
            }

            return 0;
          });

          // =========================================
          // NO CHATS
          // =========================================

          if (chats.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline, size: 65, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'No Chats',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Hospital-driver conversations '
                    'will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          // =========================================
          // CHAT LIST
          // =========================================

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: chats.length,

            itemBuilder: (context, index) {
              final QueryDocumentSnapshot<Map<String, dynamic>> document =
                  chats[index];

              final Map<String, dynamic> chat = document.data();

              final String emergencyId = document.id;

              return _ChatListItem(emergencyId: emergencyId, chatData: chat);
            },
          );
        },
      ),
    );
  }
}

// ============================================================
// CHAT LIST ITEM
// ============================================================

class _ChatListItem extends StatelessWidget {
  final String emergencyId;
  final Map<String, dynamic> chatData;

  const _ChatListItem({required this.emergencyId, required this.chatData});

  @override
  Widget build(BuildContext context) {
    // =========================================
    // DRIVER ID
    // =========================================

    final String driverId = chatData['driverId']?.toString() ?? '';

    // =========================================
    // DRIVER NAME
    // =========================================

    final String driverName =
        chatData['driverName']?.toString().trim().isNotEmpty == true
        ? chatData['driverName'].toString()
        : 'Driver';

    // =========================================
    // PATIENT NAME
    // =========================================

    final String patientName =
        chatData['patientName']?.toString().trim().isNotEmpty == true
        ? chatData['patientName'].toString()
        : 'Unknown Patient';

    // =========================================
    // EMERGENCY TYPE
    // =========================================

    final String emergencyType =
        chatData['emergencyType']?.toString().trim().isNotEmpty == true
        ? chatData['emergencyType'].toString()
        : 'Emergency';

    // =========================================
    // LAST MESSAGE
    // =========================================

    final String lastMessage =
        chatData['lastMessage']?.toString().trim().isNotEmpty == true
        ? chatData['lastMessage'].toString()
        : 'No messages yet';

    // =========================================
    // LAST MESSAGE TIME
    // =========================================

    final dynamic lastMessageTime = chatData['lastMessageTime'];

    final Timestamp? lastMessageTimestamp = lastMessageTime is Timestamp
        ? lastMessageTime
        : null;

    // =========================================
    // HOSPITAL LAST READ
    // =========================================

    final dynamic hospitalRead = chatData['hospitalLastReadAt'];

    final Timestamp? hospitalLastReadAt = hospitalRead is Timestamp
        ? hospitalRead
        : null;

    // =========================================
    // LAST MESSAGE SENDER
    // =========================================

    final String lastMessageSenderRole =
        chatData['lastMessageSenderRole']?.toString() ?? '';

    // =========================================
    // UNREAD COUNT
    // =========================================

    int unreadCount = 0;

    final dynamic storedUnread = chatData['unreadCount'];

    final int storedUnreadCount = storedUnread is int ? storedUnread : 0;

    // Driver ke messages hospital ke liye unread honge.
    if (lastMessageSenderRole == 'driver') {
      if (hospitalLastReadAt == null) {
        unreadCount = storedUnreadCount > 0 ? storedUnreadCount : 1;
      } else if (lastMessageTimestamp != null &&
          lastMessageTimestamp.toDate().isAfter(hospitalLastReadAt.toDate())) {
        unreadCount = storedUnreadCount > 0 ? storedUnreadCount : 1;
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

      child: InkWell(
        borderRadius: BorderRadius.circular(16),

        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HospitalChatScreen(
                emergencyId: emergencyId,
                driverId: driverId,
                driverName: driverName,
              ),
            ),
          );
        },

        child: Padding(
          padding: const EdgeInsets.all(14),

          child: Row(
            children: [
              // ====================================
              // DRIVER AVATAR
              // ====================================

              CircleAvatar(
                radius: 27,
                backgroundColor: Colors.red.shade50,
                child: Icon(Icons.person, color: Colors.red.shade700, size: 28),
              ),

              const SizedBox(width: 13),

              // ====================================
              // CHAT INFORMATION
              // ====================================
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    // ====================================
                    // DRIVER + TIME
                    // ====================================

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            driverName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        if (lastMessageTimestamp != null)
                          Text(
                            _formatTime(lastMessageTimestamp),
                            style: TextStyle(
                              color: unreadCount > 0 ? Colors.red : Colors.grey,
                              fontSize: 11,
                              fontWeight: unreadCount > 0
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 3),

                    // ====================================
                    // PATIENT + EMERGENCY
                    // ====================================
                    Text(
                      '$patientName • $emergencyType',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 5),

                    // ====================================
                    // LAST MESSAGE + UNREAD
                    // ====================================
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: unreadCount > 0
                                  ? Colors.black87
                                  : Colors.grey.shade600,
                              fontSize: 13,
                              fontWeight: unreadCount > 0
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),

                        // ====================================
                        // UNREAD BADGE
                        // ====================================
                        if (unreadCount > 0) ...[
                          const SizedBox(width: 8),

                          Container(
                            constraints: const BoxConstraints(
                              minWidth: 22,
                              minHeight: 22,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,

                            child: Text(
                              unreadCount > 99 ? '99+' : unreadCount.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // FORMAT TIME
  // ============================================================

  static String _formatTime(Timestamp timestamp) {
    final DateTime time = timestamp.toDate();

    final int hour = time.hour;
    final int minute = time.minute;

    final String period = hour >= 12 ? 'PM' : 'AM';

    final int displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }
}
