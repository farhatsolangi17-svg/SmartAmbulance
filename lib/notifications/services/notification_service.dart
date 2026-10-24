import 'dart:async';
import 'dart:developer' as developer;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;

  StreamSubscription<String>? _tokenRefreshSubscription;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _emergencySubscription;

  bool _initialized = false;

  // ============================================================
  // INITIALIZE NOTIFICATION SERVICE
  // ============================================================

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    try {
      // --------------------------------------------------------
      // REQUEST NOTIFICATION PERMISSION
      // --------------------------------------------------------

      final NotificationSettings permission = await _messaging
          .requestPermission(
            alert: true,
            badge: true,
            sound: true,
            provisional: false,
          );

      developer.log(
        'Notification permission: ${permission.authorizationStatus}',
        name: 'NotificationService',
      );

      // --------------------------------------------------------
      // INITIALIZE LOCAL NOTIFICATIONS
      // --------------------------------------------------------

      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initializationSettings =
          InitializationSettings(android: androidSettings);

      await _localNotifications.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          developer.log(
            'Notification tapped: ${response.payload}',
            name: 'NotificationService',
          );
        },
      );

      // --------------------------------------------------------
      // CREATE ANDROID NOTIFICATION CHANNEL
      // --------------------------------------------------------

      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'smart_ambulance_notifications',
        'Smart Ambulance Notifications',
        description: 'Emergency and chat notifications',
        importance: Importance.max,
        playSound: true,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);

      // --------------------------------------------------------
      // SAVE FCM TOKEN
      // --------------------------------------------------------

      await saveToken();

      // --------------------------------------------------------
      // LISTEN FOR TOKEN REFRESH
      // --------------------------------------------------------

      listenForTokenRefresh();

      // --------------------------------------------------------
      // FOREGROUND FCM LISTENER
      // --------------------------------------------------------

      _foregroundMessageSubscription ??= FirebaseMessaging.onMessage.listen((
        RemoteMessage message,
      ) async {
        developer.log(
          'Foreground FCM notification received: '
          '${message.messageId}',
          name: 'NotificationService',
        );

        final RemoteNotification? notification = message.notification;

        if (notification == null) {
          return;
        }

        await showLocalNotification(
          title: notification.title ?? 'Smart Ambulance',
          body: notification.body ?? 'New notification received.',
          payload: message.data['emergencyId']?.toString(),
        );
      });

      // --------------------------------------------------------
      // FIRESTORE EMERGENCY LISTENER
      // --------------------------------------------------------

      startEmergencyListener();

      _initialized = true;

      developer.log(
        'Notification service initialized successfully.',
        name: 'NotificationService',
      );
    } catch (e) {
      developer.log(
        'Notification initialization error.',
        name: 'NotificationService',
        error: e,
      );
    }
  }

  // ============================================================
  // SAVE FCM TOKEN
  // ============================================================

  Future<void> saveToken() async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        developer.log(
          'No logged-in user. FCM token not saved.',
          name: 'NotificationService',
        );
        return;
      }

      final String? token = await _messaging.getToken();

      if (token == null || token.isEmpty) {
        developer.log('FCM token is empty.', name: 'NotificationService');
        return;
      }

      await _firestore.collection('users').doc(user.uid).set({
        'fcmToken': token,
        'notificationEnabled': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      developer.log(
        'FCM token saved successfully.',
        name: 'NotificationService',
      );
    } catch (e) {
      developer.log(
        'Error saving FCM token.',
        name: 'NotificationService',
        error: e,
      );
    }
  }

  // ============================================================
  // TOKEN REFRESH LISTENER
  // ============================================================

  void listenForTokenRefresh() {
    if (_tokenRefreshSubscription != null) {
      return;
    }

    _tokenRefreshSubscription = _messaging.onTokenRefresh.listen((
      String newToken,
    ) async {
      try {
        final User? user = FirebaseAuth.instance.currentUser;

        if (user == null) {
          return;
        }

        await _firestore.collection('users').doc(user.uid).set({
          'fcmToken': newToken,
          'notificationEnabled': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        developer.log(
          'FCM token refreshed and saved.',
          name: 'NotificationService',
        );
      } catch (e) {
        developer.log(
          'Error saving refreshed FCM token.',
          name: 'NotificationService',
          error: e,
        );
      }
    });
  }

  // ============================================================
  // LISTEN FOR NEW EMERGENCY REQUESTS
  // ============================================================

  void startEmergencyListener() {
    if (_emergencySubscription != null) {
      return;
    }

    _emergencySubscription = _firestore
        .collection('emergencies')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen(
          (QuerySnapshot<Map<String, dynamic>> snapshot) {
            for (final DocumentChange<Map<String, dynamic>> change
                in snapshot.docChanges) {
              // Only notify when a NEW emergency document appears.
              if (change.type != DocumentChangeType.added) {
                continue;
              }

              final Map<String, dynamic>? data = change.doc.data();

              if (data == null) {
                continue;
              }

              final String patientName =
                  data['patientName']?.toString() ?? 'Emergency Patient';

              final String emergencyType =
                  data['emergencyType']?.toString() ?? 'Medical Emergency';

              developer.log(
                'New emergency detected: ${change.doc.id}',
                name: 'NotificationService',
              );

              showLocalNotification(
                title: '🚑 New Emergency Request',
                body: '$patientName - $emergencyType',
                payload: change.doc.id,
              );
            }
          },
          onError: (Object error) {
            developer.log(
              'Emergency listener error.',
              name: 'NotificationService',
              error: error,
            );
          },
        );
  }

  // ============================================================
  // SHOW LOCAL NOTIFICATION
  // ============================================================

  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'smart_ambulance_notifications',
            'Smart Ambulance Notifications',
            channelDescription: 'Emergency and chat notifications',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
      );

      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(2147483647),
        title: title,
        body: body,
        notificationDetails: notificationDetails,
        payload: payload,
      );
    } catch (e) {
      developer.log(
        'Unable to show local notification.',
        name: 'NotificationService',
        error: e,
      );
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  Future<void> dispose() async {
    await _foregroundMessageSubscription?.cancel();
    await _tokenRefreshSubscription?.cancel();
    await _emergencySubscription?.cancel();

    _foregroundMessageSubscription = null;
    _tokenRefreshSubscription = null;
    _emergencySubscription = null;

    _initialized = false;
  }
}
