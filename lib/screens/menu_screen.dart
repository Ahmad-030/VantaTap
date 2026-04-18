import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game/game_logic.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../widgets/music_toggle.dart';
import '../widgets/game_button.dart';
import 'game_screen.dart';
import 'about_screen.dart';
import 'privacy_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});
  @override State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> with TickerProviderStateMixin {
  final _storage = StorageService();
  int _highScore = 0;
  bool _exitWarning = false;
  Timer? _exitTimer;

  // Ring demo animation
  late AnimationController _ringCtrl;
  late AnimationController _ballCtrl;
  int _ballColorIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadHS();

    _ringCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 3000))..repeat();

    _ballCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 600))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) {
          setState(() => _ballColorIndex = (_ballColorIndex + 1) % 4);
          _ballCtrl.forward(from: 0);
        }
      })
      ..forward();
  }

  Future<void> _loadHS() async {
    final hs = await _storage.getHighScore();
    if (mounted) setState(() => _highScore = hs);
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    _ballCtrl.dispose();
    _exitTimer?.cancel();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (_exitWarning) { SystemNavigator.pop(); return true; }
    setState(() => _exitWarning = true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Press back again to exit',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF00F5FF), fontWeight: FontWeight.w700, letterSpacing: 1)),
      backgroundColor: const Color(0xFF0D0D2B),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF00F5FF), width: 1)),
      duration: const Duration(seconds: 2),
      margin: const EdgeInsets.symmetric(horizontal: 60, vertical: 24),
    ));
    _exitTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _exitWarning = false);
    });
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: const Color(0xFF050510),
        body: Stack(fit: StackFit.expand, children: [
          _buildBg(),
          SafeArea(
            child: Column(children: [
              _buildTopBar(),
              const Spacer(),
              _buildHero(),
              const Spacer(),
              _buildButtons(),
              const SizedBox(height: 36),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _buildBg() {
    return Stack(fit: StackFit.expand, children: [
      Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF080818), Color(0xFF050510), Color(0xFF080818)],
          ),
        ),
      ),
      CustomPaint(painter: _MenuBgPainter()),
      // Colour corner glows
      Positioned(top: -80, left: -60,
        child: _glowOrb(260, GameColors.get(0).withOpacity(0.08))),
      Positioned(bottom: -60, right: -60,
        child: _glowOrb(220, GameColors.get(1).withOpacity(0.07))),
      Positioned(top: 200, right: -80,
        child: _glowOrb(180, GameColors.get(2).withOpacity(0.05))),
    ]);
  }

  Widget _glowOrb(double s, Color c) => Container(width: s, height: s,
      decoration: BoxDecoration(shape: BoxShape.circle,
          gradient: RadialGradient(colors: [c, Colors.transparent])));

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        // High score
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFFFD60A).withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFD60A).withOpacity(0.35)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD60A), size: 16),
            const SizedBox(width: 6),
            Text('$_highScore',
              style: const TextStyle(color: Color(0xFFFFD60A),
                  fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
          ]),
        ),
        MusicToggle(key: ValueKey(AudioService().isMusicOn)),
      ]),
    );
  }

  Widget _buildHero() {
    return Column(children: [
      // Spinning colour-ring demo
      SizedBox(
        width: 200, height: 200,
        child: AnimatedBuilder(
          animation: _ringCtrl,
          builder: (_, __) => CustomPaint(
            painter: _MenuRingPainter(
              rotation: _ringCtrl.value * pi * 2,
              ballColorIndex: _ballColorIndex,
            ),
          ),
        ),
      ),
      const SizedBox(height: 30),

      // Game title
      ShaderMask(
        shaderCallback: (b) => LinearGradient(
          colors: [GameColors.get(_ballColorIndex), GameColors.get(_ballColorIndex + 1)],
        ).createShader(b),
        child: const Text('VANTA TAP',
            style: TextStyle(color: Colors.white, fontSize: 42,
                fontWeight: FontWeight.w900, letterSpacing: 10)),
      ),
      const SizedBox(height: 6),
      const Text('COLOR SURVIVAL GAME',
          style: TextStyle(color: Colors.white38, fontSize: 11,
              letterSpacing: 5, fontWeight: FontWeight.w500)),

      const SizedBox(height: 20),

      // Colour key
      _buildColorKey(),
    ]);
  }

  Widget _buildColorKey() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(GameColors.colors.length, (i) {
        final isActive = i == _ballColorIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 5),
          width: isActive ? 36 : 10,
          height: 10,
          decoration: BoxDecoration(
            color: isActive ? GameColors.get(i) : GameColors.get(i).withOpacity(0.3),
            borderRadius: BorderRadius.circular(5),
            boxShadow: isActive ? [BoxShadow(
                color: GameColors.glow(i), blurRadius: 10)] : [],
          ),
        );
      }),
    );
  }

  Widget _buildButtons() {
    return Column(children: [
      GameButton(
        label: 'PLAY',
        icon: Icons.play_arrow_rounded,
        color: GameColors.get(_ballColorIndex),
        width: 240, height: 60,
        onTap: () => Navigator.of(context).push(PageRouteBuilder(
          pageBuilder: (_, __, ___) => const GameScreen(),
          transitionDuration: const Duration(milliseconds: 400),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        )).then((_) => _loadHS()),
      ),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _smallBtn('ABOUT', Icons.info_outline_rounded, const Color(0xFF7BFF00),
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()))),
        const SizedBox(width: 12),
        _smallBtn('PRIVACY', Icons.lock_outline_rounded, const Color(0xFF7B2FFF),
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen()))),
      ]),
    ]);
  }

  Widget _smallBtn(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.4), width: 1.2),
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color, fontSize: 12,
              fontWeight: FontWeight.w700, letterSpacing: 1.5)),
        ]),
      ),
    );
  }
}

// ── Painters ─────────────────────────────────────────────────────────────────
class _MenuRingPainter extends CustomPainter {
  final double rotation;
  final int ballColorIndex;
  _MenuRingPainter({required this.rotation, required this.ballColorIndex});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final center = Offset(cx, cy);
    const outerR = 88.0;
    const innerR = 60.0;
    const midR = (outerR + innerR) / 2;
    const thickness = outerR - innerR;
    const segCount = 4;
    const segAngle = pi * 2 / segCount;
    const gapAngle = 0.58;
    const solidSweep = segAngle - gapAngle;

    for (int i = 0; i < segCount; i++) {
      final color = GameColors.get(i);
      final start = rotation + i * segAngle + gapAngle / 2;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: midR),
        start, solidSweep, false,
        Paint()..color = color.withOpacity(0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness + 14
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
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

    // Ball
    final ballColor = GameColors.get(ballColorIndex);
    canvas.drawCircle(center, 26,
        Paint()..color = ballColor.withOpacity(0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
    canvas.drawCircle(center, 26,
        Paint()..shader = RadialGradient(
          colors: [Colors.white, ballColor],
        ).createShader(Rect.fromCircle(center: center, radius: 26)));
    canvas.drawCircle(
      Offset(cx - 8, cy - 8), 8,
      Paint()..color = Colors.white.withOpacity(0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  @override
  bool shouldRepaint(_MenuRingPainter old) =>
      old.rotation != rotation || old.ballColorIndex != ballColorIndex;
}

class _MenuBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF00F5FF).withOpacity(0.028)..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 42)
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    for (double y = 0; y < size.height; y += 42)
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
  }
  @override bool shouldRepaint(_) => false;
}
