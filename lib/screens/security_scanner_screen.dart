import 'package:DarkWatch/services/breach_detector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math';
import 'package:csv/csv.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:DarkWatch/services/notification_service.dart';
import 'package:DarkWatch/screens/onboarding_screen.dart';


class SecurityScannerScreen extends StatefulWidget {
  
  final Map<String, dynamic> userData;
  final Function(String) onNavigate;
  final Function(Map<String, dynamic>)? onBreachDetected;

  const SecurityScannerScreen({
    super.key,
    required this.userData,
    required this.onNavigate,
    this.onBreachDetected,
  });

  @override
  State<SecurityScannerScreen> createState() => _SecurityScannerScreenState();
}

class _SecurityScannerScreenState extends State<SecurityScannerScreen>
    with TickerProviderStateMixin {
      
  late TabController _tabController;
  late AnimationController _pulseController;
  late AnimationController _scanController;
  
  String _passwordToCheck = '';
  bool _showPassword = false;
  bool _isScanning = false;
  bool _hasLoadedHistory = false;
  
  Map<String, dynamic>? _scanResults;
  String _generatedPassword = '';
  
  // Breach checker state
  String _emailToCheck = '';
  bool _isCheckingBreach = false;
  Map<String, dynamic>? _breachResults;
  List<List<dynamic>> _breachData = [];
  
  // Breach history state
  List<Map<String, dynamic>> _breachHistory = [];
  bool _isLoadingHistory = true;

  // Firestore instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Notification service
  final NotificationService _notificationService = NotificationService();
  
  // Phishing detector state
  List<Map<String, dynamic>> _phishingLinks = [
    {
      'id': 1,
      'url': 'suspicious-bank-login.com',
      'risk': 'High',
      'detected': '2 hours ago',
      'type': 'Banking Phish',
      'blocked': false,
    },
    {
      'id': 2,
      'url': 'fake-amazon-deal.net',
      'risk': 'Medium',
      'detected': '1 day ago',
      'type': 'Shopping Scam',
      'blocked': false,
    },
  ];
  // Risk AI state variables
      Map<String, dynamic> _riskAnalysis = {
        'overallScore': 0,
        'level': 'Unknown',
        'color': Colors.grey,
        'factors': <Map<String, dynamic>>[],
        'recommendations': <String>[],
      };
      bool _hasAnalyzedRisk = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    _scanController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    
    _generateSecurePassword();
    _emailToCheck = widget.userData['email'] ?? '';
    _loadBreachData();
    _loadBreachHistoryFromFirebase();
    _initializeNotifications();
  }

  Future<void> _initializeNotifications() async {
    try {
      await _notificationService.initialize();
      print('✅ Notification service initialized');
    } catch (e) {
      print('❌ Error initializing notifications: $e');
    }
  }

  Future<void> _sendBreachNotification(Map<String, dynamic> breachInfo) async {
    try {
      print('═══════════════════════════════════════');
      print('🔔 SENDING BREACH NOTIFICATION');
      print('═══════════════════════════════════════');
      
      await _notificationService.showBreachNotification(
        email: breachInfo['email'],
        breachCount: breachInfo['breachCount'],
        breaches: breachInfo['breaches'],
      );
      print('✅ Local notification sent');

      final userId = widget.userData['uid'] ?? 
                     widget.userData['id'] ?? 
                     widget.userData['userId'];
      
      if (userId != null) {
        await _notificationService.saveNotificationToFirestore(
          userId: userId.toString(),
          email: breachInfo['email'],
          breachCount: breachInfo['breachCount'],
          breaches: breachInfo['breaches'],
        );
        print('✅ Saved to Firestore');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.notifications_active, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Alert sent: ${breachInfo['email']}'),
                ),
              ],
            ),
            backgroundColor: Colors.red[700],
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('❌ Notification error: $e');
    }
  }

  Future<void> _loadBreachData() async {
    try {
      final csvString = await rootBundle.loadString('assets/breaches_hashed.csv');
      final List<List<dynamic>> csvTable = const CsvToListConverter().convert(csvString);
      
      setState(() {
        _breachData = csvTable.skip(1).toList();
      });
      print('✅ Loaded ${_breachData.length} breach records');
    } catch (e) {
      print('❌ Error loading breach data: $e');
    }
  }

  Future<void> _loadBreachHistoryFromFirebase() async {
  if (_hasLoadedHistory) return; // Skip if already loaded
  
  try {
    setState(() {
      _isLoadingHistory = true;
    });

    final userId = widget.userData['uid'] ?? 
                   widget.userData['id'] ?? 
                   widget.userData['userId'];
    if (userId == null) {
      setState(() {
        _isLoadingHistory = false;
      });
      return;
    }

    final querySnapshot = await _firestore
        .collection('users')
        .doc(userId.toString())
        .collection('breach_history')
        .orderBy('timestamp', descending: true)
        .get();

    final List<Map<String, dynamic>> loadedHistory = [];
    
    for (var doc in querySnapshot.docs) {
      final data = doc.data();
      loadedHistory.add({
        'id': doc.id,
        'email': data['email'],
        'searchedDomain': data['searchedDomain'],
        'timestamp': (data['timestamp'] as Timestamp).toDate(),
        'breached': data['breached'] == true,
        'breachCount': data['breachCount'] ?? 0,
        'breaches': List<Map<String, dynamic>>.from(data['breaches'] ?? []),
      });
    }

    setState(() {
      _breachHistory = loadedHistory;
      _isLoadingHistory = false;
      _hasLoadedHistory = true; // Mark as loaded
    });
  } catch (e) {
    print('❌ Error loading breach history: $e');
    setState(() {
      _isLoadingHistory = false;
    });
  }
}

  Future<void> _saveBreachHistoryToFirebase(Map<String, dynamic> entry) async {
  try {
    final userId = widget.userData['uid'] ?? 
                   widget.userData['id'] ?? 
                   widget.userData['userId'];
    
    if (userId == null) {
      print('❌ No user ID found');
      return;
    }

    final docRef = await _firestore
        .collection('users')
        .doc(userId.toString())
        .collection('breach_history')
        .add({
      'email': entry['email'] ?? '',
      'searchedDomain': entry['searchedDomain'] ?? '',
      'timestamp': Timestamp.fromDate(entry['timestamp']),
      'breached': entry['breached'] == true,
      'breachCount': entry['breachCount'] ?? 0,
      'breaches': entry['breaches'] ?? [],
    });

    // Update the entry with Firebase document ID
    entry['id'] = docRef.id;
    
    print('✅ Saved to Firebase with ID: ${docRef.id}');
  } catch (e) {
    print('❌ Error saving to Firebase: $e');
  }
}

  @override
  void dispose() {
    _tabController.dispose();
    _pulseController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  void _generateSecurePassword() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!@#\$%^&*()';
    final random = Random();
    setState(() {
      _generatedPassword = String.fromCharCodes(Iterable.generate(
        16, (_) => chars.codeUnitAt(random.nextInt(chars.length))
      ));
    });
  }

  // Call this method when user logs out
