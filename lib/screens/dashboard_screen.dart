import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math';
import 'package:DarkWatch/screens/onboarding_screen.dart';
import 'security_scanner_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'actions_panel_screen.dart';
import 'package:DarkWatch/services/breach_detector.dart';
import 'package:DarkWatch/widgets/bottom_navigation.dart';
import 'package:DarkWatch/screens/intro_slideshow.dart';


class DashboardScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  final Function(String)? onNavigate;
  
  const DashboardScreen({
    super.key,
    required this.userData,
    this.onNavigate,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _riskScoreController;
  late AnimationController _slideController;
  late Animation<double> _riskScoreAnimation;
  late Animation<Offset> _slideAnimation;
  
  Timer? _monitoringTimer;
  Timer? _riskUpdateTimer;
  bool _isMonitoring = true;
  List<Map<String, dynamic>> _recentThreats = [];
  List<Map<String, dynamic>> _securityAlerts = [];
  int _currentRiskScore = 45;
  String _currentScreen = 'dashboard';
  
  int _linksBlocked = 847;
  int _activeScanCount = 0;
  int _completedActions = 0;
  DateTime _lastScanTime = DateTime.now().subtract(const Duration(hours: 2));
  
  int _totalGamePoints = 0;
  int _gamesPlayed = 0;
  
  // Notification state
  List<Map<String, dynamic>> _notifications = [];
  int _unreadNotifications = 0;
  
  Map<String, bool> _actionStates = {
    'passwordReset': false,
    'creditFreeze': false,
    'twoFactorEnabled': true,
    'emailSecure': false,
    'phoneSecure': false,
  };

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _initializeDashboard();
    _startRealTimeMonitoring();
    _startRiskScoreUpdates();
    _updateCompletedActions();
    _loadGameStats();
    _loadNotifications();
  }

  void _setupAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _riskScoreController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _riskScoreAnimation = Tween<double>(
      begin: 0,
      end: _currentRiskScore.toDouble(),
    ).animate(CurvedAnimation(
      parent: _riskScoreController,
      curve: Curves.easeOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeInOutCubic,
    ));

    _riskScoreController.forward();
    _slideController.forward();
  }

  void _initializeDashboard() {
    setState(() {
      _currentRiskScore = widget.userData['riskScore'] ?? 45;
    });
    _generateSecurityAlerts();
  }

  Future<void> _loadNotifications() async {
    try {
      final userId = widget.userData['uid'] ?? 
                     widget.userData['id'] ?? 
                     widget.userData['userId'];
      
      if (userId == null) return;

      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId.toString())
          .collection('notifications')
          .orderBy('timestamp', descending: true)
          .limit(10)
          .get();

      List<Map<String, dynamic>> loadedNotifications = [];
      int unreadCount = 0;

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final isRead = data['read'] ?? false;
        if (!isRead) unreadCount++;
        
        loadedNotifications.add({
          'id': doc.id,
          'type': data['type'] ?? 'breach',
          'title': data['title'] ?? 'Security Alert',
          'message': data['message'] ?? '',
          'timestamp': (data['timestamp'] as Timestamp).toDate(),
          'read': isRead,
          'breachCount': data['breachCount'] ?? 0,
          'email': data['email'] ?? '',
        });
      }

      setState(() {
        _notifications = loadedNotifications;
        _unreadNotifications = unreadCount;
      });
    } catch (e) {
      print('Error loading notifications: $e');
    }
  }

  void _handleBreachDetected(Map<String, dynamic> breachData) {
    // Update risk score based on breach severity
    setState(() {
      final breachCount = breachData['breachCount'] ?? 0;
      _currentRiskScore = min(100, _currentRiskScore + (breachCount * 5)).toInt();

      
      // Add to notifications
      _notifications.insert(0, {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'type': 'breach',
        'title': 'Data Breach Alert',
        'message': '${breachData['breachCount']} breach(es) found for ${breachData['email']}',
        'timestamp': DateTime.now(),
        'read': false,
        'breachCount': breachData['breachCount'],
        'email': breachData['email'],
      });
      _unreadNotifications++;
    });

    // Update risk score animation
    _riskScoreAnimation = Tween<double>(
      begin: _currentRiskScore.toDouble() - (breachData['breachCount'] * 5),
      end: _currentRiskScore.toDouble(),
    ).animate(CurvedAnimation(
      parent: _riskScoreController,
      curve: Curves.easeOut,
    ));
    
    _riskScoreController.reset();
    _riskScoreController.forward();

    // Regenerate alerts
    _generateSecurityAlerts();
  }

  void _loadGameStats() {
    final gameScores = widget.userData['gameScores'] as Map<String, dynamic>?;
    if (gameScores != null) {
      setState(() {
        _totalGamePoints = (gameScores['quiz'] ?? 0) + 
                          (gameScores['phishing'] ?? 0) + 
                          (gameScores['wordsearch'] ?? 0);
        _gamesPlayed = gameScores.values.where((score) => score > 0).length;
      });
    }
  }

  void _generateSecurityAlerts() {
    List<Map<String, dynamic>> alerts = [];
    
    if (widget.userData['breachResults'] != null) {
      final breachResults = widget.userData['breachResults'];
      if (breachResults['breached'] == true) {
        final breachCount = breachResults['breachCount'] ?? 0;
        alerts.add({
          'id': '1',
          'type': 'urgent',
          'title': 'Data Breach Detected',
          'message': 'Your email was found in $breachCount data breach${breachCount > 1 ? 'es' : ''}. Immediate action required.',
          'action': 'View Details',
          'timestamp': DateTime.now().toIso8601String(),
          'actionId': 'passwordReset',
          'screen': 'security',
        });
      }
    }

    if (!_actionStates['passwordReset']!) {
      alerts.add({
        'id': '2',
        'type': 'urgent',
        'title': 'Weak Password Detected',
        'message': 'Some of your passwords are compromised or weak. Update them now.',
        'action': 'Reset Passwords',
        'timestamp': DateTime.now().toIso8601String(),
        'actionId': 'passwordReset',
        'screen': 'actions',
      });
    }

    if (!_actionStates['twoFactorEnabled']!) {
      alerts.add({
        'id': '3',
        'type': 'warning',
        'title': 'Enable Two-Factor Authentication',
        'message': '2FA adds an extra security layer to your accounts.',
        'action': 'Setup 2FA',
        'timestamp': DateTime.now().toIso8601String(),
        'actionId': 'twoFactorEnabled',
        'screen': 'actions',
      });
    }

    if (!_actionStates['creditFreeze']!) {
      alerts.add({
        'id': '4',
        'type': 'info',
        'title': 'Credit Monitoring Recommended',
        'message': 'Freeze your credit reports to prevent identity theft.',
        'action': 'Learn More',
        'timestamp': DateTime.now().toIso8601String(),
        'actionId': 'creditFreeze',
        'screen': 'actions',
      });
    }

    alerts.add({
      'id': '5',
      'type': 'info',
      'title': 'Stay Alert for Phishing',
      'message': '$_linksBlocked malicious links blocked this month.',
      'action': 'View Protection',
      'timestamp': DateTime.now().toIso8601String(),
      'screen': 'security',
    });

    setState(() {
      _securityAlerts = alerts;
    });
  }

  void _updateCompletedActions() {
    _completedActions = _actionStates.values.where((completed) => completed).length;
  }

  void _startRealTimeMonitoring() {
    _monitoringTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      if (_isMonitoring && mounted) {
        setState(() {
          if (Random().nextDouble() < 0.3) {
            _recentThreats.add({
              'id': DateTime.now().millisecondsSinceEpoch.toString(),
              'type': ['Phishing Email', 'Suspicious Link', 'Malware Detection'][Random().nextInt(3)],
              'severity': ['High', 'Medium', 'Low'][Random().nextInt(3)],
              'timestamp': DateTime.now().toIso8601String(),
            });
            
            if (_recentThreats.length > 10) {
              _recentThreats = _recentThreats.sublist(_recentThreats.length - 10);
            }
          }
          _linksBlocked += Random().nextInt(3);
          _activeScanCount = Random().nextInt(5);
        });
      }
    });
  }

  void _startRiskScoreUpdates() {
    _riskUpdateTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        final oldScore = _currentRiskScore;
        int newScore = 70;
        
        if (_actionStates['passwordReset']!) newScore -= 15;
        if (_actionStates['twoFactorEnabled']!) newScore -= 10;
        if (_actionStates['emailSecure']!) newScore -= 8;
        if (_actionStates['phoneSecure']!) newScore -= 7;
        if (_actionStates['creditFreeze']!) newScore -= 5;
        
        newScore += Random().nextInt(10) - 5;
        newScore = newScore.clamp(0, 100);
        
        if (newScore != oldScore) {
          setState(() {
            _currentRiskScore = newScore;
          });
          
          _riskScoreAnimation = Tween<double>(
            begin: oldScore.toDouble(),
            end: newScore.toDouble(),
          ).animate(CurvedAnimation(
            parent: _riskScoreController,
            curve: Curves.easeOut,
          ));
          
          _riskScoreController.reset();
          _riskScoreController.forward();
        }
      }
    });
  }

  Color _getRiskColor(int score) {
    if (score >= 70) return Colors.red;
    if (score >= 40) return Colors.orange;
    return Colors.green;
  }

  String _getRiskLevel(int score) {
    if (score >= 70) return 'High Risk';
    if (score >= 40) return 'Medium Risk';
    return 'Low Risk';
  }

  void _showNotifications() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0D1117),
              Color(0xFF161B22),
              Color(0xFF21262D),
            ],
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.notifications, color: Colors.blue, size: 24),
                  const SizedBox(width: 8),
                  const Text(
                    'Notifications',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (_unreadNotifications > 0)
                    TextButton(
                      onPressed: _markAllAsRead,
                      child: const Text(
                        'Mark all read',
                        style: TextStyle(color: Colors.blue, fontSize: 12),
                      ),
                    ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.grey, height: 1),
            
            Expanded(
              child: _notifications.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.notifications_none, color: Colors.grey[600], size: 64),
                          const SizedBox(height: 16),
                          Text(
                            'No notifications yet',
                            style: TextStyle(color: Colors.grey[400], fontSize: 16),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _notifications.length,
                      itemBuilder: (context, index) {
                        final notification = _notifications[index];
                        return _buildNotificationCard(notification);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> notification) {
    final isRead = notification['read'] as bool;
    final timestamp = notification['timestamp'] as DateTime;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isRead ? Colors.grey[800]?.withOpacity(0.3) : Colors.red[900]?.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isRead ? Colors.grey[700]! : Colors.red[700]!,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.warning, color: Colors.red, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        notification['title'],
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (!isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  notification['message'],
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _formatTimestamp(timestamp),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }

  void _markAllAsRead() async {
    try {
      final userId = widget.userData['uid'] ?? 
                     widget.userData['id'] ?? 
                     widget.userData['userId'];
      
      if (userId == null) return;

      for (var notification in _notifications) {
        if (notification['id'] != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId.toString())
              .collection('notifications')
              .doc(notification['id'])
              .update({'read': true});
        }
      }

      setState(() {
        for (var notification in _notifications) {
          notification['read'] = true;
        }
        _unreadNotifications = 0;
      });
    } catch (e) {
      print('Error marking notifications as read: $e');
    }
  }

  void _navigateToScreen(String screen) {
    if (screen != _currentScreen) {
      setState(() {
        _currentScreen = screen;
      });
      
      if (widget.onNavigate != null) {
        widget.onNavigate!(screen);
      } else {
        Widget? targetScreen;
        switch (screen) {
          case 'security':
            targetScreen = SecurityScannerScreen(
              userData: widget.userData,
              onNavigate: _navigateToScreen,
              onBreachDetected: _handleBreachDetected,
            );
            break;
          case 'actions':
            targetScreen = ActionsPanelScreen(
              userData: widget.userData,
              onNavigate: _navigateToScreen,
            );
            break;
          default:
            return;
        }
        
        if (targetScreen != null) {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => targetScreen!,
              transitionDuration: const Duration(milliseconds: 300),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return SlideTransition(
                  position: animation.drive(
                    Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
                      .chain(CurveTween(curve: Curves.easeInOut)),
                  ),
                  child: child,
                );
              },
            ),
          );
        }
      }
    }
  }

  void _updateActionState(String actionId, bool completed) {
    setState(() {
      _actionStates[actionId] = completed;
      _updateCompletedActions();
      _generateSecurityAlerts();
    });
  }

  void _performQuickScan() {
    setState(() {
      _lastScanTime = DateTime.now();
      _activeScanCount++;
    });
    
    HapticFeedback.mediumImpact();
    
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _activeScanCount = max(0, _activeScanCount - 1);
        });
      }
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Security scan initiated - checking for threats'),
        backgroundColor: Colors.blue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _riskScoreController.dispose();
    _slideController.dispose();
    _monitoringTimer?.cancel();
    _riskUpdateTimer?.cancel();
    super.dispose();
  }
  // Add these methods before build()

