import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:DarkWatch/screens/splash_screen.dart';
import 'package:DarkWatch/screens/dashboard_screen.dart';
import 'package:DarkWatch/screens/security_scanner_screen.dart';
import 'package:DarkWatch/screens/actions_panel_screen.dart';
import 'package:DarkWatch/screens/settings_screen.dart';
import 'package:DarkWatch/widgets/bottom_navigation.dart';
import 'package:DarkWatch/screens/gamification_screen.dart';
import 'package:DarkWatch/services/notification_service.dart';

// Background message handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('Handling background message: ${message.messageId}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  print('🚀 Starting DarkWatch app...');
  
  // Initialize Firebase
  await Firebase.initializeApp();
  print('✅ Firebase initialized');
  
  // Set up background message handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  
  // Initialize notification service FIRST
  final notificationService = NotificationService();
  await notificationService.initialize();
  print('✅ Notification service initialized in main');
  
  // Request FCM permissions
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    provisional: false,
  );
  print('✅ FCM permissions requested');
  
  runApp(const DarkWatchApp());
}

class DarkWatchApp extends StatelessWidget {
  const DarkWatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DarkWatch',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        colorScheme: ColorScheme.fromSwatch(
          primarySwatch: Colors.green,
          brightness: Brightness.dark,
        ).copyWith(
          background: Colors.black,
          surface: const Color(0xFF1A1A1A),
          primary: Colors.green,
          secondary: Colors.blue,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class MainNavigationController extends StatefulWidget {
  final Map<String, dynamic> userData;

  const MainNavigationController({
    super.key,
    required this.userData,
  });

  @override
  State<MainNavigationController> createState() => _MainNavigationControllerState();
}

class _MainNavigationControllerState extends State<MainNavigationController> {
  String _currentScreen = 'dashboard';
  late PageController _pageController;
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _setupForegroundMessageHandler();
  }

  void _setupForegroundMessageHandler() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      print('📨 Foreground message received: ${message.messageId}');

      if (notification != null && android != null) {
        _notificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'darkwatch_breach_alerts',
              'DarkWatch Breach Alerts',
              channelDescription: 'Critical security alerts for data breaches',
              importance: Importance.max,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _navigateToScreen(String screenId) {
    setState(() {
      _currentScreen = screenId;
    });

    int pageIndex;
    switch (screenId) {
      case 'dashboard':
        pageIndex = 0;
        break;
      case 'security':
        pageIndex = 1;
        break;
      case 'actions':
        pageIndex = 2;
        break;
      case 'gamification':
        pageIndex = 3;
        break;
      case 'settings':
        pageIndex = 4;
        break;
      default:
        pageIndex = 0;
    }

    _pageController.animateToPage(
      pageIndex,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          String screenId;
          switch (index) {
            case 0:
              screenId = 'dashboard';
              break;
            case 1:
              screenId = 'security';
              break;
            case 2:
              screenId = 'actions';
              break;
            case 3:
              screenId = 'gamification';
              break;
            case 4:
              screenId = 'settings';
              break;
            default:
              screenId = 'dashboard';
          }
          setState(() {
            _currentScreen = screenId;
          });
        },
        children: [
          DashboardScreen(
            userData: widget.userData,
            onNavigate: _navigateToScreen,
          ),
          SecurityScannerScreen(
            userData: widget.userData,
            onNavigate: _navigateToScreen,
          ),
          ActionsPanelScreen(
            userData: widget.userData,
            onNavigate: _navigateToScreen,
          ),
          GamificationScreen(
            userData: widget.userData,
            onNavigate: _navigateToScreen,
          ),
          SettingsScreen(
            userData: widget.userData,
            onNavigate: _navigateToScreen,
          ),
        ],
      ),
      bottomNavigationBar: DarkWatchBottomNavigation(
        currentScreen: _currentScreen,
        onNavigate: _navigateToScreen,
        userData: widget.userData,
      ),
    );
  }
}