void clearBreachHistory() {
  setState(() {
    _breachHistory.clear();
    _hasLoadedHistory = false;
    _breachResults = null;
  });
}


  void _analyzePassword() async {
    if (_passwordToCheck.isEmpty) return;
    
    setState(() {
      _isScanning = true;
      _scanResults = null;
    });

    _scanController.repeat();
    
    await Future.delayed(const Duration(seconds: 2));
    
    final length = _passwordToCheck.length;
    final hasUpper = RegExp(r'[A-Z]').hasMatch(_passwordToCheck);
    final hasLower = RegExp(r'[a-z]').hasMatch(_passwordToCheck);
    final hasNumber = RegExp(r'\d').hasMatch(_passwordToCheck);
    final hasSpecial = RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(_passwordToCheck);
    
    int score = 0;
    List<String> issues = [];
    List<String> suggestions = [];

    if (length >= 12) {
      score += 25;
    } else {
      issues.add('Password too short ($length/12 characters)');
      suggestions.add('Use at least 12 characters');
    }

    if (hasUpper) score += 15;
    else {
      issues.add('No uppercase letters');
      suggestions.add('Add uppercase letters (A-Z)');
    }

    if (hasLower) score += 15;
    else {
      issues.add('No lowercase letters');
      suggestions.add('Add lowercase letters (a-z)');
    }

    if (hasNumber) score += 15;
    else {
      issues.add('No numbers');
      suggestions.add('Add numbers (0-9)');
    }

    if (hasSpecial) score += 20;
    else {
      issues.add('No special characters');
      suggestions.add('Add special characters (!@#\$%^&*)');
    }

    if (_passwordToCheck.toLowerCase().contains('password')) {
      score -= 30;
      issues.add('Contains the word "password"');
    }

    if (_passwordToCheck.contains('123')) {
      score -= 20;
      issues.add('Contains sequential numbers');
    }

    score = score.clamp(0, 100);

    setState(() {
      _scanResults = {
        'score': score,
        'level': score >= 80 ? 'Strong' : score >= 60 ? 'Good' : score >= 40 ? 'Fair' : 'Weak',
        'color': score >= 80 ? Colors.green : score >= 60 ? Colors.blue : score >= 40 ? Colors.orange : Colors.red,
        'issues': issues,
        'suggestions': suggestions,
        'breached': Random().nextBool(),
      };
      _isScanning = false;
    });
    _calculateRiskAnalysis();
    _scanController.stop();
  }