Future<bool> _onWillPop() async {
  return await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      backgroundColor: const Color(0xFF1A1A1A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.logout, color: Colors.red, size: 28),
          SizedBox(width: 12),
          Text(
            'Confirm Logout',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Are you sure you want to logout?',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.orange, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your monitoring will be paused until you log back in.',
                    style: TextStyle(color: Colors.orange, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text(
            'Cancel',
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, true);
            _performLogout();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    ),
  ) ?? false;
}

void _performLogout() async {
  HapticFeedback.mediumImpact();

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.red),
              SizedBox(height: 16),
              Text(
                'Logging out...',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  await Future.delayed(const Duration(milliseconds: 1500));

  if (mounted) {
    Navigator.pop(context);

    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const OnboardingScreen(),
        transitionDuration: const Duration(milliseconds: 800),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: animation.drive(
                Tween(begin: const Offset(-1.0, 0.0), end: Offset.zero)
                    .chain(CurveTween(curve: Curves.easeInOut)),
              ),
              child: child,
            ),
          );
        },
      ),
      (route) => false,
    );
  }
}

 @override
Widget build(BuildContext context) {
  return PopScope(
    canPop: false,
    onPopInvoked: (bool didPop) async {
      if (didPop) return;
      final shouldPop = await _onWillPop();
      if (shouldPop && context.mounted) {
        Navigator.of(context).pop();
      }
    },
    child: Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0D1117),
              Color(0xFF161B22),
              Color(0xFF21262D),
            ],
          ),
        ),
        child: SafeArea(
          child: SlideTransition(
            position: _slideAnimation,
            child: _buildDashboard(),
          ),
        ),
      ),
    ),
  );
}


  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          _buildRiskScoreCard(),
          const SizedBox(height: 24),
          _buildRealTimeStats(),
          const SizedBox(height: 24),
          _buildMonitoringStatus(),
          const SizedBox(height: 24),
          if (_securityAlerts.isNotEmpty) ...[
            _buildSecurityAlerts(),
            const SizedBox(height: 24),
          ],
          _buildQuickActions(),
          const SizedBox(height: 24),
          _buildRecentActivity(),
          const SizedBox(height: 24),
          _buildBreachStatusCard(),
          const SizedBox(height: 24),
          if (_gamesPlayed > 0) _buildGamificationCard(),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final email = widget.userData['email'] as String;
    final username = email.split('@')[0];

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DarkWatch',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                'Welcome back, $username',
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Row(
          children: [
            Stack(
              children: [
                IconButton(
                  onPressed: _showNotifications,
                  icon: const Icon(
                    Icons.notifications_outlined,
                    color: Colors.grey,
                  ),
                ),
                if (_unreadNotifications > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        _unreadNotifications.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                else if (_securityAlerts.where((a) => a['type'] == 'urgent').isNotEmpty)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        return Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.8 + 0.2 * _pulseController.value),
                            shape: BoxShape.circle,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    _getRiskColor(_currentRiskScore).withOpacity(0.8),
                    Colors.blue.withOpacity(0.8),
                  ],
                ),
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: Colors.white,
                size: 20,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRiskScoreCard() {
    return AnimatedBuilder(
      animation: _riskScoreAnimation,
      builder: (context, child) {
        final animatedScore = _riskScoreAnimation.value.toInt();
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.grey[800]!.withOpacity(0.8),
                Colors.grey[900]!.withOpacity(0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _getRiskColor(animatedScore).withOpacity(0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: _getRiskColor(animatedScore).withOpacity(0.1),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          color: _getRiskColor(animatedScore),
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        const Flexible(
                          child: Text(
                            'Cyber Risk Score',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          '$animatedScore',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: _getRiskColor(animatedScore),
                          ),
                        ),
                        const Text(
                          '/100',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getRiskColor(animatedScore).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _getRiskColor(animatedScore),
                              ),
                            ),
                            child: Text(
                              _getRiskLevel(animatedScore),
                              style: TextStyle(
                                fontSize: 12,
                                color: _getRiskColor(animatedScore),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: Colors.grey[700],
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: animatedScore / 100,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            gradient: LinearGradient(
                              colors: [
                                _getRiskColor(animatedScore),
                                _getRiskColor(animatedScore).withOpacity(0.7),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Icon(
                    animatedScore < 50 
                        ? Icons.trending_down 
                        : Icons.trending_up,
                    color: animatedScore < 50 
                        ? Colors.green 
                        : Colors.red,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    animatedScore < 50 
                        ? '↓ Improving' 
                        : '↑ Monitor',
                    style: TextStyle(
                      fontSize: 12,
                      color: animatedScore < 50 
                          ? Colors.green 
                          : Colors.red,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRealTimeStats() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blue[900]!.withOpacity(0.3),
            Colors.purple[900]!.withOpacity(0.3),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue[700]!.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.analytics, color: Colors.blue, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Real-time Protection',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green),
                ),
                child: const Text(
                  'Active',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatCard(
                _linksBlocked.toString(),
                'Links Blocked',
                Colors.green,
                Icons.block,
              ),
              _buildStatCard(
                _activeScanCount.toString(),
                'Active Scans',
                Colors.orange,
                Icons.radar,
              ),
              _buildStatCard(
                '$_completedActions/5',
                'Actions Done',
                Colors.blue,
                Icons.check_circle,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String value, String label, Color color, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMonitoringStatus() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[800]!.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey[700]!,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2 + 0.3 * _pulseController.value),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.wifi_tethering,
                      color: Colors.green,
                      size: 20,
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Text(
                  'Dark Web Monitoring',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Flexible(
                child: Text(
                  'Monitoring Active',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green),
                ),
                child: const Text(
                  'Protected',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMonitoringStat('24/7', 'Surveillance', Colors.blue),
              _buildMonitoringStat('2.5M', 'Sites Monitored', Colors.green),
              _buildMonitoringStat('${_recentThreats.length}', 'Active Threats', Colors.orange),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonitoringStat(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityAlerts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.orange,
              size: 20,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Security Alerts',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange),
              ),
              child: Text(
                '${_securityAlerts.where((a) => a['type'] == 'urgent').length}',
                style: const TextStyle(
                  color: Colors.orange,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...(_securityAlerts.take(3).map((alert) => _buildAlertCard(alert))),
      ],
    );
  }

  Widget _buildAlertCard(Map<String, dynamic> alert) {
    Color alertColor;
    switch (alert['type']) {
      case 'urgent':
        alertColor = Colors.red;
        break;
      case 'warning':
        alertColor = Colors.orange;
        break;
      default:
        alertColor = Colors.blue;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: alertColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: alertColor.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: alertColor.withOpacity(0.1),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning,
            color: alertColor,
            size: 14,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert['title'],
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  alert['message'],
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withOpacity(0.8),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {
              if (alert['actionId'] != null) {
                _updateActionState(alert['actionId'], true);
              }
              if (alert['screen'] != null) {
                _navigateToScreen(alert['screen']);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: alertColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              textStyle: const TextStyle(fontSize: 10),
              minimumSize: const Size(60, 30),
            ),
            child: Text(alert['action']),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionCard(
                'Breach Scanner',
                'Check Email',
                Icons.email_outlined,
                Colors.blue,
                () => _navigateToScreen('security'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildQuickActionCard(
                'Password Check',
                'Analyze Strength',
                Icons.lock_outline,
                Colors.purple,
                () => _navigateToScreen('security'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionCard(
                'Phishing Detector',
                'Scan Links',
                Icons.link_off,
                Colors.orange,
                () => _navigateToScreen('security'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildQuickActionCard(
                'Security Actions',
                'Protect Now',
                Icons.flash_on,
                Colors.red,
                () => _navigateToScreen('actions'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withOpacity(0.3),
              color.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.5),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: color,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: color.withOpacity(0.8),
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[800]?.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[700]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history, color: Colors.purple, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Recent Threats',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _performQuickScan(),
                child: const Text(
                  'Scan Now',
                  style: TextStyle(color: Colors.purple, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_recentThreats.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No recent threats detected',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
              ),
            )
          else
            ...(_recentThreats.take(3).map((threat) => _buildThreatItem(threat))),
        ],
      ),
    );
  }

  Widget _buildThreatItem(Map<String, dynamic> threat) {
    final severityColor = threat['severity'] == 'High' 
        ? Colors.red 
        : threat['severity'] == 'Medium' 
            ? Colors.orange 
            : Colors.green;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[900]?.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: severityColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: severityColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  threat['type'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Detected ${DateTime.parse(threat['timestamp']).difference(DateTime.now()).abs().inMinutes} min ago',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: severityColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              threat['severity'],
              style: TextStyle(
                color: severityColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreachStatusCard() {
    final breachResults = widget.userData['breachResults'];
    final hasBreaches = breachResults != null && breachResults['breached'] == true;
    final breachCount = hasBreaches ? (breachResults['breachCount'] ?? 0) : 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: hasBreaches
              ? [
                  Colors.red[900]!.withOpacity(0.4),
                  Colors.orange[900]!.withOpacity(0.4),
                ]
              : [
                  Colors.green[900]!.withOpacity(0.4),
                  Colors.blue[900]!.withOpacity(0.4),
                ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasBreaches 
              ? Colors.red[700]!.withOpacity(0.5)
              : Colors.green[700]!.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasBreaches ? Icons.warning : Icons.verified_user,
                color: hasBreaches ? Colors.red : Colors.green,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasBreaches ? 'Breach Alert' : 'Email Monitoring',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: hasBreaches ? Colors.red[300] : Colors.green[300],
                      ),
                    ),
                    Text(
                      hasBreaches 
                          ? '$breachCount breach${breachCount > 1 ? 'es' : ''} found for your email'
                          : 'No breaches detected',
                      style: TextStyle(
                        fontSize: 12,
                        color: hasBreaches ? Colors.red[200] : Colors.green[200],
                      ),
                    ),
                  ],
                ),
              ),
              if (hasBreaches)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$breachCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.email,
                          color: Colors.grey[400],
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            widget.userData['email'] ?? '',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Last scan: ${_lastScanTime.hour}:${_lastScanTime.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  _performQuickScan();
                  _navigateToScreen('security');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: hasBreaches ? Colors.red : Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(fontSize: 11),
                  minimumSize: const Size(80, 32),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(hasBreaches ? Icons.security : Icons.refresh, size: 14),
                    const SizedBox(width: 4),
                    Text(hasBreaches ? 'Fix Now' : 'Rescan'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGamificationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.purple[900]!.withOpacity(0.4),
            Colors.pink[900]!.withOpacity(0.4),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.purple[700]!.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.emoji_events,
                color: Colors.amber,
                size: 24,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cyber Training',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Learn security through games',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  Text(
                    _totalGamePoints.toString(),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber,
                    ),
                  ),
                  const Text(
                    'Total Points',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.grey[700],
              ),
              Column(
                children: [
                  Text(
                    _gamesPlayed.toString(),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  const Text(
                    'Games Played',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.grey[700],
              ),
              Column(
                children: [
                  const Icon(
                    Icons.star,
                    color: Colors.amber,
                    size: 24,
                  ),
                  Text(
                    _gamesPlayed > 0 ? 'Active' : 'Start',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (widget.onNavigate != null) {
                  widget.onNavigate!('games');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.videogame_asset, size: 18),
                  SizedBox(width: 8),
                  Text('Play Games'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}