import 'dart:math';
import 'package:flutter/material.dart';
import '../game/game_logic.dart';
import '../services/audio_service.dart';
import 'menu_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  late AnimationController _ringCtrl;   // ring spin
  late AnimationController _fadeCtrl;   // overall fade-in
  late AnimationController _logoCtrl;   // logo scale
  late AnimationController _ballCtrl;   // ball colour cycle

  late Animation<double> _fade;
  late Animation<double> _logoScale;

  int _ballColorIndex = 0;

  @override
  void initState() {
    super.initState();

    _ringCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 2000))..repeat();

    _fadeCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 800));
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);

    _logoCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 1000));
    _logoScale = Tween(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));

    _ballCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 420))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) {
          setState(() {
            _ballColorIndex = (_ballColorIndex + 1) % GameColors.colors.length;
          });
          _ballCtrl.forward(from: 0);
        }
      });

    _init();
  }

  Future<void> _init() async {
    await AudioService().init();
    _fadeCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 200));
    _logoCtrl.forward();
    _ballCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 2800));
    if (mounted) {
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => const MenuScreen(),
        transitionDuration: const Duration(milliseconds: 600),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ));
    }
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    _fadeCtrl.dispose();
    _logoCtrl.dispose();
    _ballCtrl.dispose();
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(scale: _logoScale, child: _buildLogo()),
              const SizedBox(height: 36),
              ScaleTransition(
                scale: _logoScale,
                child: Column(children: [
                  ShaderMask(
                    shaderCallback: (b) => LinearGradient(
                      colors: [
                        GameColors.get(_ballColorIndex),
                        GameColors.get(_ballColorIndex + 1),
                      ],
                    ).createShader(b),
                    child: const Text('VANTA TAP',
                        style: TextStyle(
                          color: Colors.white, fontSize: 44,
                          fontWeight: FontWeight.w900, letterSpacing: 10,
                        )),
                  ),
                  const SizedBox(height: 6),
                  const Text('COLOR SURVIVAL',
                      style: TextStyle(
                        color: Colors.white38, fontSize: 12,
                        letterSpacing: 6, fontWeight: FontWeight.w500,
                      )),
                ]),
              ),
              const SizedBox(height: 56),
              _buildDots(),
            ],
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
            center: Alignment(0, -0.2), radius: 1.1,
            colors: [Color(0xFF0D0D2B), Color(0xFF050510)],
          ),
        ),
      ),
      CustomPaint(painter: _SplashGridPainter()),
      Positioned(top: -100, left: -80,
        child: _glowOrb(280, GameColors.get(0).withOpacity(0.12))),
      Positioned(bottom: -80, right: -60,
        child: _glowOrb(240, GameColors.get(1).withOpacity(0.10))),
    ]);
  }

  Widget _glowOrb(double size, Color color) {
    return Container(width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    );
  }

  Widget _buildLogo() {
    return SizedBox(width: 180, height: 180,
      child: AnimatedBuilder(
        animation: _ringCtrl,
        builder: (_, __) {
          return CustomPaint(painter: _LogoPainter(
            rotation: _ringCtrl.value * pi * 2,
            ballColorIndex: _ballColorIndex,
          ));
        },
      ),
    );
  }

  Widget _buildDots() {
    return AnimatedBuilder(
      animation: _ringCtrl,
      builder: (_, __) {
        final dots = (_ringCtrl.value * 4).floor() % 4;
        return Text('•' * dots + '  ' * (3 - dots),
            style: TextStyle(
              color: GameColors.get(_ballColorIndex).withOpacity(0.7),
              fontSize: 20, letterSpacing: 8,
            ));
      },
    );
  }
}

// Draws 4-colour spinning ring + centre ball
class _LogoPainter extends CustomPainter {
  final double rotation;
  final int ballColorIndex;
  _LogoPainter({required this.rotation, required this.ballColorIndex});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final center = Offset(cx, cy);
    const outerR = 78.0;
    const innerR = 52.0;
    const midR = (outerR + innerR) / 2;
    const thickness = outerR - innerR;
    const segCount = 4;
    const segAngle = pi * 2 / segCount;
    const gapAngle = 0.52;
    const solidSweep = segAngle - gapAngle;

    for (int i = 0; i < segCount; i++) {
      final color = GameColors.get(i);
      final start = rotation + i * segAngle + gapAngle / 2;

      // Glow
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: midR),
        start, solidSweep, false,
        Paint()..color = color.withOpacity(0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness + 12
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      // Solid
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: midR),
        start, solidSweep, false,
        Paint()..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..strokeCap = StrokeCap.round,
      );
    }

    // Centre ball
    final ballColor = GameColors.get(ballColorIndex);
    canvas.drawCircle(center, 22,
        Paint()..color = ballColor.withOpacity(0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    canvas.drawCircle(center, 22,
        Paint()..shader = RadialGradient(
          colors: [Colors.white, ballColor],
        ).createShader(Rect.fromCircle(center: center, radius: 22)));
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.rotation != rotation || old.ballColorIndex != ballColorIndex;
}

class _SplashGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF00F5FF).withOpacity(0.03)..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 40)
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    for (double y = 0; y < size.height; y += 40)
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
  }
  @override bool shouldRepaint(_) => false;
}