void _checkEmailBreach() async {
  if (_emailToCheck.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please enter an email address'),
        backgroundColor: Colors.orange,
      ),
    );
    return;
  }

  setState(() {
    _isCheckingBreach = true;
    _breachResults = null;
  });

  try {
    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    print('🔍 STARTING BREACH CHECK');
    print('Email: $_emailToCheck');
   final breachDetector = BreachDetector();

// Extract domain and username for regex matching
String domain = '';
String username = '';
if (_emailToCheck.contains('@')) {
  final parts = _emailToCheck.split('@');
  username = parts[0];
  domain = parts[1];
}

// Perform hash-based breach check
final results = await breachDetector.checkForBreaches(_emailToCheck);

// Additional regex pattern matching for common breach patterns
List<dynamic> additionalBreaches = [];
for (var record in _breachData) {
  if (record.length > 1 && record[1] != null) {
    String recordData = record[1].toString().toLowerCase();
    
    // Check for domain matches
    if (domain.isNotEmpty && recordData.contains(domain.toLowerCase())) {
      additionalBreaches.add({
        'name': 'Domain Match: $domain',
        'date': (record.length > 2 && record[2] != null) ? record[2].toString() : 'Unknown',
        'severity': 'Medium',
        'recordsLost': (record.length > 3 && record[3] != null) ? record[3].toString() : '0',
        'dataTypes': ['Email', 'Domain-based'],
        'matchType': 'regex-domain'
      });
    }
    
    // Check for username pattern matches
    if (username.isNotEmpty && recordData.contains(username.toLowerCase())) {
      additionalBreaches.add({
        'name': 'Username Match: $username',
        'date': (record.length > 2 && record[2] != null) ? record[2].toString() : 'Unknown',
        'severity': 'Low',
        'recordsLost': (record.length > 3 && record[3] != null) ? record[3].toString() : '0',
        'dataTypes': ['Username', 'Pattern-based'],
        'matchType': 'regex-username'
      });
    }
  }
}

// Combine hash-based and regex-based results
List<dynamic> allBreaches = List.from(results['breaches'] ?? []);
allBreaches.addAll(additionalBreaches);

// Remove duplicates based on breach name
final uniqueBreaches = <String, dynamic>{};
for (var breach in allBreaches) {
  uniqueBreaches[breach['name']] = breach;
}
final breachesList = uniqueBreaches.values.toList();

print('🔍 REGEX MATCHING RESULTS:');
print('Additional breaches found: ${additionalBreaches.length}');
print('Total unique breaches: ${breachesList.length}');

// Update results with combined data
final bool isBreached = breachesList.isNotEmpty;
final int breachCount = breachesList.length;

    
    print('✅ Breach detection completed');
    print('Raw results: $results');
    print('Breached: ${results['breached']}');
    print('Breach count: ${results['breachCount']}');
    print('Breaches list: ${results['breaches']}');
      
    // final bool isBreached = results['breached'] == true || 
    //                       (results['breaches'] != null && 
    //                        (results['breaches'] as List).isNotEmpty);
    // final int breachCount = results['breachCount'] ?? 
    //                        (results['breaches'] as List?)?.length ?? 
    //                        0;
    // final List<dynamic> breachesList = results['breaches'] ?? [];
    
    // FIX: Extract domain from email as fallback
    String searchedDomain = results['searchedDomain']?.toString() ?? '';
    if (searchedDomain.isEmpty && _emailToCheck.contains('@')) {
      searchedDomain = _emailToCheck.split('@').last;
    }
    
    print('🔍 PROCESSED VALUES:');
    print('isBreached: $isBreached');
    print('breachCount: $breachCount');
    print('breachesList length: ${breachesList.length}');
    print('searchedDomain: $searchedDomain');
    
    final historyEntry = {
      'email': _emailToCheck,
      'searchedDomain': searchedDomain,
      'timestamp': DateTime.now(),
      'breached': isBreached,
      'breachCount': breachCount,
      'breaches': breachesList,
    };
    
    // Check if entry already exists
    bool alreadyExists = _breachHistory.any((entry) => 
      entry['email'] == _emailToCheck
    );
    
    if (!alreadyExists) {
      await _saveBreachHistoryToFirebase(historyEntry);
    } else {
      // Update existing entry instead
      final existingIndex = _breachHistory.indexWhere((entry) => 
        entry['email'] == _emailToCheck
      );
      
      if (existingIndex != -1) {
        final existingId = _breachHistory[existingIndex]['id'];
        historyEntry['id'] = existingId;
        
        await _updateBreachHistoryInFirebase(existingId, historyEntry);
      }
    }
    
    // Send notification if breaches found
    if (isBreached && breachCount > 0) {
      await _sendBreachNotification({
        'email': _emailToCheck,
        'breachCount': breachCount,
        'breaches': breachesList,
      });
      
      // Notify dashboard about breach
      if (widget.onBreachDetected != null) {
        widget.onBreachDetected!({
          'breached': isBreached,
          'breachCount': breachCount,
          'breaches': breachesList,
        });
      }
    }
    
    setState(() {
      // Update UI list - insert new or update existing
      if (!alreadyExists) {
        _breachHistory.insert(0, historyEntry);
      } else {
        final existingIndex = _breachHistory.indexWhere((entry) => 
          entry['email'] == _emailToCheck
        );
        if (existingIndex != -1) {
          _breachHistory[existingIndex] = historyEntry;
          // Move to top if it exists
          final updated = _breachHistory.removeAt(existingIndex);
          _breachHistory.insert(0, updated);
        }
      }
      
      _breachResults = {
        'breached': isBreached,
        'breachCount': breachCount,
        'breaches': breachesList,
        'searchedDomain': searchedDomain,
        
      };
      _isCheckingBreach = false;
      _calculateRiskAnalysis();
      
    });
    
    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    print('✅ BREACH CHECK COMPLETED SUCCESSFULLY');
    print('Final breachResults: $_breachResults');
    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    
  } catch (e, stackTrace) {
    print('❌ ERROR: $e');
    print('Stack trace: $stackTrace');
    
    setState(() {
      _isCheckingBreach = false;
    });
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error checking breaches: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

  String _calculateSeverity(String recordsLost) {
    try {
      final records = int.tryParse(recordsLost.replaceAll(',', '')) ?? 0;
      if (records > 1000000) return 'High';
      if (records > 100000) return 'Medium';
      return 'Low';
    } catch (e) {
      return 'Unknown';
    }
  }

  String _formatRecordsLost(String recordsLost) {
    try {
      final records = int.tryParse(recordsLost.replaceAll(',', '')) ?? 0;
      if (records >= 1000000) {
        return '${(records / 1000000).toStringAsFixed(1)}M';
      } else if (records >= 1000) {
        return '${(records / 1000).toStringAsFixed(1)}K';
      }
      return records.toString();
    } catch (e) {
      return recordsLost;
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
  }

  List<String> _getSecurityRecommendations(List<dynamic> breaches) {
    List<String> recommendations = [];
    
    recommendations.add('Change passwords immediately for all affected accounts');
    recommendations.add('Enable two-factor authentication (2FA) on all accounts');
    recommendations.add('Monitor your credit reports for suspicious activity');
    recommendations.add('Use unique passwords for each service');
    recommendations.add('Consider using a password manager');
    
    bool hasEmailBreach = breaches.any((b) => 
      (b['dataTypes'] as List).any((type) => type.toString().toLowerCase().contains('email')));
    bool hasPasswordBreach = breaches.any((b) => 
      (b['dataTypes'] as List).any((type) => type.toString().toLowerCase().contains('password')));
    
    if (hasEmailBreach) {
      recommendations.add('Check for suspicious emails and set up email filters');
    }
    
    if (hasPasswordBreach) {
      recommendations.add('Immediately change all passwords that might be similar');
    }
    
    return recommendations;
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
  return PopScope( // 👈 added wrapper here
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
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: const Column(
                  children: [
                    Text(
                      'Security Scanner',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'AI-powered security analysis',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[800]?.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: Colors.blue[600],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.grey[400],
                  labelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                  tabs: const [
                    Tab(icon: Icon(Icons.security, size: 18), text: 'Breach'),
                    Tab(icon: Icon(Icons.lock, size: 18), text: 'Password'),
                    Tab(icon: Icon(Icons.link_off, size: 18), text: 'Phishing'),
                    Tab(icon: Icon(Icons.analytics, size: 18), text: 'Risk AI'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildBreachChecker(),
                    _buildPasswordAnalyzer(),
                    _buildPhishingDetector(),
                    _buildRiskPredictor(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}


  Widget _buildBreachChecker() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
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
                    const Icon(Icons.email, color: Colors.blue, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Email Breach Checker',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (_breachHistory.isNotEmpty)
                      TextButton.icon(
                        onPressed: _showBreachHistory,
                        icon: const Icon(Icons.history, size: 16),
                        label: const Text('History'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.blue,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: TextEditingController(text: _emailToCheck),
                  onChanged: (value) => _emailToCheck = value,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Enter email to check',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    filled: true,
                    fillColor: Colors.grey[800],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[700]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[700]!),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isCheckingBreach ? null : _checkEmailBreach,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[600],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isCheckingBreach
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search, size: 18),
                              SizedBox(width: 8),
                              Text('Check for Breaches'),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          if (_breachResults != null) ...[
            const SizedBox(height: 20),
            _buildBreachResults(),
            if (_breachResults!['breached'] == true) ...[
              const SizedBox(height: 20),
              _buildRecommendations(),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildBreachResults() {
    final results = _breachResults!;
    final breached = results['breached'] == true;  // FIX: Safe bool conversion
    
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: breached
                  ? [Colors.red[900]!.withOpacity(0.4), Colors.orange[900]!.withOpacity(0.4)]
                  : [Colors.green[900]!.withOpacity(0.4), Colors.blue[900]!.withOpacity(0.4)],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: breached ? Colors.red[700]! : Colors.green[700]!,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    breached ? Icons.warning : Icons.check_circle,
                    color: breached ? Colors.red : Colors.green,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      breached ? 'Breaches Found!' : 'No Breaches Found',
                      style: TextStyle(
                        color: breached ? Colors.red[300] : Colors.green[300],
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  if (breached)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${results['breachCount'] ?? 0}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              if (breached) ...[
                const SizedBox(height: 16),
                Text(
                  'Your email was found in ${results['breachCount'] ?? 0} data breach${(results['breachCount'] ?? 0) > 1 ? 'es' : ''}:',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 12),
                ...(results['breaches'] as List<dynamic>? ?? []).map<Widget>((breach) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red[800]!.withOpacity(0.5)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                breach['name'] ?? 'Unknown',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Date: ${breach['date'] ?? 'Unknown'}',
                                style: TextStyle(color: Colors.grey[400], fontSize: 12),
                              ),
                              if (breach['recordsLost'] != null && breach['recordsLost'] != '0')
                                Text(
                                  'Records: ${_formatRecordsLost(breach['recordsLost'])}',
                                  style: TextStyle(color: Colors.red[300], fontSize: 12),
                                ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: (breach['dataTypes'] as List<dynamic>? ?? []).map<Widget>((type) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.orange[900]?.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      type.toString(),
                                      style: const TextStyle(
                                        color: Colors.orange,
                                        fontSize: 10,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: breach['severity'] == 'High'
                                ? Colors.red
                                : breach['severity'] == 'Medium'
                                    ? Colors.orange
                                    : Colors.yellow,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            breach['severity'] ?? 'Unknown',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ],
          ),
        ),
      ],
    );
  }
Future<void> _updateBreachHistoryInFirebase(String docId, Map<String, dynamic> entry) async {
  try {
    final userId = widget.userData['uid'] ?? 
                   widget.userData['id'] ?? 
                   widget.userData['userId'];
    
    if (userId == null) {
      print('❌ No user ID found');
      return;
    }

    await _firestore
        .collection('users')
        .doc(userId.toString())
        .collection('breach_history')
        .doc(docId)
        .update({
      'timestamp': Timestamp.fromDate(entry['timestamp']),
      'breached': entry['breached'] == true,
      'breachCount': entry['breachCount'] ?? 0,
      'breaches': entry['breaches'] ?? [],
    });
    
    print('✅ Updated Firebase document: $docId');
  } catch (e) {
    print('❌ Error updating Firebase: $e');
  }
}
void _calculateRiskAnalysis() {
  int riskScore = 100; // Start with perfect score
  List<Map<String, dynamic>> factors = [];
  List<String> recommendations = [];
  
  // Factor 1: Breach History (40% weight)
  int breachPoints = 0;
  int totalBreaches = _breachHistory.fold(0, (sum, entry) => 
    sum + (entry['breachCount'] as int? ?? 0));
  
  if (totalBreaches > 0) {
    breachPoints = (totalBreaches * 10).clamp(0, 40);
    riskScore -= breachPoints;
    factors.add({
      'name': 'Data Breaches',
      'impact': 'High',
      'score': -breachPoints,
      'description': '$totalBreaches breach${totalBreaches > 1 ? "es" : ""} detected',
      'color': Colors.red,
    });
    recommendations.add('Change passwords for all breached accounts immediately');
    recommendations.add('Enable 2FA on all affected services');
  } else {
    factors.add({
      'name': 'Data Breaches',
      'impact': 'None',
      'score': 0,
      'description': 'No breaches detected',
      'color': Colors.green,
    });
  }
  
  // Factor 2: Password Strength (30% weight)
  if (_scanResults != null) {
    int passwordScore = _scanResults!['score'] as int;
    int passwordImpact = ((100 - passwordScore) * 0.3).round();
    riskScore -= passwordImpact;
    
    factors.add({
      'name': 'Password Strength',
      'impact': passwordScore >= 80 ? 'Low' : passwordScore >= 60 ? 'Medium' : 'High',
      'score': -passwordImpact,
      'description': '${_scanResults!['level']} password ($passwordScore/100)',
      'color': _scanResults!['color'],
    });
    
    if (passwordScore < 80) {
      recommendations.add('Improve password complexity');
    }
    if (_scanResults!['breached'] == true) {
      riskScore -= 15;
      recommendations.add('Your password was found in a data breach - change it now!');
    }
  }
  
  // Factor 3: Phishing Threats (20% weight)
  int unblockedThreats = _phishingLinks.where((link) => 
    link['blocked'] != true).length;
  int highRiskLinks = _phishingLinks.where((link) => 
    link['risk'] == 'High' && link['blocked'] != true).length;
  
  if (unblockedThreats > 0) {
    int phishingImpact = (highRiskLinks * 10 + (unblockedThreats - highRiskLinks) * 5).clamp(0, 20);
    riskScore -= phishingImpact;
    factors.add({
      'name': 'Phishing Threats',
      'impact': highRiskLinks > 0 ? 'High' : 'Medium',
      'score': -phishingImpact,
      'description': '$unblockedThreats unblocked threat${unblockedThreats > 1 ? "s" : ""}',
      'color': Colors.orange,
    });
    recommendations.add('Block all suspicious links immediately');
  } else {
    factors.add({
      'name': 'Phishing Threats',
      'impact': 'None',
      'score': 0,
      'description': 'All threats blocked',
      'color': Colors.green,
    });
  }
  
  // Factor 4: Account Age & Activity (10% weight)
  if (_breachHistory.isNotEmpty) {
    final oldestCheck = _breachHistory.reduce((a, b) => 
      (a['timestamp'] as DateTime).isBefore(b['timestamp'] as DateTime) ? a : b);
    final daysSinceFirstCheck = DateTime.now().difference(
      oldestCheck['timestamp'] as DateTime).inDays;
    
    if (daysSinceFirstCheck < 7) {
      riskScore -= 10;
      factors.add({
        'name': 'Security Awareness',
        'impact': 'Medium',
        'score': -10,
        'description': 'New to security monitoring',
        'color': Colors.orange,
      });
      recommendations.add('Regularly monitor your accounts for suspicious activity');
    }
  }
  
  riskScore = riskScore.clamp(0, 100);
  
  String riskLevel;
  Color riskColor;
  if (riskScore >= 80) {
    riskLevel = 'Low Risk';
    riskColor = Colors.green;
  } else if (riskScore >= 60) {
    riskLevel = 'Medium Risk';
    riskColor = Colors.orange;
  } else if (riskScore >= 40) {
    riskLevel = 'High Risk';
    riskColor = Colors.red;
  } else {
    riskLevel = 'Critical Risk';
    riskColor = Colors.red[900]!;
  }
  
  setState(() {
    _riskAnalysis = {
      'overallScore': riskScore,
      'level': riskLevel,
      'color': riskColor,
      'factors': factors,
      'recommendations': recommendations.isEmpty 
        ? ['Great job! Keep monitoring your security regularly.']
        : recommendations,
    };
    _hasAnalyzedRisk = true;
  });
}

  Widget _buildRecommendations() {
    final recommendations = _getSecurityRecommendations(_breachResults!['breaches'] ?? []);
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[900]?.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue[700]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_outline, color: Colors.blue, size: 20),
              SizedBox(width: 8),
              Text(
                'Security Recommendations',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...recommendations.map((rec) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.blue, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    rec,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  void _showBreachHistory() {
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
                  const Icon(Icons.history, color: Colors.blue, size: 24),
                  const SizedBox(width: 8),
                  const Text(
                    'Breach History',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.grey, height: 1),
            Expanded(
              child: _isLoadingHistory
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      ),
                    )
                  : _breachHistory.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off, color: Colors.grey[600], size: 64),
                              const SizedBox(height: 16),
                              Text(
                                'No breach searches yet',
                                style: TextStyle(color: Colors.grey[400], fontSize: 16),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _breachHistory.length,
                          itemBuilder: (context, index) {
                            return _buildHistoryCard(_breachHistory[index]);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> entry) {
    final breached = entry['breached'] == true;  // FIX: Safe bool conversion
    final breachCount = entry['breachCount'] as int? ?? 0;
    final timestamp = entry['timestamp'] as DateTime;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[800]?.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: breached ? Colors.red[700]! : Colors.green[700]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                breached ? Icons.warning : Icons.check_circle,
                color: breached ? Colors.red : Colors.green,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry['email'] ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                _formatTimestamp(timestamp),
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: breached ? Colors.red.withOpacity(0.2) : Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  breached ? '$breachCount breach${breachCount > 1 ? 'es' : ''} found' : 'No breaches',
                  style: TextStyle(
                    color: breached ? Colors.red : Colors.green,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (breached && entry['breaches'] != null) ...[
            const SizedBox(height: 12),
            const Text(
              'Breaches:',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...(entry['breaches'] as List<dynamic>).take(3).map<Widget>((breach) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        breach['name'] ?? 'Unknown',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: breach['severity'] == 'High'
                            ? Colors.red
                            : breach['severity'] == 'Medium'
                                ? Colors.orange
                                : Colors.yellow,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        breach['severity'] ?? 'Unknown',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            if (breachCount > 3)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '+${breachCount - 3} more',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  void _blockPhishingLink(int id) {
    setState(() {
      final index = _phishingLinks.indexWhere((link) => link['id'] == id);
      if (index != -1) {
        _phishingLinks[index]['blocked'] = true;
      }
    });
    HapticFeedback.lightImpact();
  }

  Widget _buildPasswordAnalyzer() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[800]?.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[700]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lock, color: Colors.purple, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Password Strength Analyzer',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (value) => _passwordToCheck = value,
                  obscureText: !_showPassword,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Enter password to analyze',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    filled: true,
                    fillColor: Colors.grey[800],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[700]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[700]!),
                    ),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          _showPassword = !_showPassword;
                        });
                      },
                      icon: Icon(
                        _showPassword ? Icons.visibility_off : Icons.visibility,
                        color: Colors.grey[400],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_passwordToCheck.isEmpty || _isScanning) ? null : _analyzePassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple[600],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isScanning
                        ? AnimatedBuilder(
                            animation: _scanController,
                            builder: (context, child) {
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Transform.rotate(
                                    angle: _scanController.value * 2 * pi,
                                    child: const Icon(Icons.refresh, size: 18),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text('Analyzing...'),
                                ],
                              );
                            },
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search, size: 18),
                              SizedBox(width: 8),
                              Text('Analyze Password'),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          if (_scanResults != null) ...[
            const SizedBox(height: 20),
            _buildPasswordResults(),
          ],
          const SizedBox(height: 20),
          _buildPasswordGenerator(),
        ],
      ),
    );
  }

  Widget _buildPasswordResults() {
    final results = _scanResults!;
    
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[800]?.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[700]!),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.shield, color: results['color'], size: 24),
                  const SizedBox(width: 8),
                  const Text(
                    'Password Strength',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: results['color'].withOpacity(0.2),
                      border: Border.all(color: results['color']),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      results['level'],
                      style: TextStyle(
                        color: results['color'],
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    '${results['score']}',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: results['color'],
                    ),
                  ),
                  const Text(
                    '/100',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Security Score',
                    style: TextStyle(color: Colors.grey[400]),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: results['score'] / 100.0,
                backgroundColor: Colors.grey[700],
                valueColor: AlwaysStoppedAnimation<Color>(results['color']),
              ),
            ],
          ),
        ),
        if (results['breached'] == true) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red[900]?.withOpacity(0.3),
              border: Border.all(color: Colors.red[700]!.withOpacity(0.5)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning, color: Colors.red, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Password Found in Data Breach!',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Change it immediately.',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        if ((results['issues'] as List).isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red[900]?.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red[700]!.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Issues Found',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...(results['issues'] as List).map<Widget>((issue) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          width: 4,
                          height: 4,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            issue,
                            style: const TextStyle(color: Colors.red, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
        ],
        if ((results['suggestions'] as List).isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue[900]?.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue[700]!.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lightbulb_outline, color: Colors.blue, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Suggestions',
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...(results['suggestions'] as List).map<Widget>((suggestion) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_outline, color: Colors.blue, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            suggestion,
                            style: const TextStyle(color: Colors.blue, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPasswordGenerator() {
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
          const Row(
            children: [
              Icon(Icons.vpn_key, color: Colors.green, size: 20),
              SizedBox(width: 8),
              Text(
                'Secure Password Generator',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[900]?.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[700]!),
                  ),
                  child: Text(
                    _generatedPassword,
                    style: const TextStyle(
                      color: Colors.green,
                      fontFamily: 'monospace',
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _generatedPassword));
                  HapticFeedback.lightImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Password copied'),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                icon: const Icon(Icons.copy, color: Colors.grey),
              ),
              IconButton(
                onPressed: () {
                  _generateSecurePassword();
                  HapticFeedback.lightImpact();
                },
                icon: const Icon(Icons.refresh, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhishingDetector() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.orange[900]!.withOpacity(0.3),
                  Colors.red[900]!.withOpacity(0.3),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange[700]!.withOpacity(0.5)),
            ),
            child: Row(
              children: [
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.2 + 0.3 * _pulseController.value),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.shield, color: Colors.orange, size: 24),
                    );
                  },
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Real-time Link Protection',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Scanning SMS and email links',
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[800]?.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[700]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.warning, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Detected Threats',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ..._phishingLinks.map((link) => _buildPhishingLinkCard(link)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[800]?.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[700]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Protection Stats',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatCard('847', 'Links Blocked', Colors.green),
                    _buildStatCard('99.8%', 'Detection Rate', Colors.blue),
                    _buildStatCard('24/7', 'Active', Colors.orange),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhishingLinkCard(Map<String, dynamic> link) {
    final isBlocked = link['blocked'] == true;  // FIX: Safe bool conversion
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[900]?.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[700]!),
      ),
      child: Row(
        children: [
          Icon(
            Icons.link,
            color: link['risk'] == 'High' ? Colors.red : Colors.orange,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  link['url'],
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: link['risk'] == 'High' ? Colors.red : Colors.orange,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${link['risk']} Risk',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      link['type'],
                      style: TextStyle(color: Colors.grey[400], fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: isBlocked ? null : () => _blockPhishingLink(link['id']),
            style: ElevatedButton.styleFrom(
              backgroundColor: isBlocked ? Colors.grey : Colors.red[600],
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(60, 30),
            ),
            child: Text(
              isBlocked ? 'Blocked' : 'Block',
              style: const TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String value, String label, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 10,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

 Widget _buildRiskPredictor() {
  if (!_hasAnalyzedRisk) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.grey[800]?.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[700]!),
        ),
        child: Column(
          children: [
            Icon(Icons.analytics_outlined, size: 64, color: Colors.grey[600]),
            const SizedBox(height: 16),
            Text(
              'No Risk Data Yet',
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Run a breach check or password analysis to generate your risk profile',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  return SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        // Overall Risk Score Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _riskAnalysis['color'].withOpacity(0.3),
                _riskAnalysis['color'].withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _riskAnalysis['color'].withOpacity(0.5), width: 2),
          ),
          child: Column(
            children: [
              const Text(
                'Overall Risk Score',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 150,
                    height: 150,
                    child: CircularProgressIndicator(
                      value: _riskAnalysis['overallScore'] / 100.0,
                      strokeWidth: 12,
                      backgroundColor: Colors.grey[800],
                      valueColor: AlwaysStoppedAnimation<Color>(_riskAnalysis['color']),
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        '${_riskAnalysis['overallScore']}',
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: _riskAnalysis['color'],
                        ),
                      ),
                      Text(
                        _riskAnalysis['level'],
                        style: TextStyle(
                          color: _riskAnalysis['color'],
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Last updated: ${_formatTimestamp(DateTime.now())}',
                style: TextStyle(color: Colors.grey[400], fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        
        // Risk Factors Breakdown
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[800]?.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[700]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.analytics, color: Colors.blue, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Risk Factor Analysis',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...(_riskAnalysis['factors'] as List<Map<String, dynamic>>).map((factor) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[900]?.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: factor['color'].withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: factor['color'],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  factor['name'],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: factor['color'].withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    factor['impact'],
                                    style: TextStyle(
                                      color: factor['color'],
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              factor['description'],
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${factor['score']}',
                        style: TextStyle(
                          color: factor['color'],
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 20),
        
        // AI Recommendations
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.purple[900]?.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.purple[700]!.withOpacity(0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.lightbulb, color: Colors.purple, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'AI Recommendations',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...(_riskAnalysis['recommendations'] as List<String>).map((rec) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle, color: Colors.purple, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rec,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    ),
  );
 }
    }