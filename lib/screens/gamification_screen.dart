import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:DarkWatch/screens/onboarding_screen.dart';
import 'dart:math';
import 'dart:ui';

class GamificationScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  final Function(String)? onNavigate;

  const GamificationScreen({
    super.key,
    required this.userData,
    this.onNavigate,
  });

  @override
  State<GamificationScreen> createState() => _GamificationScreenState();
}

class _GamificationScreenState extends State<GamificationScreen>
    with TickerProviderStateMixin {
  late AnimationController _glowController;
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  int totalPoints = 0;
  int gamesPlayed = 0;
Map<String, int> gameScores = {};

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadProgress();
  }

  void _setupAnimations() {
    _glowController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOut,
    ));

    _slideController.forward();
  }

void _loadProgress() {
  // Load scores from userData
  final savedScores = widget.userData['gameScores'] as Map<String, dynamic>?;
  
  setState(() {
    if (savedScores != null) {
      gameScores = {
        'quiz': savedScores['quiz'] ?? 0,
        'phishing': savedScores['phishing'] ?? 0,
        'wordsearch': savedScores['wordsearch'] ?? 0,
      };
    } else {
      gameScores = {
        'quiz': 0,
        'phishing': 0,
        'wordsearch': 0,
      };
    }
    totalPoints = gameScores.values.fold(0, (sum, score) => sum + score);
    gamesPlayed = gameScores.values.where((score) => score > 0).length;
  });
}

void _updateGameScore(String gameId, int score) {
  setState(() {
    if (score > gameScores[gameId]!) {
      gameScores[gameId] = score;
    }
    // Save to userData
    widget.userData['gameScores'] = Map<String, dynamic>.from(gameScores);
    _loadProgress();
  });
}

  @override
  void dispose() {
    _glowController.dispose();
    _slideController.dispose();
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
   return WillPopScope(
  onWillPop: _onWillPop,  // ← Just this simple change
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
              child: CustomScrollView(
                slivers: [
                  _buildAppBar(),
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildStatsCard(),
                        const SizedBox(height: 24),
                        _buildGamesGrid(),
                        const SizedBox(height: 100),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

 Widget _buildAppBar() {
  return SliverAppBar(
    expandedHeight: 120,
    floating: false,
    pinned: true,
    backgroundColor: Colors.transparent,
    automaticallyImplyLeading: false,
    centerTitle: true,  // ← THIS LINE WAS ADDED HERE
    flexibleSpace: FlexibleSpaceBar(
      centerTitle: true,  // ← This was already here from before
      title: const Text(
        'Cyber Games',
           style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.purple.withOpacity(0.3),
                Colors.blue.withOpacity(0.3),
              ],
            ),
          ),
        ),
      ),
    );
  } 
  
  Widget _buildStatsCard() {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.purple[900]!.withOpacity(0.4),
                Colors.blue[900]!.withOpacity(0.4),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.purple.withOpacity(0.3 + 0.2 * _glowController.value),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withOpacity(0.2 * _glowController.value),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                Icons.emoji_events,
                totalPoints.toString(),
                'Total Points',
                Colors.amber,
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.grey[700],
              ),
              _buildStatItem(
                Icons.games,
                gamesPlayed.toString(),
                'Games Played',
                Colors.blue,
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.grey[700],
              ),
              _buildStatItem(
                Icons.trending_up,
                '${(totalPoints / 3).toInt()}',
                'Avg Score',
                Colors.green,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildGamesGrid() {
    final games = [
      {
        'id': 'quiz',
        'title': 'Safety Quiz',
        'subtitle': 'Test your knowledge',
        'icon': Icons.quiz,
        'color': Colors.blue,
        'screen': OnlineSafetyQuizScreen(
          onComplete: (score) => _updateGameScore('quiz', score),
        ),
      },
      {
        'id': 'phishing',
        'title': 'Phishing Detective',
        'subtitle': 'Spot the threats',
        'icon': Icons.security,
        'color': Colors.red,
        'screen': PhishingGameScreen(
          onComplete: (score) => _updateGameScore('phishing', score),
        ),
      },
      {
        'id': 'wordsearch',
        'title': 'Word Search',
        'subtitle': 'Find tech terms',
        'icon': Icons.grid_on,
        'color': Colors.green,
        'screen': WordSearchGameScreen(
          onComplete: (score) => _updateGameScore('wordsearch', score),
        ),
      },
    ];

    return Column(
      children: games.map((game) => _buildGameCard(game)).toList(),
    );
  }

  Widget _buildGameCard(Map<String, dynamic> game) {
    final bestScore = gameScores[game['id']] ?? 0;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => game['screen']),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              (game['color'] as Color).withOpacity(0.3),
              (game['color'] as Color).withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: (game['color'] as Color).withOpacity(0.5),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: (game['color'] as Color).withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                game['icon'],
                color: game['color'],
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game['title'],
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    game['subtitle'],
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[400],
                    ),
                  ),
                  if (bestScore > 0) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.star,
                          color: Colors.amber,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Best: $bestScore pts',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: game['color'],
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// Online Safety Quiz Screen
class OnlineSafetyQuizScreen extends StatefulWidget {
  final Function(int) onComplete;

