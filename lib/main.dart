import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const DailySparkApp());
}

class DailySparkApp extends StatelessWidget {
  const DailySparkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Daily Spark',
      theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Poppins'),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int ritualsDone = 0;
  int totalRituals = 0;
  int bestStreak = 0;
  int streak = 0;
  DateTime? lastCompletionDate;

  Map<String, bool> ritualsCompleted = {
    "calm": false,
    "hydrate": false,
    "gratitude": false,
  };

  List<bool> weeklyProgress = [false, false, false, false, false, false, false];

  late AnimationController treeController;
  late AnimationController introController;
  late AnimationController fireController;
  late AnimationController _treeGlowController;

  bool _showConfetti = false;

  @override
  void initState() {
    super.initState();

    treeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    fireController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _treeGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    introController.forward();

    _loadProgress();

    // Démarrage de l'animation du feu après que le widget soit monté
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) fireController.repeat(reverse: true);
    });
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      streak = prefs.getInt('streak') ?? 0;
      bestStreak = prefs.getInt('bestStreak') ?? 0;
      totalRituals = prefs.getInt('totalRituals') ?? 0;

      final dateString = prefs.getString('lastCompletionDate');
      if (dateString != null) {
        lastCompletionDate = DateTime.tryParse(dateString);
      }
    });
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('streak', streak);
    await prefs.setInt('bestStreak', bestStreak);
    await prefs.setInt('totalRituals', totalRituals);
    if (lastCompletionDate != null) {
      await prefs.setString(
        'lastCompletionDate',
        lastCompletionDate!.toIso8601String(),
      );
    }
  }

  void _updateStreak() {
    final today = DateTime.now();
    if (lastCompletionDate == null) {
      streak = 1;
    } else {
      final diff = today.difference(lastCompletionDate!).inDays;
      if (diff == 1) {
        streak++;
      } else if (diff > 1) {
        streak = 1;
      }
    }

    if (streak > bestStreak) bestStreak = streak;
    lastCompletionDate = today;
    _saveProgress();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.black87,
        content: Text(
          '🔥 Bravo ! $streak jour${streak > 1 ? "s" : ""} d\'affilée !',
          textAlign: TextAlign.center,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void completeRitual(String ritualKey) {
    if (ritualsCompleted[ritualKey] == true) return;

    setState(() {
      ritualsCompleted[ritualKey] = true;
      ritualsDone = ritualsCompleted.values.where((v) => v).length;
      totalRituals++;

      if (ritualsDone == 3) {
        int todayIndex = DateTime.now().weekday - 1;
        weeklyProgress[todayIndex] = true;
        _updateStreak();

        // 🎊 Confettis et glow arbre
        _showConfetti = true;
        _treeGlowController.forward(from: 0);
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) setState(() => _showConfetti = false);
        });
      }

      _saveProgress();
    });

    treeController.forward(from: 0);
  }

  @override
  void dispose() {
    treeController.dispose();
    introController.dispose();
    fireController.dispose();
    _treeGlowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orangeAccent,
        child: const Icon(Icons.bar_chart_rounded, color: Colors.white),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => StatsScreen(
                streak: streak,
                bestStreak: bestStreak,
                totalRituals: totalRituals,
                weeklyProgress: weeklyProgress,
              ),
            ),
          );
        },
      ),
      body: AnimatedBackground(
        child: Stack(
          alignment: Alignment.center,
          children: [
            SafeArea(
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: introController,
                  curve: Curves.easeIn,
                ),
                child: SlideTransition(
                  position:
                      Tween<Offset>(
                        begin: const Offset(0, 0.2),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: introController,
                          curve: Curves.easeOut,
                        ),
                      ),
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // 🔥 Streak
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                height: 100,
                                child: Lottie.asset(
                                  "assets/lottie/fire.json",
                                  controller: fireController,
                                  repeat: true,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  "Streak actuel : $streak 🔥",
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orangeAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // 🌳 Arbre avec glow
                          ScaleTransition(
                            scale: Tween(begin: 1.0, end: 1.08).animate(
                              CurvedAnimation(
                                parent: _treeGlowController,
                                curve: Curves.easeOutBack,
                              ),
                            ),
                            child: getAnimatedTree(
                              ritualsDone,
                              weeklyProgress,
                              treeController,
                            ),
                          ),

                          const SizedBox(height: 20),
                          Text(
                            "Rituels complétés : ${ritualsDone > 3 ? 3 : ritualsDone} / 3",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(7, (index) {
                              final isDone = weeklyProgress[index];
                              final dayLabel = [
                                "L",
                                "M",
                                "M",
                                "J",
                                "V",
                                "S",
                                "D",
                              ][index];
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 400),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isDone
                                        ? Colors.greenAccent
                                        : Colors.white24,
                                  ),
                                  child: Text(
                                    dayLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 30),

                          // 🔹 Boutons rituels
                          RitualButton(
                            label: "1 Minute Calm",
                            icon: Icons.self_improvement,
                            color: Colors.tealAccent,
                            isCompleted: ritualsCompleted["calm"]!,
                            onTap: () {
                              completeRitual("calm");
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const CalmScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          RitualButton(
                            label: "Hydrate Me",
                            icon: Icons.water_drop,
                            color: Colors.blueAccent,
                            isCompleted: ritualsCompleted["hydrate"]!,
                            onTap: () {
                              completeRitual("hydrate");
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const HydrateScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          RitualButton(
                            label: "Gratitude Ping",
                            icon: Icons.favorite,
                            color: Colors.pinkAccent,
                            isCompleted: ritualsCompleted["gratitude"]!,
                            onTap: () {
                              completeRitual("gratitude");
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const GratitudeScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // 🎉 Confettis
            if (_showConfetti) const ConfettiOverlay(play: true),
          ],
        ),
      ),
    );
  }
}

class RitualButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool isCompleted;

  const RitualButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.isCompleted,
    super.key,
  });

  @override
  State<RitualButton> createState() => _RitualButtonState();
}

class _RitualButtonState extends State<RitualButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _glowAnimation = Tween<double>(
      begin: 0,
      end: 12,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  void _onTapDown(TapDownDetails details) {
    _controller.forward();
  }

  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    if (widget.isCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.black87,
          content: Text(
            "Rituel déjà complété aujourd’hui ✅",
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      widget.onTap();
    }
  }

  void _onTapCancel() => _controller.reverse();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color effectiveColor = widget.isCompleted
        ? Colors.grey
        : widget.color;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: widget.isCompleted ? 0.7 : 1,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [effectiveColor.withOpacity(0.8), effectiveColor],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: effectiveColor.withOpacity(0.6),
                      blurRadius: _glowAnimation.value,
                      spreadRadius: _glowAnimation.value / 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, size: 28, color: Colors.white),
                    const SizedBox(width: 10),
                    Text(
                      widget.label,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    if (widget.isCompleted) ...[
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.check_circle,
                        color: Colors.white,
                        size: 22,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

Widget getAnimatedTree(
  int ritualsDone,
  List<bool> weeklyProgress,
  AnimationController controller,
) {
  int completedDays = weeklyProgress.where((done) => done).length;
  double weekProgress = completedDays / 7;

  String assetPath;
  if (weekProgress < 0.25) {
    assetPath = "assets/lottie/seed.json";
  } else if (weekProgress < 0.5) {
    assetPath = "assets/lottie/sprout.json";
  } else if (weekProgress < 0.75) {
    assetPath = "assets/lottie/flowers.json";
  } else {
    assetPath = "assets/lottie/tree.json";
  }

  return ScaleTransition(
    scale: Tween(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOutBack)),
    child: Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(0.4),
            blurRadius: 12,
            spreadRadius: 3,
          ),
        ],
      ),
      child: SizedBox(
        height: 200,
        child: Lottie.asset(assetPath, key: ValueKey(assetPath)),
      ),
    ),
  );
}

