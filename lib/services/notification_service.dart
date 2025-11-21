import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) {
      print('✅ Notification service already initialized');
      return;
    }

    print('🔧 Initializing notification service...');

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iOSSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iOSSettings,
    );

    final bool? initialized = await _notificationsPlugin.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    print('📱 Plugin initialized: $initialized');

    // Create Android notification channel
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'darkwatch_breach_alerts', // Use unique ID
      'DarkWatch Breach Alerts',
      description: 'Critical security alerts for data breaches',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      ledColor: Color(0xFFFF0000),
    );

    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      await androidImplementation.createNotificationChannel(channel);
      print('📢 Android notification channel created');
      
      // Request notification permission for Android 13+
      final bool? granted = await androidImplementation.requestNotificationsPermission();
      print('🔔 Android notification permission: $granted');
    }

    // Request permissions for iOS
    final IOSFlutterLocalNotificationsPlugin? iOSImplementation =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
    
    if (iOSImplementation != null) {
      final bool? granted = await iOSImplementation.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      print('🍎 iOS notification permission: $granted');
    }

    _initialized = true;
    print('✅ Notification service fully initialized');
  }

  void _onNotificationTapped(NotificationResponse response) {
    print('🔔 Notification tapped: ${response.payload}');
    // Handle navigation based on payload
  }

  Future<void> showBreachNotification({
    required String email,
    required int breachCount,
    required List<dynamic> breaches,
  }) async {
    print('=== SENDING BREACH NOTIFICATION ===');
    print('Email: $email');
    print('Breach count: $breachCount');
    
    if (!_initialized) {
      print('⚠️ Notification service not initialized! Initializing now...');
      await initialize();
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'darkwatch_breach_alerts', // Match channel ID
      'DarkWatch Breach Alerts',
      channelDescription: 'Critical security alerts for data breaches',
      importance: Importance.max,
      priority: Priority.high,
      color: Color(0xFFFF0000),
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(''),
      enableLights: true,
      ledColor: Color(0xFFFF0000),
      ledOnMs: 1000,
      ledOffMs: 500,
      ticker: 'Data Breach Detected!',
    );

    const DarwinNotificationDetails iOSDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'default',
      badgeNumber: 1,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iOSDetails,
    );

    final String title = '⚠️ Data Breach Alert!';
    final String body = breachCount == 1
        ? 'Your email was found in 1 data breach! Tap to view details.'
        : 'Your email was found in $breachCount data breaches! Tap to view details.';

    final int notificationId = DateTime.now().millisecondsSinceEpoch.remainder(100000);
    
    print('📤 Showing notification ID: $notificationId');
    print('Title: $title');
    print('Body: $body');

    try {
      await _notificationsPlugin.show(
        notificationId,
        title,
        body,
        details,
        payload: 'breach_alert:$email',
      );
      print('✅ Notification shown successfully!');
    } catch (e) {
      print('❌ Error showing notification: $e');
      rethrow;
    }
  }

  Future<void> saveNotificationToFirestore({
    required String userId,
    required String email,
    required int breachCount,
    required List<dynamic> breaches,
  }) async {
    try {
      print('💾 Saving notification to Firestore for user: $userId');
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .add({
        'title': '⚠️ Data Breach Detected',
        'body':
            'Your email was found in $breachCount data breach${breachCount > 1 ? 'es' : ''}',
        'email': email,
        'breachCount': breachCount,
        'breaches': breaches,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'type': 'breach_alert',
      });
      
      print('✅ Notification saved to Firestore');
    } catch (e) {
      print('❌ Error saving notification to Firestore: $e');
      rethrow;
    }
  }

  Future<void> testNotification() async {
    print('🧪 Testing notification...');
    await showBreachNotification(
      email: 'test@example.com',
      breachCount: 1,
      breaches: [{'name': 'Test Breach', 'date': '2025-01-01'}],
    );
  }

  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }
}