  const OnlineSafetyQuizScreen({super.key, required this.onComplete});

  @override
  State<OnlineSafetyQuizScreen> createState() => _OnlineSafetyQuizScreenState();
}

class _OnlineSafetyQuizScreenState extends State<OnlineSafetyQuizScreen> {
  int currentQuestion = 0;
  int score = 0;
  bool answered = false;
  int? selectedAnswer;

  final List<Map<String, dynamic>> questions = [
    {
      'question': 'What is two-factor authentication (2FA)?',
      'options': [
        'Using two passwords',
        'An extra security layer requiring a second verification',
        'Having two email accounts',
        'Logging in twice',
      ],
      'correct': 1,
    },
    {
      'question': 'Which password is the strongest?',
      'options': [
        'password123',
        'qwerty',
        'T9!xK#mP2@vL',
        'myname2024',
      ],
      'correct': 2,
    },
    {
      'question': 'What should you do if you receive a suspicious email?',
      'options': [
        'Click all links to check',
        'Reply with your password',
        'Delete it and report as spam',
        'Forward it to friends',
      ],
      'correct': 2,
    },
    {
      'question': 'What is phishing?',
      'options': [
        'A type of fishing sport',
        'Fraudulent attempt to obtain sensitive information',
        'A cybersecurity tool',
        'A safe browsing technique',
      ],
      'correct': 1,
    },
    {
      'question': 'How often should you update your passwords?',
      'options': [
        'Never',
        'Every 5 years',
        'Every 3-6 months',
        'Only when hacked',
      ],
      'correct': 2,
    },
  ];

  void _selectAnswer(int index) {
    if (answered) return;

    setState(() {
      selectedAnswer = index;
      answered = true;
      if (index == questions[currentQuestion]['correct']) {
        score += 20;
      }
    });

    HapticFeedback.mediumImpact();

    Future.delayed(const Duration(seconds: 2), () {
      if (currentQuestion < questions.length - 1) {
        setState(() {
          currentQuestion++;
          answered = false;
          selectedAnswer = null;
        });
      } else {
        _showResults();
      }
    });
  }

