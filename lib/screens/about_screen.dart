import 'dart:math';
import 'package:flutter/material.dart';
import '../game/game_logic.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});
  @override State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> with TickerProviderStateMixin {
  late AnimationController _ringCtrl;
  late AnimationController _ballCtrl;
  int _ballColorIndex = 0;

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 2500))..repeat();
    _ballCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 700))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) {
          setState(() => _ballColorIndex = (_ballColorIndex + 1) % 4);
          _ballCtrl.forward(from: 0);
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    _ballCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050510),
      body: Stack(fit: StackFit.expand, children: [
        _buildBg(),
        SafeArea(
          child: Column(children: [
            _buildAppBar(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(children: [
                  const SizedBox(height: 24),

                  // Animated ring logo
                  SizedBox(
                    width: 140, height: 140,
                    child: AnimatedBuilder(
                      animation: _ringCtrl,
                      builder: (_, __) => CustomPaint(
                        painter: _AboutRingPainter(
                          rotation: _ringCtrl.value * pi * 2,
                          ballColorIndex: _ballColorIndex,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  ShaderMask(
                    shaderCallback: (b) => LinearGradient(
                      colors: [GameColors.get(_ballColorIndex),
                        GameColors.get(_ballColorIndex + 1)],
                    ).createShader(b),
                    child: const Text('VANTA TAP',
                        style: TextStyle(color: Colors.white,
                            fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 8)),
                  ),
                  const SizedBox(height: 4),
                  const Text('COLOR SURVIVAL GAME',
                      style: TextStyle(color: Colors.white38,
                          fontSize: 10, letterSpacing: 5)),

                  const SizedBox(height: 28),

                  _card(
                    title: 'ABOUT THE GAME',
                    content: 'VantaTap is a fast-paced colour-matching survival game. '
                        'A glowing ball rises automatically through an endless void. '
                        'Rotating colour-segmented rings block your path — tap to cycle '
                        'the ball\'s colour and slip through the matching gap. React fast. '
                        'Stay alive.',
                    icon: Icons.gamepad_rounded,
                    color: const Color(0xFF00F5FF),
                  ),

                  const SizedBox(height: 14),

                  _card(
                    title: 'HOW TO PLAY',
                    content: '① The ball rises automatically upward.\n'
                        '② Coloured rotating rings descend toward you.\n'
                        '③ Each ring has coloured segments with a gap.\n'
                        '④ TAP to change the ball\'s colour.\n'
                        '⑤ Match ball colour → pass through the gap safely.\n'
                        '⑥ Wrong colour = instant game over!',
                    icon: Icons.touch_app_rounded,
                    color: const Color(0xFF7BFF00),
                  ),

                  const SizedBox(height: 14),

                  // Colour legend
                  _buildColorLegend(),

                  const SizedBox(height: 14),

                  _card(
                    title: 'DEVELOPER',
                    content: 'The X Organization LLC',
                    subContent: 'vicroybrianlloyd@gmail.com',
                    icon: Icons.code_rounded,
                    color: const Color(0xFFFF006E),
                  ),

                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withOpacity(0.07)),
                    ),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.info_outline, color: Colors.white24, size: 13),
                      SizedBox(width: 8),
                      Text('Version 1.0.0',
                          style: TextStyle(color: Colors.white24,
                              fontSize: 12, letterSpacing: 2)),
                    ]),
                  ),

                  const SizedBox(height: 32),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.06),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white60, size: 17),
          ),
        ),
        const SizedBox(width: 16),
        const Text('ABOUT', style: TextStyle(color: Colors.white,
            fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 6)),
      ]),
    );
  }

  Widget _buildColorLegend() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.palette_rounded, color: Colors.white38, size: 15),
          SizedBox(width: 8),
          Text('THE 4 COLOURS', style: TextStyle(color: Colors.white38,
              fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 3)),
        ]),
        const SizedBox(height: 14),
        ...List.generate(GameColors.colors.length, (i) {
          final color = GameColors.get(i);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Container(
                width: 26, height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: [BoxShadow(color: GameColors.glow(i), blurRadius: 8)],
                ),
              ),
              const SizedBox(width: 14),
              Text(GameColors.name(i),
                  style: TextStyle(color: color,
                      fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 14)),
              const Spacer(),
              Text('TAP ${i + 1}×',
                  style: const TextStyle(color: Colors.white24,
                      fontSize: 11, letterSpacing: 1)),
            ]),
          );
        }),
      ]),
    );
  }

  Widget _card({
    required String title,
    required String content,
    String? subContent,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.22), width: 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 9),
          Text(title, style: TextStyle(color: color, fontSize: 11,
              fontWeight: FontWeight.w800, letterSpacing: 3)),
        ]),
        const SizedBox(height: 12),
        Text(content, style: const TextStyle(color: Colors.white60,
            fontSize: 14, height: 1.65, letterSpacing: 0.2)),
        if (subContent != null) ...[
          const SizedBox(height: 6),
          Text(subContent, style: TextStyle(color: color.withOpacity(0.65),
              fontSize: 13, letterSpacing: 0.3)),
        ],
      ]),
    );
  }

  Widget _buildBg() {
    return Stack(fit: StackFit.expand, children: [
      Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF080820), Color(0xFF050510)],
          ),
        ),
      ),
      CustomPaint(painter: _AboutBgPainter()),
    ]);
  }
}

class _AboutRingPainter extends CustomPainter {
  final double rotation;
  final int ballColorIndex;
  _AboutRingPainter({required this.rotation, required this.ballColorIndex});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const outerR = 60.0;
    const innerR = 40.0;
    const midR = (outerR + innerR) / 2;
    const thickness = outerR - innerR;
    const segCount = 4;
    const segAngle = pi * 2 / segCount;
    const gapAngle = 0.55;
    const solidSweep = segAngle - gapAngle;

    for (int i = 0; i < segCount; i++) {
      final color = GameColors.get(i);
      final start = rotation + i * segAngle + gapAngle / 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: midR),
        start, solidSweep, false,
        Paint()..color = color.withOpacity(0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness + 10
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: midR),
        start, solidSweep, false,
        Paint()..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..strokeCap = StrokeCap.round,
      );
    }
    final bc = GameColors.get(ballColorIndex);
    canvas.drawCircle(center, 18,
        Paint()..color = bc.withOpacity(0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
    canvas.drawCircle(center, 18,
        Paint()..shader = RadialGradient(
            colors: [Colors.white, bc]).createShader(
            Rect.fromCircle(center: center, radius: 18)));
  }

  @override
  bool shouldRepaint(_AboutRingPainter old) =>
      old.rotation != rotation || old.ballColorIndex != ballColorIndex;
}

class _AboutBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF7B2FFF).withOpacity(0.03)..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 42)
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    for (double y = 0; y < size.height; y += 42)
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
  }
  @override bool shouldRepaint(_) => false;
}
