import 'package:cloud_firestore/cloud_firestore.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==========================================================
  // SEND MESSAGE
  // ==========================================================

  Future<void> sendMessage({
    required String emergencyId,
    required String senderId,
    required String senderRole,
    required String message,

    // Chat list information
    String driverName = 'Driver',
    String patientName = 'Unknown Patient',
    String emergencyType = 'Emergency',
  }) async {
    final String text = message.trim();

    if (text.isEmpty) {
      return;
    }

    final DocumentReference<Map<String, dynamic>> chatRef = _firestore
        .collection('chats')
        .doc(emergencyId);

    final CollectionReference<Map<String, dynamic>> messagesRef = chatRef
        .collection('messages');

    final DocumentSnapshot<Map<String, dynamic>> chatSnapshot = await chatRef
        .get();

    final Map<String, dynamic> chatData = chatSnapshot.data() ?? {};

    // ========================================================
    // CREATE MESSAGE
    // ========================================================

    final DocumentReference<Map<String, dynamic>> messageRef = messagesRef
        .doc();

    final DocumentSnapshot<Map<String, dynamic>> existingMessage =
        await messageRef.get();

    if (existingMessage.exists) {
      return;
    }

    await messageRef.set({
      'senderId': senderId,
      'senderRole': senderRole,
      'message': text,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // ========================================================
    // UNREAD COUNT
    // ========================================================

    int unreadCount = 0;

    if (senderRole == 'driver') {
      final dynamic existingUnread = chatData['unreadCount'];

      if (existingUnread is int) {
        unreadCount = existingUnread;
      }

      unreadCount++;
    }

    // ========================================================
    // CHAT DOCUMENT
    // ========================================================

    await chatRef.set({
      'driverId':
          chatData['driverId'] ?? (senderRole == 'driver' ? senderId : ''),

      'driverName': chatData['driverName'] ?? driverName,

      'patientName': chatData['patientName'] ?? patientName,

      'emergencyType': chatData['emergencyType'] ?? emergencyType,

      'lastMessage': text,

      'lastMessageTime': FieldValue.serverTimestamp(),

      'lastMessageSenderRole': senderRole,

      if (senderRole == 'driver') 'unreadCount': unreadCount,
    }, SetOptions(merge: true));
  }

  // ==========================================================
  // GET MESSAGES
  // ==========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessages(String emergencyId) {
    return _firestore
        .collection('chats')
        .doc(emergencyId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  // ==========================================================
  // MARK CHAT AS READ
  // ==========================================================

  Future<void> markChatAsRead(String emergencyId) async {
    await _firestore.collection('chats').doc(emergencyId).set({
      'unreadCount': 0,
      'hospitalLastReadAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ==========================================================
  // DELETE MESSAGE
  // ==========================================================

  Future<void> deleteMessage({
    required String emergencyId,
    required String messageId,
  }) async {
    await _firestore
        .collection('chats')
        .doc(emergencyId)
        .collection('messages')
        .doc(messageId)
        .delete();
  }
}