  void _showResults() {
    widget.onComplete(score);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.blue[900]!.withOpacity(0.95),
                Colors.purple[900]!.withOpacity(0.95),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.blue, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                score >= 80 ? Icons.emoji_events : Icons.check_circle,
                color: Colors.amber,
                size: 64,
              ),
              const SizedBox(height: 16),
              Text(
                score >= 80 ? 'Excellent!' : score >= 60 ? 'Good Job!' : 'Keep Learning!',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'You scored $score/100',
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                ),
                child: const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final question = questions[currentQuestion];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Question ${currentQuestion + 1}/${questions.length}'),
        actions: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Score: $score',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0D1117),
              Color(0xFF161B22),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(
                value: (currentQuestion + 1) / questions.length,
                backgroundColor: Colors.grey[800],
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
              const SizedBox(height: 40),
              Text(
                question['question'],
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 40),
              ...List.generate(
                question['options'].length,
                (index) => _buildOptionButton(
                  question['options'][index],
                  index,
                  question['correct'],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionButton(String text, int index, int correctIndex) {
    Color? backgroundColor;
    Color? borderColor;

    if (answered) {
      if (index == correctIndex) {
        backgroundColor = Colors.green.withOpacity(0.3);
        borderColor = Colors.green;
      } else if (index == selectedAnswer) {
        backgroundColor = Colors.red.withOpacity(0.3);
        borderColor = Colors.red;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: ElevatedButton(
        onPressed: () => _selectAnswer(index),
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? Colors.grey[850],
          foregroundColor: Colors.white,
          padding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: borderColor ?? Colors.grey[700]!,
              width: 2,
            ),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}

// Phishing Game Screen
class PhishingGameScreen extends StatefulWidget {
  final Function(int) onComplete;

  const PhishingGameScreen({super.key, required this.onComplete});

  @override
  State<PhishingGameScreen> createState() => _PhishingGameScreenState();
}

class _PhishingGameScreenState extends State<PhishingGameScreen> {
  int currentLink = 0;
  int score = 0;
  int lives = 3;

  final List<Map<String, dynamic>> links = [
    {
      'url': 'https://paypal.com/verify-account',
      'safe': true,
      'reason': 'Official PayPal domain',
    },
    {
      'url': 'http://paypa1.com/login',
      'safe': false,
      'reason': 'Fake domain - notice "paypa1" instead of "paypal"',
    },
    {
      'url': 'https://amaz0n.com/prize-winner',
      'safe': false,
      'reason': 'Suspicious - zero instead of "o" in amazon',
    },
    {
      'url': 'https://google.com/search',
      'safe': true,
      'reason': 'Legitimate Google domain',
    },
    {
      'url': 'http://microsoft-security-alert.net/virus',
      'safe': false,
      'reason': 'Fake security alert with suspicious domain',
    },
    {
      'url': 'https://github.com/repository',
      'safe': true,
      'reason': 'Official GitHub domain',
    },
    {
      'url': 'https://netf1ix.com/free-account',
      'safe': false,
      'reason': 'Number "1" replacing "l" in Netflix',
    },
    {
      'url': 'https://apple.com/support',
      'safe': true,
      'reason': 'Official Apple domain',
    },
  ];

  void _checkLink(bool userSaysSafe) {
    final link = links[currentLink];
    final correct = link['safe'] == userSaysSafe;

    if (correct) {
      score += 15;
      HapticFeedback.lightImpact();
    } else {
      lives--;
      HapticFeedback.heavyImpact();
    }

    _showFeedback(correct, link['reason']);
  }

  void _showFeedback(bool correct, String reason) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                (correct ? Colors.green : Colors.red)[900]!.withOpacity(0.95),
                (correct ? Colors.green : Colors.red)[800]!.withOpacity(0.95),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: correct ? Colors.green : Colors.red,
              width: 2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                correct ? Icons.check_circle : Icons.cancel,
                color: Colors.white,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                correct ? 'Correct!' : 'Wrong!',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                reason,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() {
                    currentLink++;
                    if (currentLink >= links.length || lives == 0) {
                      _showResults();
                    }
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: correct ? Colors.green : Colors.red,
                ),
                child: const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showResults() {
    widget.onComplete(score);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.red[900]!.withOpacity(0.95),
                Colors.orange[900]!.withOpacity(0.95),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.red, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                score >= 90 ? Icons.shield : Icons.security,
                color: Colors.white,
                size: 64,
              ),
              const SizedBox(height: 16),
              Text(
                score >= 90 ? 'Expert Detective!' : score >= 60 ? 'Good Job!' : 'Keep Training!',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Score: $score points',
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                ),
                child: const Text('Finish'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (currentLink >= links.length || lives == 0) {
      return Scaffold(body: Container());
    }

    final link = links[currentLink];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Phishing Detective'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.favorite, color: Colors.red),
                Text(' $lives', style: TextStyle(fontSize: 16)),
                SizedBox(width: 16),
                Text('Score: $score', style: TextStyle(fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0D1117),
              Color(0xFF161B22),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Link ${currentLink + 1} of ${links.length}',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[400],
                ),
              ),
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[850],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.red.withOpacity(0.5),
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.link,
                      color: Colors.red,
                      size: 32,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Is this link safe?',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey[400],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SelectableText(
                        link['url'],
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontFamily: 'Courier',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 60),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _checkLink(false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.dangerous, size: 32),
                          SizedBox(height: 8),
                          Text(
                            'PHISHING',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _checkLink(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.verified_user, size: 32),
                          SizedBox(height: 8),
                          Text(
                            'SAFE',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Word Search Game Screen
class WordSearchGameScreen extends StatefulWidget {
  final Function(int) onComplete;

  const WordSearchGameScreen({super.key, required this.onComplete});

  @override
  State<WordSearchGameScreen> createState() => _WordSearchGameScreenState();
}

class _WordSearchGameScreenState extends State<WordSearchGameScreen> {
  late List<List<String>> grid;
  late List<String> wordsToFind;
  Set<String> foundWords = {};
  List<Position> selectedCells = [];
  int score = 0;
  Timer? gameTimer;
  int timeLeft = 180; // 3 minutes

  final List<String> techWords = [
    'HACKER',
    'PORTS',
    'FIREWALL',
    'MALWARE',
    'PHISHING',
    'ENCRYPT',
    'VIRUS',
    'TROJAN',
  ];

  @override
  void initState() {
    super.initState();
    _initializeGrid();
    _startTimer();
  }

  void _initializeGrid() {
    grid = List.generate(12, (_) => List.generate(12, (_) => ''));
    wordsToFind = List.from(techWords);
    
    // Place words in grid
    for (String word in techWords) {
      _placeWord(word);
    }
    
    // Fill empty cells with random letters
    final random = Random();
    for (int i = 0; i < 12; i++) {
      for (int j = 0; j < 12; j++) {
        if (grid[i][j].isEmpty) {
          grid[i][j] = String.fromCharCode(65 + random.nextInt(26));
        }
      }
    }
  }

  void _placeWord(String word) {
    final random = Random();
    bool placed = false;
    int attempts = 0;

    while (!placed && attempts < 100) {
      attempts++;
      
      // Random direction: 0=horizontal, 1=vertical, 2=diagonal
      int direction = random.nextInt(3);
      int row = random.nextInt(12);
      int col = random.nextInt(12);
      
      if (_canPlaceWord(word, row, col, direction)) {
        _placeWordInDirection(word, row, col, direction);
        placed = true;
      }
    }
  }

  bool _canPlaceWord(String word, int row, int col, int direction) {
    int len = word.length;
    
    switch (direction) {
      case 0: // Horizontal
        if (col + len > 12) return false;
        for (int i = 0; i < len; i++) {
          if (grid[row][col + i].isNotEmpty && grid[row][col + i] != word[i]) {
            return false;
          }
        }
        return true;
        
      case 1: // Vertical
        if (row + len > 12) return false;
        for (int i = 0; i < len; i++) {
          if (grid[row + i][col].isNotEmpty && grid[row + i][col] != word[i]) {
            return false;
          }
        }
        return true;
        
      case 2: // Diagonal
        if (row + len > 12 || col + len > 12) return false;
        for (int i = 0; i < len; i++) {
          if (grid[row + i][col + i].isNotEmpty && 
              grid[row + i][col + i] != word[i]) {
            return false;
          }
        }
        return true;
        
      default:
        return false;
    }
  }

  void _placeWordInDirection(String word, int row, int col, int direction) {
    for (int i = 0; i < word.length; i++) {
      switch (direction) {
        case 0: // Horizontal
          grid[row][col + i] = word[i];
          break;
        case 1: // Vertical
          grid[row + i][col] = word[i];
          break;
        case 2: // Diagonal
          grid[row + i][col + i] = word[i];
          break;
      }
    }
  }

  void _startTimer() {
    gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        timeLeft--;
        if (timeLeft <= 0 || foundWords.length == techWords.length) {
          timer.cancel();
          _showResults();
        }
      });
    });
  }

  void _onCellTap(int row, int col) {
    setState(() {
      Position pos = Position(row, col);
      
      if (selectedCells.contains(pos)) {
        selectedCells.remove(pos);
      } else {
        selectedCells.add(pos);
      }
      
      _checkSelectedWord();
    });
  }

  void _checkSelectedWord() {
    if (selectedCells.length < 3) return;
    
    String selectedWord = '';
    for (Position pos in selectedCells) {
      selectedWord += grid[pos.row][pos.col];
    }
    
    if (techWords.contains(selectedWord) && !foundWords.contains(selectedWord)) {
      setState(() {
        foundWords.add(selectedWord);
        score += selectedWord.length * 10;
        selectedCells.clear();
      });
      
      HapticFeedback.mediumImpact();
      
      if (foundWords.length == techWords.length) {
        gameTimer?.cancel();
        _showResults();
      }
    }
  }

  void _showResults() {
    final finalScore = score + (timeLeft * 2);
    widget.onComplete(finalScore);
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.green[900]!.withOpacity(0.95),
                Colors.teal[900]!.withOpacity(0.95),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.green, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                foundWords.length == techWords.length 
                    ? Icons.emoji_events 
                    : Icons.search,
                color: Colors.amber,
                size: 64,
              ),
              const SizedBox(height: 16),
              Text(
                foundWords.length == techWords.length 
                    ? 'Perfect!' 
                    : 'Time\'s Up!',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Found: ${foundWords.length}/${techWords.length}',
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white70,
                ),
              ),
              Text(
                'Score: $finalScore points',
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 14,
                  ),
                ),
                child: const Text('Finish'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    gameTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Word Search'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.timer, color: Colors.green),
                Text(
                  ' ${timeLeft}s',
                  style: TextStyle(fontSize: 16),
                ),
                SizedBox(width: 16),
                Text(
                  'Score: $score',
                  style: TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0D1117),
              Color(0xFF161B22),
            ],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: techWords.map((word) {
                  final found = foundWords.contains(word);
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: found 
                          ? Colors.green.withOpacity(0.3)
                          : Colors.grey[800],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: found ? Colors.green : Colors.grey[700]!,
                      ),
                    ),
                    child: Text(
                      word,
                      style: TextStyle(
                        color: found ? Colors.green : Colors.grey[400],
                        fontSize: 12,
                        decoration: found 
                            ? TextDecoration.lineThrough 
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 12,
                        crossAxisSpacing: 2,
                        mainAxisSpacing: 2,
                      ),
                      itemCount: 144,
                      itemBuilder: (context, index) {
                        int row = index ~/ 12;
                        int col = index % 12;
                        Position pos = Position(row, col);
                        bool selected = selectedCells.contains(pos);
                        
                        return GestureDetector(
                          onTap: () => _onCellTap(row, col),
                          child: Container(
                            decoration: BoxDecoration(
                              color: selected 
                                  ? Colors.green.withOpacity(0.5)
                                  : Colors.grey[850],
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: selected 
                                    ? Colors.green 
                                    : Colors.grey[700]!,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                grid[row][col],
                                style: TextStyle(
                                  color: selected 
                                      ? Colors.white 
                                      : Colors.grey[400],
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    selectedCells.clear();
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 14,
                  ),
                ),
                child: const Text('Clear Selection'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Position {
  final int row;
  final int col;

  Position(this.row, this.col);

  @override
  bool operator ==(Object other) =>
      other is Position && other.row == row && other.col == col;

  @override
  int get hashCode => row.hashCode ^ col.hashCode;
}