class AnimatedBackground extends StatefulWidget {
  final Widget child;
  const AnimatedBackground({required this.child, super.key});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Color?> color1;
  late Animation<Color?> color2;
  List<Particle> particles = [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    color1 = ColorTween(
      begin: Colors.teal,
      end: Colors.blueAccent,
    ).animate(_controller);
    color2 = ColorTween(
      begin: Colors.pinkAccent,
      end: Colors.purpleAccent,
    ).animate(_controller);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final size = MediaQuery.of(context).size;
      for (int i = 0; i < 60; i++) {
        particles.add(
          Particle(
            position: Offset(size.width * (i / 60), size.height * (i / 60)),
            radius: 1 + (i % 3).toDouble(),
            speed: 0.1 + (i % 3) * 0.1,
            color: Colors.white.withOpacity(0.1 + (i % 3) * 0.1),
          ),
        );
      }
      _updateParticles();
    });
  }

  void _updateParticles() {
    if (!mounted) return;

    final size = MediaQuery.of(context).size;
    for (var p in particles) {
      double newY = p.position.dy - p.speed;
      if (newY < 0) newY = size.height;
      p.position = Offset(p.position.dx, newY);
    }

    if (!mounted) return;
    setState(() {});

    if (mounted) {
      Future.delayed(const Duration(milliseconds: 50), _updateParticles);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    color1.value ?? Colors.teal,
                    color2.value ?? Colors.purpleAccent,
                  ],
                ),
              ),
            ),
            CustomPaint(
              size: Size.infinite,
              painter: ParticlePainter(particles),
            ),
            widget.child,
          ],
        );
      },
    );
  }
}

