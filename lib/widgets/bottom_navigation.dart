import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';

class DarkWatchBottomNavigation extends StatefulWidget {
  final String currentScreen;
  final Function(String) onNavigate;
  final Map<String, dynamic>? userData;

  const DarkWatchBottomNavigation({
    super.key,
    required this.currentScreen,
    required this.onNavigate,
    this.userData,
  });

  @override
  State<DarkWatchBottomNavigation> createState() =>
      _DarkWatchBottomNavigationState();
}

class _DarkWatchBottomNavigationState extends State<DarkWatchBottomNavigation>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _pulseController;
  late AnimationController _rippleController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rippleAnimation;

  final List<NavigationItem> _navItems = [
    NavigationItem(
      id: 'dashboard',
      icon: Icons.home_outlined,
      activeIcon: Icons.home,
      label: 'Home',
      color: Colors.blue,
    ),
    NavigationItem(
      id: 'security',
      icon: Icons.search_outlined,
      activeIcon: Icons.search,
      label: 'Scan',
      color: Colors.green,
    ),
    NavigationItem(
      id: 'actions',
      icon: Icons.flash_on_outlined,
      activeIcon: Icons.flash_on,
      label: 'Actions',
      color: Colors.orange,
    ),
    NavigationItem(
      id: 'gamification',
      icon: Icons.emoji_events_outlined,
      activeIcon: Icons.emoji_events,
      label: 'Rewards',
      color: Colors.purple,
    ),
    NavigationItem(
      id: 'settings',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings,
      label: 'Settings',
      color: Colors.grey,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _setupAnimations();
  }

  void _setupAnimations() {
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _rippleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.elasticOut,
    ));

    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _rippleAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _rippleController,
      curve: Curves.easeOut,
    ));

    _slideController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    _pulseController.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  void _onItemTap(String itemId) {
    _rippleController.reset();
    _rippleController.forward();
    
    // Add haptic feedback
    HapticFeedback.selectionClick();
    
    widget.onNavigate(itemId);
  }

  bool _hasUrgentAlerts() {
    // Check if there are urgent alerts (simulated logic)
    return widget.userData?['breachResults'] != null;
  }

  bool _hasActiveScans() {
    // Simulate active scan detection
    return widget.currentScreen == 'security';
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        height: 80,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.95),
              Colors.black.withOpacity(0.98),
              Colors.black,
            ],
          ),
          border: Border(
            top: BorderSide(
              color: Colors.grey[800]!,
              width: 0.5,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.8),
              blurRadius: 25,
              spreadRadius: 5,
              offset: const Offset(0, -10),
            ),
            BoxShadow(
              color: Colors.blue.withOpacity(0.1),
              blurRadius: 15,
              spreadRadius: 2,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: _navItems.map((item) {
                    final isActive = widget.currentScreen == item.id;
                    
                    return _buildNavItem(item, isActive);
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(NavigationItem item, bool isActive) {
    final hasNotification = _getNotificationState(item.id);
    
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 300),
      tween: Tween<double>(begin: 0, end: isActive ? 1 : 0),
      builder: (context, animationValue, child) {
        return GestureDetector(
          onTap: () => _onItemTap(item.id),
          child: Container(
            width: 56,
            height: 64,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ClipRect(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icon Container with effects
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer glow ring for active state
                      if (isActive)
                        AnimatedBuilder(
                          animation: _rippleAnimation,
                          builder: (context, child) {
                            return Container(
                              width: 36 + (4 * _rippleAnimation.value),
                              height: 36 + (4 * _rippleAnimation.value),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: item.color.withOpacity(
                                    0.3 * (1 - _rippleAnimation.value)
                                  ),
                                  width: 1,
                                ),
                              ),
                            );
                          },
                        ),
                      
                      // Pulsing background glow
                      if (isActive)
                        AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (context, child) {
                            return Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    item.color.withOpacity(0.3 * _pulseAnimation.value),
                                    item.color.withOpacity(0.1 * _pulseAnimation.value),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      
                      // Main icon container
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: isActive
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    item.color.withOpacity(0.3),
                                    item.color.withOpacity(0.1),
                                  ],
                                )
                              : null,
                          border: isActive
                              ? Border.all(
                                  color: item.color.withOpacity(0.6),
                                  width: 1,
                                )
                              : null,
                          boxShadow: isActive
                              ? [
                                  BoxShadow(
                                    color: item.color.withOpacity(0.3),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                        child: Transform.scale(
                          scale: 1.0 + (0.05 * animationValue),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              isActive ? item.activeIcon : item.icon,
                              key: ValueKey(isActive),
                              color: isActive ? item.color : Colors.grey[400],
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                      
                      // Notification indicators
                      if (hasNotification != null)
                        Positioned(
                          top: hasNotification == 'urgent' ? 0 : 2,
                          right: hasNotification == 'urgent' ? 0 : 2,
                          child: _buildNotificationIndicator(hasNotification, item.color),
                        ),
                      
                      // Active indicator dot
                      if (isActive)
                        Positioned(
                          top: 2,
                          right: 2,
                          child: TweenAnimationBuilder<double>(
                            duration: const Duration(milliseconds: 300),
                            tween: Tween<double>(begin: 0, end: 1),
                            builder: (context, value, child) {
                              return Transform.scale(
                                scale: value,
                                child: Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: item.color,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: item.color.withOpacity(0.5),
                                        blurRadius: 2,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                  
                  const SizedBox(height: 2),
                  
                  // Label
                  Flexible(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: TextStyle(
                        fontSize: 9,
                        color: isActive ? Colors.white : Colors.grey[500],
                        fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                        shadows: isActive
                            ? [
                                Shadow(
                                  color: item.color.withOpacity(0.3),
                                  blurRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        item.label,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ),
                  
                  // Active underline
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOutCubic,
                    width: isActive ? 16 : 0,
                    height: 1.5,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: BoxDecoration(
                      gradient: isActive
                          ? LinearGradient(
                              colors: [
                                item.color.withOpacity(0.8),
                                item.color,
                                item.color.withOpacity(0.8),
                              ],
                            )
                          : null,
                      borderRadius: BorderRadius.circular(1),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: item.color.withOpacity(0.4),
                                blurRadius: 2,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNotificationIndicator(String type, Color itemColor) {
    switch (type) {
      case 'urgent':
        return AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Container(
              width: 8 + (2 * _pulseController.value),
              height: 8 + (2 * _pulseController.value),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.8 + 0.2 * _pulseController.value),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.4),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            );
          },
        );
      case 'warning':
        return Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: Colors.orange,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.orange.withOpacity(0.4),
                blurRadius: 2,
                spreadRadius: 1,
              ),
            ],
          ),
        );
      case 'active':
        return AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: itemColor.withOpacity(0.8 + 0.2 * _pulseController.value),
                shape: BoxShape.circle,
              ),
            );
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }

  String? _getNotificationState(String itemId) {
    switch (itemId) {
      case 'dashboard':
        return null; // Dashboard doesn't need notifications as it shows everything
      case 'security':
        return _hasActiveScans() ? 'active' : null;
      case 'actions':
        return _hasUrgentAlerts() ? 'urgent' : null;
      case 'gamification':
        return null; // Could add achievement notifications later
      case 'settings':
        return null; // Could add update notifications later
      default:
        return null;
    }
  }
}

class NavigationItem {
  final String id;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Color color;

  NavigationItem({
    required this.id,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.color,
  });
}