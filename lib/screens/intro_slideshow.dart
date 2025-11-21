import 'package:flutter/material.dart';
import 'package:DarkWatch/screens/onboarding_screen.dart';

class IntroSlideshow extends StatefulWidget {
  const IntroSlideshow({super.key});

  @override
  State<IntroSlideshow> createState() => _IntroSlideshowState();
}

class _IntroSlideshowState extends State<IntroSlideshow>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _autoPlayController;
  late AnimationController _fadeController;
  late AnimationController _contentFadeController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _contentFadeAnimation;
  
  int _currentIndex = 0;
  bool _isAutoPlay = true;

  final List<SlideData> _slides = [
    SlideData(
      title: 'Register Your Identity',
      subtitle: 'Secure Protection Starts Here',
      description:
          'Register your email and phone number. We\'ll securely store them as encrypted hashes to monitor the dark web for any data breaches.',
      icon: Icons.shield_outlined,
      color: const Color(0xFF4CAF50),
      features: [
        'Military-grade encryption',
        'Zero-knowledge storage',
        'Instant breach alerts',
      ],
      imageUrl:
          'https://images.unsplash.com/photo-1639503547276-90230c4a4198?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxkaWdpdGFsJTIwc2VjdXJpdHklMjBhYnN0cmFjdHxlbnwxfHx8fDE3NTgzNjU5NzN8MA&ixlib=rb-4.1.0&q=80&w=1080',
    ),
    SlideData(
      title: '24/7 Dark Web Monitoring',
      subtitle: 'We Never Sleep, So You Can',
      description:
          'Our AI continuously scans dark web forums, marketplaces, and databases. If your data appears anywhere, you\'ll know instantly.',
      icon: Icons.search,
      color: const Color(0xFF2196F3),
      features: [
        'Real-time scanning',
        '2.5M+ monitored sites',
        'Advanced AI detection',
      ],
      imageUrl:
          'https://images.unsplash.com/photo-1668854195247-ee80a6ee1e9f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxjeWJlciUyMG5ldHdvcmslMjBzZWN1cml0eXxlbnwxfHx8fDE3NTgzNjU5NzZ8MA&ixlib=rb-4.1.0&q=80&w=1080',
    ),
    SlideData(
      title: 'AI-Powered Security Features',
      subtitle: 'Smart Protection That Learns',
      description:
          'Advanced password analysis, phishing detection, and risk prediction powered by machine learning algorithms.',
      icon: Icons.visibility,
      color: const Color(0xFF9C27B0),
      features: [
        'Password strength analysis',
        'Phishing link detection',
        'Predictive threat modeling',
      ],
      imageUrl:
          'https://images.unsplash.com/photo-1477039181047-efb4357d01bd?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxkYXRhJTIwcHJvdGVjdGlvbiUyMHByaXZhY3l8ZW58MXx8fHwxNzU4MzY1OTc5fDA&ixlib=rb-4.1.0&q=80&w=1080',
    ),
    SlideData(
      title: 'One-Tap Security Actions',
      subtitle: 'Respond to Threats Instantly',
      description:
          'When threats are detected, take immediate action with one tap. Reset passwords, freeze credit, enable 2FA, and more.',
      icon: Icons.flash_on,
      color: const Color(0xFFFF9800),
      features: [
        'Instant password resets',
        'Credit monitoring controls',
        'Emergency response tools',
      ],
      imageUrl:
          'https://images.unsplash.com/photo-1643398899826-2fca1e015fad?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxkYXJrJTIwd2ViJTIwdGVjaG5vbG9neXxlbnwxfHx8fDE3NTgyNzAxMTl8MA&ixlib=rb-4.1.0&q=80&w=1080',
    ),
    SlideData(
      title: 'Gamified Security Journey',
      subtitle: 'Level Up Your Protection',
      description:
          'Earn badges, complete challenges, and compete on leaderboards while improving your cybersecurity posture.',
      icon: Icons.emoji_events,
      color: const Color(0xFFF44336),
      features: [
        'Security achievement system',
        'Weekly challenges',
        'Global leaderboards',
      ],
      imageUrl:
          'https://images.unsplash.com/photo-1639503547276-90230c4a4198?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxkaWdpdGFsJTIwc2VjdXJpdHklMjBhYnN0cmFjdHxlbnwxfHx8fDE3NTgzNjU5NzN8MA&ixlib=rb-4.1.0&q=80&w=1080',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    
    _autoPlayController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _contentFadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOutCubic,
    );

    _contentFadeAnimation = CurvedAnimation(
      parent: _contentFadeController,
      curve: Curves.easeOut,
    );

    _setupAutoPlay();
    _fadeController.forward();
    _contentFadeController.forward();
  }

  void _setupAutoPlay() {
    _autoPlayController.addStatusListener((status) {
      if (status == AnimationStatus.completed && _isAutoPlay && mounted) {
        _nextSlide();
        if (mounted) {
          _autoPlayController.reset();
          _autoPlayController.forward();
        }
      }
    });
    
    if (_isAutoPlay) {
      _autoPlayController.forward();
    }
  }

  void _nextSlide() {
    if (_currentIndex < _slides.length - 1) {
      final nextIndex = _currentIndex + 1;
      _animateToPage(nextIndex);
    } else {
      setState(() {
        _isAutoPlay = false;
      });
      _autoPlayController.stop();
    }
  }

  void _prevSlide() {
    if (_currentIndex > 0) {
      final prevIndex = _currentIndex - 1;
      _animateToPage(prevIndex);
      _stopAutoPlay();
    }
  }

  void _goToSlide(int index) {
    if (index != _currentIndex) {
      _animateToPage(index);
      _stopAutoPlay();
    }
  }

  void _animateToPage(int index) {
    if (!mounted) return;
    
    // Fade out content
    _contentFadeController.reverse().then((_) {
      if (!mounted) return;
      
      setState(() {
        _currentIndex = index;
      });

      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOutCubicEmphasized,
      );

      // Fade in new content
      _contentFadeController.forward();
    });
  }

  void _stopAutoPlay() {
    if (mounted) {
      setState(() {
        _isAutoPlay = false;
      });
      _autoPlayController.stop();
    }
  }

  void _skipToOnboarding() {
    if (!mounted) return;
    
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const OnboardingScreen(),
        transitionDuration: const Duration(milliseconds: 1200),
        reverseTransitionDuration: const Duration(milliseconds: 600),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curvedAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubicEmphasized,
            reverseCurve: Curves.easeInCubic,
          );
          
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(curvedAnimation),
            child: FadeTransition(
              opacity: curvedAnimation,
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _autoPlayController.dispose();
    _fadeController.dispose();
    _contentFadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.black, Color(0xFF1A1A1A), Color(0xFF2D2D2D)],
          ),
        ),
        child: Stack(
          children: [
            // Background images with crossfade
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 800),
              switchInCurve: Curves.easeInOutCubic,
              switchOutCurve: Curves.easeInOutCubic,
              child: Container(
                key: ValueKey<int>(_currentIndex),
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: NetworkImage(_slides[_currentIndex].imageUrl),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withOpacity(0.6),
                      BlendMode.darken,
                    ),
                  ),
                ),
              ),
            ),

            // Content
            PageView.builder(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (index) {
                if (mounted && index != _currentIndex) {
                  setState(() {
                    _currentIndex = index;
                  });
                }
              },
              itemCount: _slides.length,
              itemBuilder: (context, index) {
                return FadeTransition(
                  opacity: _contentFadeAnimation,
                  child: _buildSlideContent(_slides[index]),
                );
              },
            ),

            // Navigation Arrows with smooth fade
            Positioned(
              left: 16,
              top: MediaQuery.of(context).size.height * 0.5 - 25,
              child: AnimatedOpacity(
                opacity: _currentIndex > 0 ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                child: IgnorePointer(
                  ignoring: _currentIndex == 0,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _prevSlide,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.chevron_left,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            
            Positioned(
              right: 16,
              top: MediaQuery.of(context).size.height * 0.5 - 25,
              child: AnimatedOpacity(
                opacity: _currentIndex < _slides.length - 1 ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                child: IgnorePointer(
                  ignoring: _currentIndex >= _slides.length - 1,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _nextSlide,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.chevron_right,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Page Indicators
            Positioned(
              bottom: 120,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (index) => GestureDetector(
                    onTap: () => _goToSlide(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeInOutCubicEmphasized,
                      width: index == _currentIndex ? 32 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: index == _currentIndex
                            ? _slides[_currentIndex].color
                            : Colors.white.withOpacity(0.4),
                        boxShadow: index == _currentIndex
                            ? [
                                BoxShadow(
                                  color: _slides[_currentIndex].color.withOpacity(0.4),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                )
                              ]
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Progress Bar
            Positioned(
              bottom: 80,
              left: 24,
              right: 24,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: Container(
                  height: 4,
                  color: Colors.white.withOpacity(0.2),
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeInOutCubicEmphasized,
                    alignment: Alignment.centerLeft,
                    widthFactor: (_currentIndex + 1) / _slides.length,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _slides[_currentIndex].color,
                            _slides[_currentIndex].color.withOpacity(0.6),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Action Buttons
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _skipToOnboarding,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    child: const Text(
                      'Skip Intro',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    switchInCurve: Curves.easeInOutCubic,
                    switchOutCurve: Curves.easeInOutCubic,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: animation,
                          child: child,
                        ),
                      );
                    },
                    child: _currentIndex == _slides.length - 1
                        ? ElevatedButton(
                            key: const ValueKey('get-started'),
                            onPressed: _skipToOnboarding,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _slides[_currentIndex].color,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                              elevation: 4,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Get Started',
                                  style: TextStyle(fontSize: 16),
                                ),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward, size: 16),
                              ],
                            ),
                          )
                        : ElevatedButton(
                            key: const ValueKey('next'),
                            onPressed: _nextSlide,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white, width: 1.5),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Next'),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward, size: 16),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),

            // Auto-play indicator
            if (_isAutoPlay)
              Positioned(
                top: 60,
                right: 24,
                child: AnimatedBuilder(
                  animation: _autoPlayController,
                  builder: (context, child) {
                    return Transform.rotate(
                      angle: _autoPlayController.value * 2 * 3.14159,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.2),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.green, width: 1.5),
                        ),
                        child: const Icon(
                          Icons.refresh,
                          color: Colors.green,
                          size: 16,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlideContent(SlideData slide) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon with smooth scale animation
          TweenAnimationBuilder<double>(
            key: ValueKey('icon_${slide.icon}'),
            duration: const Duration(milliseconds: 600),
            tween: Tween<double>(begin: 0.8, end: 1.0),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: Hero(
                  tag: 'slide_icon_${slide.icon}',
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          slide.color,
                          slide.color.withOpacity(0.7),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: slide.color.withOpacity(0.3),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: Icon(
                      slide.icon,
                      size: 60,
                      color: Colors.white,
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 40),

          // Title with slide-up animation
          TweenAnimationBuilder<Offset>(
            duration: const Duration(milliseconds: 600),
            tween: Tween<Offset>(
              begin: const Offset(0, 20),
              end: Offset.zero,
            ),
            curve: Curves.easeOutCubic,
            builder: (context, offset, child) {
              return Transform.translate(
                offset: offset,
                child: Opacity(
                  opacity: (20 - offset.dy) / 20,
                  child: child,
                ),
              );
            },
            child: Text(
              slide.title,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                height: 1.2,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: 16),

          // Subtitle
          TweenAnimationBuilder<Offset>(
            duration: const Duration(milliseconds: 700),
            tween: Tween<Offset>(
              begin: const Offset(0, 20),
              end: Offset.zero,
            ),
            curve: Curves.easeOutCubic,
            builder: (context, offset, child) {
              return Transform.translate(
                offset: offset,
                child: Opacity(
                  opacity: (20 - offset.dy) / 20,
                  child: child,
                ),
              );
            },
            child: Text(
              slide.subtitle,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: slide.color,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: 24),

          // Description
          TweenAnimationBuilder<Offset>(
            duration: const Duration(milliseconds: 800),
            tween: Tween<Offset>(
              begin: const Offset(0, 20),
              end: Offset.zero,
            ),
            curve: Curves.easeOutCubic,
            builder: (context, offset, child) {
              return Transform.translate(
                offset: offset,
                child: Opacity(
                  opacity: (20 - offset.dy) / 20,
                  child: child,
                ),
              );
            },
            child: Text(
              slide.description,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
              maxLines: 4,
            ),
          ),

          const SizedBox(height: 32),

          // Features with staggered animation
          Column(
            children: slide.features.asMap().entries.map((entry) {
              final index = entry.key;
              final feature = entry.value;
              
              return TweenAnimationBuilder<double>(
                duration: Duration(milliseconds: 700 + (index * 100)),
                tween: Tween<double>(begin: 0.0, end: 1.0),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: Opacity(
                      opacity: value,
                      child: child,
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.1),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [slide.color, slide.color.withOpacity(0.6)],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          feature,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class SlideData {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color color;
  final List<String> features;
  final String imageUrl;

  SlideData({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.color,
    required this.features,
    required this.imageUrl,
  });
}