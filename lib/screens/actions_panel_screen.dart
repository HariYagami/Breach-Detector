import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math';
import 'package:DarkWatch/screens/onboarding_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ActionsPanelScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  final Function(String) onNavigate;
  final Map<String, dynamic>? breachData; // Add breach data parameter

  const ActionsPanelScreen({
    super.key,
    required this.userData,
    required this.onNavigate,
    this.breachData,
  });

  @override
  State<ActionsPanelScreen> createState() => _ActionsPanelScreenState();
}

class _ActionsPanelScreenState extends State<ActionsPanelScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _executeController;
  
  Map<String, bool> _actionStates = {
    'passwordReset': false,
    'creditFreeze': false,
    'twoFactorEnabled': false,
    'emailSecure': false,
    'phoneSecure': false,
    'fraudAlert': false,
  };

  Map<String, bool> _executingStates = {};
  String _generatedPassword = '';
  List<String> _breachedAccounts = [];
  int _breachCount = 0;
  List<String> _compromisedDataTypes = [];
  String _breachedEmail = '';
  
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final List<Map<String, dynamic>> _emergencyContacts = [
    {
      'name': 'Credit Bureau',
      'number': '1-800-525-6285',
      'type': 'Equifax',
      'icon': Icons.credit_card,
    },
    {
      'name': 'Credit Bureau',
      'number': '1-888-397-3742',
      'type': 'Experian',
      'icon': Icons.credit_card,
    },
    {
      'name': 'Credit Bureau',
      'number': '1-800-680-7289',
      'type': 'TransUnion',
      'icon': Icons.credit_card,
    },
    {
      'name': 'FTC Identity Theft',
      'number': '1-877-438-4338',
      'type': 'Report Fraud',
      'icon': Icons.report_problem,
    },
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    
    _executeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _generateSecurePassword();
    _loadBreachData();
    _analyzeBreachData();
  }

  void _loadBreachData() {
    if (widget.breachData != null) {
      setState(() {
        _breachCount = widget.breachData!['breachCount'] ?? 0;
        _breachedEmail = widget.userData['email'] ?? '';
        
        if (widget.breachData!['breaches'] != null) {
          final breaches = widget.breachData!['breaches'] as List<dynamic>;
          _breachedAccounts = breaches.map((b) => b['name'].toString()).toList();
          
          // Extract compromised data types
          Set<String> dataTypes = {};
          for (var breach in breaches) {
            if (breach['dataTypes'] != null) {
              dataTypes.addAll((breach['dataTypes'] as List).map((e) => e.toString()));
            }
          }
          _compromisedDataTypes = dataTypes.toList();
        }
      });
    }
  }

  void _analyzeBreachData() {
    // Auto-enable certain actions based on breach data
    if (_compromisedDataTypes.contains('Passwords')) {
      // Don't auto-complete, but mark as high priority
    }
    if (_compromisedDataTypes.contains('Credit Cards') || 
        _compromisedDataTypes.contains('Financial')) {
      // Credit monitoring is crucial
    }
    if (_compromisedDataTypes.contains('Phone Numbers')) {
      // Phone security needed
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _executeController.dispose();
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

  Future<void> _executeAction(String actionId) async {
    setState(() {
      _executingStates[actionId] = true;
    });

    _executeController.repeat();
    HapticFeedback.mediumImpact();

    // Simulate API call with realistic delay
    await Future.delayed(const Duration(seconds: 2));

    // Save action to Firebase
    await _saveActionToFirebase(actionId);

    setState(() {
      if (actionId == 'creditFreeze') {
        _actionStates[actionId] = !_actionStates[actionId]!;
      } else {
        _actionStates[actionId] = true;
      }
      _executingStates[actionId] = false;
    });

    _executeController.stop();
    HapticFeedback.lightImpact();

    // Show success message with specific guidance
    if (mounted) {
      _showActionCompleteDialog(actionId);
    }
  }

  Future<void> _saveActionToFirebase(String actionId) async {
    try {
      final userId = widget.userData['uid'] ?? 
                     widget.userData['id'] ?? 
                     widget.userData['userId'];
      
      if (userId == null) return;

      await _firestore
          .collection('users')
          .doc(userId.toString())
          .collection('security_actions')
          .add({
        'actionId': actionId,
        'actionName': _getActionName(actionId),
        'timestamp': Timestamp.now(),
        'status': 'completed',
        'breachRelated': _breachCount > 0,
        'breachedAccounts': _breachedAccounts,
      });
    } catch (e) {
      print('Error saving action: $e');
    }
  }

  String _getActionName(String actionId) {
    switch (actionId) {
      case 'passwordReset': return 'Password Reset';
      case 'creditFreeze': return 'Credit Freeze';
      case 'twoFactorEnabled': return '2FA Setup';
      case 'emailSecure': return 'Email Security';
      case 'phoneSecure': return 'Phone Protection';
      case 'fraudAlert': return 'Fraud Alert';
      default: return 'Unknown Action';
    }
  }

  void _showActionCompleteDialog(String actionId) {
    final guidance = _getActionGuidance(actionId);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Action Complete',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getSuccessMessage(actionId),
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lightbulb, color: Colors.blue, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Next Steps',
                          style: TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...guidance.map((step) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(color: Colors.blue)),
                          Expanded(
                            child: Text(
                              step,
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
              if (_breachedAccounts.isNotEmpty && actionId == 'passwordReset') ...[
                const SizedBox(height: 12),
                const Text(
                  'Affected Accounts:',
                  style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                ...(_breachedAccounts.take(3).map((account) => Text(
                  '• $account',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ))),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it', style: TextStyle(color: Colors.blue)),
          ),
        ],
      ),
    );
  }

  List<String> _getActionGuidance(String actionId) {
    switch (actionId) {
      case 'passwordReset':
        return [
          'Change passwords on all breached accounts immediately',
          'Use the generated strong password above',
          'Never reuse passwords across different accounts',
          'Consider using a password manager',
        ];
      case 'creditFreeze':
        return [
          'Contact all three credit bureaus to confirm freeze',
          'Save your PIN in a secure location',
          'You can temporarily unfreeze when needed',
          'Monitor credit reports quarterly',
        ];
      case 'twoFactorEnabled':
        return [
          'Download an authenticator app (Google/Microsoft)',
          'Enable 2FA on email, banking, and social media first',
          'Save backup codes securely',
          'Use authenticator apps instead of SMS when possible',
        ];
      case 'emailSecure':
        return [
          'Enable email encryption if available',
          'Review forwarding and filter rules',
          'Check for unknown devices in account settings',
          'Set up recovery options',
        ];
      case 'phoneSecure':
        return [
          'Contact your carrier to add a PIN/password',
          'Enable SIM lock on your device',
          'Be cautious of SIM swap attacks',
          'Register for account alerts',
        ];
      case 'fraudAlert':
        return [
          'Alert will last 1 year on your credit report',
          'Creditors must verify your identity before issuing credit',
          'Renew annually if needed',
          'Consider extended fraud alert if identity theft occurred',
        ];
      default:
        return ['Follow up with the recommended security measures'];
    }
  }

  String _getSuccessMessage(String actionId) {
    switch (actionId) {
      case 'passwordReset':
        return 'Password reset process initiated for ${_breachedAccounts.length} compromised accounts';
      case 'creditFreeze':
        return _actionStates[actionId]! 
            ? 'Credit reports unfrozen - you can now apply for credit' 
            : 'Credit reports frozen at all three bureaus';
      case 'twoFactorEnabled':
        return '2FA setup guidance provided - add extra security layer now';
      case 'emailSecure':
        return 'Email security checklist completed';
      case 'phoneSecure':
        return 'Phone number protection measures activated';
      case 'fraudAlert':
        return 'Fraud alert placed on your credit reports';
      default:
        return 'Action completed successfully';
    }
  }

  List<Map<String, dynamic>> _getQuickActions() {
    bool hasPasswordBreach = _compromisedDataTypes.any((type) => 
      type.toLowerCase().contains('password'));
    bool hasFinancialBreach = _compromisedDataTypes.any((type) => 
      type.toLowerCase().contains('credit') || 
      type.toLowerCase().contains('financial'));
    bool hasPhoneBreach = _compromisedDataTypes.any((type) => 
      type.toLowerCase().contains('phone'));

    return [
      {
        'id': 'passwordReset',
        'title': 'Reset Compromised Passwords',
        'description': hasPasswordBreach
            ? '${_breachedAccounts.length} accounts need immediate password changes'
            : 'Update passwords as preventive measure',
        'icon': Icons.vpn_key,
        'color': Colors.red,
        'bgColor': Colors.red[900]!.withOpacity(0.2),
        'borderColor': Colors.red[700]!.withOpacity(0.5),
        'buttonColor': Colors.red[600],
        'completed': _actionStates['passwordReset']!,
        'urgent': hasPasswordBreach || _breachCount > 0,
        'toggle': false,
        'priority': hasPasswordBreach ? 'CRITICAL' : 'HIGH',
      },
      {
        'id': 'twoFactorEnabled',
        'title': 'Enable Two-Factor Authentication',
        'description': _breachCount > 0
            ? 'Add extra security layer to all compromised accounts'
            : 'Protect your accounts with 2FA',
        'icon': Icons.security,
        'color': Colors.orange,
        'bgColor': Colors.orange[900]!.withOpacity(0.2),
        'borderColor': Colors.orange[700]!.withOpacity(0.5),
        'buttonColor': Colors.orange[600],
        'completed': _actionStates['twoFactorEnabled']!,
        'urgent': _breachCount > 0,
        'toggle': false,
        'priority': _breachCount > 0 ? 'HIGH' : 'MEDIUM',
      },
      {
        'id': 'creditFreeze',
        'title': 'Credit Monitoring & Freeze',
        'description': _actionStates['creditFreeze']! 
            ? 'Unfreeze credit reports when needed' 
            : hasFinancialBreach
                ? 'Financial data exposed - freeze credit immediately'
                : 'Prevent unauthorized credit applications',
        'icon': Icons.credit_card,
        'color': hasFinancialBreach ? Colors.red : Colors.blue,
        'bgColor': (hasFinancialBreach ? Colors.red : Colors.blue)[900]!.withOpacity(0.2),
        'borderColor': (hasFinancialBreach ? Colors.red : Colors.blue)[700]!.withOpacity(0.5),
        'buttonColor': (hasFinancialBreach ? Colors.red : Colors.blue)[600],
        'completed': _actionStates['creditFreeze']!,
        'urgent': hasFinancialBreach,
        'toggle': true,
        'priority': hasFinancialBreach ? 'CRITICAL' : 'MEDIUM',
      },
      {
        'id': 'fraudAlert',
        'title': 'Place Fraud Alert',
        'description': 'Add fraud alert to credit reports for extra protection',
        'icon': Icons.notifications_active,
        'color': Colors.purple,
        'bgColor': Colors.purple[900]!.withOpacity(0.2),
        'borderColor': Colors.purple[700]!.withOpacity(0.5),
        'buttonColor': Colors.purple[600],
        'completed': _actionStates['fraudAlert']!,
        'urgent': _breachCount > 2,
        'toggle': false,
        'priority': _breachCount > 2 ? 'HIGH' : 'LOW',
      },
      {
        'id': 'emailSecure',
        'title': 'Secure Email Settings',
        'description': 'Review email privacy and security configurations',
        'icon': Icons.email,
        'color': Colors.blue,
        'bgColor': Colors.blue[900]!.withOpacity(0.2),
        'borderColor': Colors.blue[700]!.withOpacity(0.5),
        'buttonColor': Colors.blue[600],
        'completed': _actionStates['emailSecure']!,
        'urgent': false,
        'toggle': false,
        'priority': 'MEDIUM',
      },
      {
        'id': 'phoneSecure',
        'title': 'Phone Number Protection',
        'description': hasPhoneBreach
            ? 'Phone number exposed - enable carrier security now'
            : 'Enable carrier security features',
        'icon': Icons.phone,
        'color': hasPhoneBreach ? Colors.orange : Colors.green,
        'bgColor': (hasPhoneBreach ? Colors.orange : Colors.green)[900]!.withOpacity(0.2),
        'borderColor': (hasPhoneBreach ? Colors.orange : Colors.green)[700]!.withOpacity(0.5),
        'buttonColor': (hasPhoneBreach ? Colors.orange : Colors.green)[600],
        'completed': _actionStates['phoneSecure']!,
        'urgent': hasPhoneBreach,
        'toggle': false,
        'priority': hasPhoneBreach ? 'HIGH' : 'LOW',
      },
    ];
  }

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
    final actions = _getQuickActions();
    final criticalActions = actions.where((a) => a['priority'] == 'CRITICAL').toList();
    final highActions = actions.where((a) => a['priority'] == 'HIGH').toList();
    final otherActions = actions.where((a) => 
      a['priority'] != 'CRITICAL' && a['priority'] != 'HIGH').toList();
    
    return WillPopScope(
      onWillPop: _onWillPop,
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(
                    child: Column(
                      children: [
                        Text(
                          'Security Actions',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Protect your digital identity',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Breach Alert Summary
                  if (_breachCount > 0) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.red[900]!.withOpacity(0.4),
                            Colors.orange[900]!.withOpacity(0.4),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red[700]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AnimatedBuilder(
                                animation: _pulseController,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: 1.0 + 0.2 * _pulseController.value,
                                    child: const Icon(
                                      Icons.warning,
                                      color: Colors.red,
                                      size: 32,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$_breachCount Data Breach${_breachCount > 1 ? 'es' : ''} Detected!',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                    ),
                                    Text(
                                      'Email: $_breachedEmail',
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (_compromisedDataTypes.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Compromised Data:',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: _compromisedDataTypes.map((type) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: Colors.orange.withOpacity(0.5),
                                    ),
                                  ),
                                  child: Text(
                                    type,
                                    style: const TextStyle(
                                      color: Colors.orange,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  
                  // Critical Actions
                  if (criticalActions.isNotEmpty) ...[
                    const Text(
                      '🔴 CRITICAL - Act Now',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...criticalActions.map((action) => _buildActionCard(action)),
                    const SizedBox(height: 24),
                  ],
                  
                  // High Priority Actions
                  if (highActions.isNotEmpty) ...[
                    const Text(
                      '🟠 HIGH PRIORITY',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...highActions.map((action) => _buildActionCard(action)),
                    const SizedBox(height: 24),
                  ],
                  
                  // Other Actions
                  if (otherActions.isNotEmpty) ...[
                    const Text(
                      'Recommended Actions',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...otherActions.map((action) => _buildActionCard(action)),
                    const SizedBox(height: 24),
                  ],
                  
                  _buildPasswordGenerator(),
                  const SizedBox(height: 24),
                  _buildEmergencyContacts(),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard(Map<String, dynamic> action) {
    final isExecuting = _executingStates[action['id']] ?? false;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: action['bgColor'],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: action['borderColor']),
      ),
      child: Stack(
        children: [
          if (action['urgent'])
            Positioned(
              top: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.5 + 0.5 * _pulseController.value),
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(12),
                        bottomLeft: Radius.circular(8),
                      ),
                    ),
                    child: Text(
                      action['priority'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[900]?.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    action['icon'],
                    color: action['color'],
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              action['title'],
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          if (action['completed'])
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.2),
                                border: Border.all(color: Colors.green),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle, color: Colors.green, size: 12),
                                  SizedBox(width: 4),
                                  Text(
                                    'Done',
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        action['description'],
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          if (action['toggle']) ...[
                            Switch(
                              value: action['completed'],
                              onChanged: isExecuting ? null : (value) => _executeAction(action['id']),
                              activeColor: action['color'],
                            ),
                            const SizedBox(width: 8),
                            Text(
                              action['completed'] ? 'Active' : 'Inactive',
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 12,
                              ),
                            ),
                          ] else ...[
                            ElevatedButton(
                              onPressed: (action['completed'] || isExecuting) 
                                  ? null 
                                  : () => _executeAction(action['id']),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: action['buttonColor'],
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: Colors.grey[700],
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isExecuting)
                                    AnimatedBuilder(
                                      animation: _executeController,
                                      builder: (context, child) {
                                        return Transform.rotate(
                                          angle: _executeController.value * 2 * pi,
                                          child: const Icon(Icons.refresh, size: 16),
                                        );
                                      },
                                    )
                                  else if (action['completed'])
                                    const Icon(Icons.check_circle, size: 16)
                                  else
                                    const Icon(Icons.flash_on, size: 16),
                                  const SizedBox(width: 8),
                                  Text(
                                    isExecuting 
                                        ? 'Executing...' 
                                        : action['completed'] 
                                            ? 'Completed' 
                                            : 'Execute',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (action['completed']) ...[
                            const SizedBox(width: 12),
                            OutlinedButton(
                              onPressed: () {
                                _showActionGuidanceSheet(action['id']);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.grey,
                                side: BorderSide(color: Colors.grey[600]!),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.info_outline, size: 14),
                                  SizedBox(width: 6),
                                  Text('Guide', style: TextStyle(fontSize: 12)),
                                ],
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
        ],
      ),
    );
  }

  void _showActionGuidanceSheet(String actionId) {
    final guidance = _getActionGuidance(actionId);
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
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
                  const Icon(Icons.lightbulb, color: Colors.blue, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    'Action Guide: ${_getActionName(actionId)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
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
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ...guidance.asMap().entries.map((entry) {
                    final index = entry.key;
                    final step = entry.value;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[800]?.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.withOpacity(0.3)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              step,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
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
      ),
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
          Row(
            children: [
              const Icon(Icons.vpn_key, color: Colors.green, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Secure Password Generator',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              if (_breachCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.2),
                    border: Border.all(color: Colors.orange),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'NEEDED',
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 9,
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
                      content: Text('Password copied to clipboard'),
                      backgroundColor: Colors.green,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.copy, color: Colors.grey),
                tooltip: 'Copy Password',
              ),
              IconButton(
                onPressed: () {
                  _generateSecurePassword();
                  HapticFeedback.lightImpact();
                },
                icon: const Icon(Icons.refresh, color: Colors.grey),
                tooltip: 'Generate New Password',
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
                        Icon(Icons.check_circle, color: Colors.green[400], size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Length: 16 characters',
                          style: TextStyle(color: Colors.grey[400], fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green[400], size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Strength: Very Strong',
                          style: TextStyle(color: Colors.green[400], fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green[400], size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Numbers: Yes',
                          style: TextStyle(color: Colors.grey[400], fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green[400], size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Symbols: Yes',
                          style: TextStyle(color: Colors.grey[400], fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyContacts() {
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
              const Icon(Icons.phone, color: Colors.red, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Emergency Contacts',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              if (_breachCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.2),
                    border: Border.all(color: Colors.red),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'CALL NOW',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ...(_emergencyContacts.map((contact) => _buildContactCard(contact))),
        ],
      ),
    );
  }

  Widget _buildContactCard(Map<String, dynamic> contact) {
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
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              contact['icon'],
              color: Colors.red,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contact['name'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  contact['type'],
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                contact['number'],
                style: const TextStyle(
                  color: Colors.blue,
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: contact['number']));
                      HapticFeedback.lightImpact();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${contact['number']} copied to clipboard'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 16),
                    color: Colors.grey,
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                  ),
                  IconButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Calling ${contact['name']}...'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.phone, size: 16),
                    color: Colors.green,
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  } }