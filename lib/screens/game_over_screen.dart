import 'dart:math';
import 'package:flutter/material.dart';
import '../game/game_logic.dart';
import '../widgets/game_button.dart';
import '../widgets/score_board.dart';
import 'game_screen.dart';
import 'menu_screen.dart';

class GameOverScreen extends StatefulWidget {
  final int score;
  final int highScore;
  final bool isNewRecord;

  const GameOverScreen({
    super.key,
    required this.score,
    required this.highScore,
    required this.isNewRecord,
  });

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen>
    with TickerProviderStateMixin {

  late AnimationController _fadeCtrl;
  late AnimationController _scaleCtrl;
  late AnimationController _ringCtrl;
  late AnimationController _shimmerCtrl;

  late Animation<double> _fade;
  late Animation<double> _scale;
  late Animation<double> _shimmer;

  // Cycle through all 4 colours on the broken ring
  int _brokenColorIndex = 0;

  @override
  void initState() {
    super.initState();

    _fadeCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 600))..forward();
    _scaleCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 700))..forward();
    _ringCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 1600))..repeat();
    _shimmerCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 1200))..repeat(reverse: true);

    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _scale = Tween(begin: 0.6, end: 1.0).animate(
        CurvedAnimation(parent: _scaleCtrl, curve: Curves.elasticOut));
    _shimmer = CurvedAnimation(parent: _shimmerCtrl, curve: Curves.easeInOut);

    // Cycle colour every 400ms
    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return false;
      setState(() => _brokenColorIndex = (_brokenColorIndex + 1) % 4);
      return mounted;
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _scaleCtrl.dispose();
    _ringCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050510),
      body: Stack(fit: StackFit.expand, children: [
        _buildBg(),
        FadeTransition(
          opacity: _fade,
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Broken ring visual
                ScaleTransition(
                  scale: _scale,
                  child: SizedBox(
                    width: 160, height: 160,
                    child: AnimatedBuilder(
                      animation: _ringCtrl,
                      builder: (_, __) => CustomPaint(
                        painter: _BrokenRingPainter(
                          rotation: _ringCtrl.value * pi * 2,
                          highlightColor: GameColors.get(_brokenColorIndex),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // GAME OVER text
                ScaleTransition(
                  scale: _scale,
                  child: Column(children: [
                    AnimatedBuilder(
                      animation: _shimmer,
                      builder: (_, __) => ShaderMask(
                        shaderCallback: (b) => LinearGradient(
                          colors: const [
                            Color(0xFFFF006E), Color(0xFFFF4D4D), Color(0xFFFF006E),
                          ],
                          stops: [0, _shimmer.value, 1],
                        ).createShader(b),
                        child: const Text('WRONG COLOR!',
                            style: TextStyle(color: Colors.white,
                                fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 4)),
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text('YOU DIDN\'T MATCH THE RING',
                        style: TextStyle(color: Colors.white30,
                            fontSize: 11, letterSpacing: 3)),

                    // New record badge
                    if (widget.isNewRecord) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [Color(0xFFFFD60A), Color(0xFFFF9500)]),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(
                              color: const Color(0xFFFFD60A).withOpacity(0.5),
                              blurRadius: 20)],
                        ),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.emoji_events_rounded, color: Colors.black, size: 18),
                          SizedBox(width: 6),
                          Text('NEW RECORD!',
                              style: TextStyle(color: Colors.black,
                                  fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 14)),
                        ]),
                      ),
                    ],
                  ]),
                ),

                const SizedBox(height: 36),

                ScaleTransition(
                  scale: _scale,
                  child: ScoreBoard(score: widget.score, highScore: widget.highScore),
                ),

                const SizedBox(height: 44),

                FadeTransition(
                  opacity: _fade,
                  child: Column(children: [
                    GameButton(
                      label: 'RETRY',
                      icon: Icons.replay_rounded,
                      color: GameColors.get(_brokenColorIndex),
                      width: 240, height: 60,
                      onTap: () => Navigator.of(context).pushReplacement(PageRouteBuilder(
                        pageBuilder: (_, __, ___) => const GameScreen(),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder: (_, anim, __, child) =>
                            FadeTransition(opacity: anim, child: child),
                      )),
                    ),
                    const SizedBox(height: 14),
                    GameButton(
                      label: 'HOME',
                      icon: Icons.home_rounded,
                      color: Colors.white.withOpacity(0.10),
                      textColor: Colors.white60,
                      width: 240, height: 52,
                      onTap: () => Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const MenuScreen()),
                        (r) => false,
                      ),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildBg() {
    return Stack(fit: StackFit.expand, children: [
      Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center, radius: 1.3,
            colors: [Color(0xFF200010), Color(0xFF050510)],
          ),
        ),
      ),
      CustomPaint(painter: _GameOverBgPainter()),
    ]);
  }
}

class _BrokenRingPainter extends CustomPainter {
  final double rotation;
  final Color highlightColor;
  _BrokenRingPainter({required this.rotation, required this.highlightColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const outerR = 68.0;
    const innerR = 46.0;
    const midR = (outerR + innerR) / 2;
    const thickness = outerR - innerR;
    const segCount = 4;
    const segAngle = pi * 2 / segCount;
    const gapAngle = 0.6;
    const solidSweep = segAngle - gapAngle;

    for (int i = 0; i < segCount; i++) {
      final color = i == 0 ? highlightColor : GameColors.get(i).withOpacity(0.25);
      final start = rotation + i * segAngle + gapAngle / 2;

      if (i == 0) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: midR),
          start, solidSweep, false,
          Paint()..color = color.withOpacity(0.4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = thickness + 14
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
      }
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: midR),
        start, solidSweep, false,
        Paint()..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..strokeCap = StrokeCap.round,
      );
    }

    // Cracked X in center
    const crossSize = 14.0;
    final crossPaint = Paint()
      ..color = const Color(0xFFFF006E).withOpacity(0.8)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(center.dx - crossSize, center.dy - crossSize),
        Offset(center.dx + crossSize, center.dy + crossSize), crossPaint);
    canvas.drawLine(Offset(center.dx + crossSize, center.dy - crossSize),
        Offset(center.dx - crossSize, center.dy + crossSize), crossPaint);
  }

  @override
  bool shouldRepaint(_BrokenRingPainter old) =>
      old.rotation != rotation || old.highlightColor != highlightColor;
}

class _GameOverBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFFF006E).withOpacity(0.025)..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 42)
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    for (double y = 0; y < size.height; y += 42)
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
  }
  @override bool shouldRepaint(_) => false;
}
