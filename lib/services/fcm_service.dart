// lib/services/fcm_service.dart
// Helper service for managing Firebase Cloud Messaging

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  // Initialize FCM
  Future<void> initialize() async {
    try {
      // Request permissions
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        print('✅ FCM: User granted notification permission');
        
        // Get and store token
        await _getAndStoreToken();
        
        // Listen to token refresh
        _messaging.onTokenRefresh.listen((newToken) {
          _fcmToken = newToken;
          print('🔄 FCM: Token refreshed');
        });

        // Setup message handlers
        _setupMessageHandlers();
        
        // Initialize local notifications
        await _initializeLocalNotifications();
      } else {
        print('❌ FCM: User declined notification permission');
      }
    } catch (e) {
      print('❌ FCM: Initialization error: $e');
    }
  }

  // Get FCM token and store it
  Future<String?> _getAndStoreToken() async {
    try {
      _fcmToken = await _messaging.getToken();
      print('📱 FCM Token: $_fcmToken');
      return _fcmToken;
    } catch (e) {
      print('❌ FCM: Error getting token: $e');
      return null;
    }
  }

  // Save FCM token to Firestore
  Future<void> saveTokenToFirestore(String userId) async {
    try {
      if (_fcmToken == null) {
        await _getAndStoreToken();
      }

      if (_fcmToken != null) {
        await _firestore.collection('users').doc(userId).set({
          'fcmToken': _fcmToken,
          'lastTokenUpdate': FieldValue.serverTimestamp(),
          'platform': Theme.of(NavigationService.navigatorKey.currentContext!).platform.toString(),
        }, SetOptions(merge: true));
        
        print('✅ FCM: Token saved to Firestore for user $userId');
      }
    } catch (e) {
      print('❌ FCM: Error saving token: $e');
    }
  }

  // Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@drawable/ic_notification');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Create Android notification channel
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'security_alerts',
      'Security Alerts',
      description: 'Critical security breach notifications',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  // Setup message handlers
  void _setupMessageHandlers() {
    // Foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('📬 FCM: Received foreground message');
      _handleForegroundMessage(message);
    });

    // Background message tapped
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('🔔 FCM: Notification tapped (background)');
      _handleNotificationTap(message);
    });

    // App opened from terminated state
    _messaging.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        print('🚀 FCM: App opened from notification (terminated)');
        _handleNotificationTap(message);
      }
    });
  }

  // Handle foreground messages
  void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    final android = message.notification?.android;

    if (notification != null) {
      _showLocalNotification(
        title: notification.title ?? 'Security Alert',
        body: notification.body ?? 'You have a new security notification',
        payload: message.data.toString(),
      );
    }
  }

  // Show local notification
  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'security_alerts',
      'Security Alerts',
      channelDescription: 'Critical security breach notifications',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      color: Color(0xFFFF0000),
      playSound: true,
      enableVibration: true,
      icon: '@drawable/ic_notification',
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecond,
      title,
      body,
      details,
      payload: payload,
    );
  }

  // Handle notification tap
  void _handleNotificationTap(RemoteMessage message) {
    final data = message.data;
    
    if (data['type'] == 'breach_alert') {
      // Navigate to breach checker screen
      NavigationService.navigatorKey.currentState?.pushNamed(
        '/security-scanner',
        arguments: {'initialTab': 0}, // Breach checker tab
      );
    }
  }

  // Notification tap callback
  void _onNotificationTap(NotificationResponse response) {
    print('Notification tapped with payload: ${response.payload}');
    // Handle navigation based on payload
  }

  // Subscribe to topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic);
      print('✅ FCM: Subscribed to topic: $topic');
    } catch (e) {
      print('❌ FCM: Error subscribing to topic: $e');
    }
  }

  // Unsubscribe from topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _messaging.unsubscribeFromTopic(topic);
      print('✅ FCM: Unsubscribed from topic: $topic');
    } catch (e) {
      print('❌ FCM: Error unsubscribing from topic: $e');
    }
  }

  // Send breach notification (call Cloud Function)
  Future<bool> sendBreachNotification({
    required String userId,
    required String email,
    required int breachCount,
    required List<Map<String, dynamic>> breaches,
  }) async {
    try {
      // Get user's FCM token from Firestore
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final fcmToken = userDoc.data()?['fcmToken'];

      if (fcmToken == null) {
        print('❌ FCM: No token found for user $userId');
        return false;
      }

      // The Cloud Function will be triggered automatically by Firestore
      // when breach_history is created, but you can also call it directly:
      
      /*
      final functions = FirebaseFunctions.instance;
      final callable = functions.httpsCallable('sendBreachNotification');
      
      final result = await callable.call({
        'token': fcmToken,
        'title': '⚠️ Data Breach Detected',
        'body': 'Your email $email was found in $breachCount data breach${breachCount > 1 ? 'es' : ''}',
        'breachData': {
          'email': email,
          'breachCount': breachCount,
          'breaches': breaches,
        },
      });
      
      print('✅ FCM: Notification sent - ${result.data}');
      return true;
      */
      
      return true;
    } catch (e) {
      print('❌ FCM: Error sending notification: $e');
      return false;
    }
  }

  // Get notification count
  Future<int> getUnreadNotificationCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('read', isEqualTo: false)
          .get();
      
      return snapshot.docs.length;
    } catch (e) {
      print('❌ FCM: Error getting notification count: $e');
      return 0;
    }
  }

  // Mark notification as read
  Future<void> markNotificationAsRead(String userId, String notificationId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .update({'read': true});
      
      print('✅ FCM: Notification marked as read');
    } catch (e) {
      print('❌ FCM: Error marking notification as read: $e');
    }
  }

  // Clear all notifications
  Future<void> clearAllNotifications(String userId) async {
    try {
      final batch = _firestore.batch();
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .get();

      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      print('✅ FCM: All notifications cleared');
    } catch (e) {
      print('❌ FCM: Error clearing notifications: $e');
    }
  }
}

// Navigation service for global navigation
class NavigationService {
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}