class Particle {
  Offset position;
  double radius;
  double speed;
  Color color;
  Particle({
    required this.position,
    required this.radius,
    required this.speed,
    required this.color,
  });
}

class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  ParticlePainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var p in particles) {
      paint.color = p.color;
      canvas.drawCircle(p.position, p.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class StatsScreen extends StatelessWidget {
  final int streak;
  final int bestStreak;
  final int totalRituals;
  final List<bool> weeklyProgress;

  const StatsScreen({
    super.key,
    required this.streak,
    required this.bestStreak,
    required this.totalRituals,
    required this.weeklyProgress,
  });

  @override
  Widget build(BuildContext context) {
    int daysCompleted = weeklyProgress.where((e) => e).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text("📊 Tes Statistiques"),
        backgroundColor: Colors.black87,
      ),
      body: AnimatedBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                StatCard(
                  icon: Icons.local_fire_department,
                  color: Colors.orangeAccent,
                  title: "Streak actuel",
                  value: "$streak jours",
                ),
                const SizedBox(height: 16),
                StatCard(
                  icon: Icons.star,
                  color: Colors.yellowAccent,
                  title: "Meilleur streak",
                  value: "$bestStreak jours",
                ),
                const SizedBox(height: 16),
                StatCard(
                  icon: Icons.task_alt,
                  color: Colors.greenAccent,
                  title: "Total de rituels",
                  value: "$totalRituals",
                ),
                const SizedBox(height: 16),
                StatCard(
                  icon: Icons.calendar_today,
                  color: Colors.blueAccent,
                  title: "Jours réussis",
                  value: "$daysCompleted / 7",
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;

  const StatCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutBack,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4), width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ScreenWrapper extends StatelessWidget {
  final String title;
  final Widget child;
  const ScreenWrapper({required this.title, required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title), backgroundColor: Colors.black54),
      body: AnimatedBackground(child: child),
    );
  }
}

class CalmScreen extends StatelessWidget {
  const CalmScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ScreenWrapper(
      title: "1 Minute Calm",
      child: Center(
        child: Text(
          "Respire profondément 🌿",
          style: TextStyle(fontSize: 22, color: Colors.white),
        ),
      ),
    );
  }
}

class HydrateScreen extends StatelessWidget {
  const HydrateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ScreenWrapper(
      title: "Hydrate Me",
      child: Center(
        child: Text(
          "Hydrate-toi 💧",
          style: TextStyle(fontSize: 22, color: Colors.white),
        ),
      ),
    );
  }
}

class GratitudeScreen extends StatelessWidget {
  const GratitudeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ScreenWrapper(
      title: "Gratitude Ping",
      child: Center(
        child: Text(
          "Écris tes gratitudes ✨",
          style: TextStyle(fontSize: 22, color: Colors.white),
        ),
      ),
    );
  }
}

class ConfettiOverlay extends StatefulWidget {
  final bool play;
  const ConfettiOverlay({required this.play, super.key});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay> {
  late ConfettiController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ConfettiController(duration: const Duration(seconds: 2));
    if (widget.play) _controller.play();
  }

  @override
  void didUpdateWidget(covariant ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.play && _controller.state != ConfettiControllerState.playing) {
      _controller.play();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConfettiWidget(
      confettiController: _controller,
      blastDirectionality: BlastDirectionality.explosive,
      maxBlastForce: 20,
      minBlastForce: 5,
      emissionFrequency: 0.05,
      numberOfParticles: 30,
      gravity: 0.3,
      colors: const [
        Colors.red,
        Colors.green,
        Colors.blue,
        Colors.yellow,
        Colors.pink,
        Colors.orange,
      ],
      shouldLoop: false,
      particleDrag: 0.05,
    );
  }
}
