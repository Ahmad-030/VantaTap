import 'dart:math';
import 'package:flutter/material.dart';
import '../game/game_logic.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../widgets/music_toggle.dart';
import '../widgets/score_board.dart';
import '../widgets/game_button.dart';
import 'game_over_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin {
  final _logic = GameLogic();
  final _storage = StorageService();

  bool _initialized = false;
  bool _newRecord = false;
  bool _showTapHint = true;

  // Ball glow pulse
  late AnimationController _glowCtrl;
  late Animation<double> _glow;

  // Colour-change flash
  late AnimationController _flashCtrl;
  late Animation<double> _flash;

  // Combo pop
  late AnimationController _comboCtrl;
  late Animation<double> _comboScale;

  @override
  void initState() {
    super.initState();

    _glowCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
    _glow = Tween(begin: 0.7, end: 1.0).animate(
        CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));

    _flashCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
    _flash = Tween(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _flashCtrl, curve: Curves.easeOut));

    _comboCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _comboScale = Tween(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _comboCtrl, curve: Curves.elasticOut));

    _logic.addListener(_onGameUpdate);
  }

  Future<void> _ensureInit(Size size) async {
    if (_initialized) return;
    _initialized = true;
    final hs = await _storage.getHighScore();
    _logic.initGame(size.width, size.height, hs);
    _logic.startGame();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showTapHint = false);
    });
  }

  void _onGameUpdate() {
    if (!mounted) return;
    if (_logic.isGameOver) {
      _handleGameOver();
    } else {
      setState(() {});
    }
  }

  Future<void> _handleGameOver() async {
    final isNew = await _storage.saveHighScore(_logic.score);
    _newRecord = isNew;
    await Future.delayed(const Duration(milliseconds: 350));
    if (mounted) {
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => GameOverScreen(
          score: _logic.score,
          highScore: _logic.highScore,
          isNewRecord: _newRecord,
        ),
        transitionDuration: const Duration(milliseconds: 500),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ));
    }
  }

  void _onTap() {
    if (_logic.isPaused || _logic.isGameOver) return;
    _logic.onTap();
    _flashCtrl.forward(from: 0);
    if (_logic.showCombo) _comboCtrl.forward(from: 0);
  }

  @override
  void dispose() {
    _logic.removeListener(_onGameUpdate);
    _logic.dispose();
    _glowCtrl.dispose();
    _flashCtrl.dispose();
    _comboCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF050510),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _onTap(),
        child: Stack(
          children: [
            // ── Game Canvas ──────────────────────────
            FutureBuilder(
              future: _ensureInit(size),
              builder: (_, __) => AnimatedBuilder(
                animation: Listenable.merge([_glow, _flash]),
                builder: (_, __) => CustomPaint(
                  size: size,
                  painter: _GamePainter(
                    logic: _logic,
                    glowPulse: _glow.value,
                    flashOpacity: _flash.value,
                  ),
                ),
              ),
            ),

            // ── HUD ──────────────────────────────────
            if (_logic.isPlaying && !_logic.isPaused)
              _buildHUD(),

            // ── Colour hint strip at bottom ──────────
            if (_logic.isPlaying && !_logic.isPaused)
              _buildColorHint(),

            // ── Tap hint ─────────────────────────────
            if (_showTapHint && _logic.isPlaying)
              _buildTapHint(),

            // ── Combo pop ────────────────────────────
            if (_logic.showCombo && _logic.isPlaying)
              _buildComboLabel(),

            // ── Pause overlay ─────────────────────────
            if (_logic.isPaused)
              _buildPauseOverlay(),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  Widget _buildHUD() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            ScoreBoard(score: _logic.score, compact: true),
            Row(children: [
              MusicToggle(size: 38, key: ValueKey(AudioService().isMusicOn)),
              const SizedBox(width: 10),
              _pauseBtn(),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _pauseBtn() => GestureDetector(
    onTap: () { _logic.pauseGame(); setState(() {}); },
    child: Container(
      width: 38, height: 38,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.08),
        border: Border.all(color: Colors.white.withOpacity(0.18), width: 1),
      ),
      child: const Icon(Icons.pause_rounded, color: Colors.white60, size: 18),
    ),
  );

  // ── Colour cycling indicator at bottom ───────
  Widget _buildColorHint() {
    final currentColor = GameColors.get(_logic.ballColorIndex);
    final nextColor = GameColors.get((_logic.ballColorIndex + 1) % GameColors.colors.length);

    return Positioned(
      bottom: 28,
      left: 0, right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Current colour chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            decoration: BoxDecoration(
              color: currentColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: currentColor, width: 2),
              boxShadow: [BoxShadow(color: currentColor.withOpacity(0.4), blurRadius: 12)],
            ),
            child: Text(
              GameColors.name(_logic.ballColorIndex),
              style: TextStyle(color: currentColor, fontWeight: FontWeight.w900,
                  fontSize: 13, letterSpacing: 3),
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.chevron_right_rounded, color: Colors.white30, size: 20),
          const SizedBox(width: 6),
          // Next colour preview
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: nextColor.withOpacity(0.07),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: nextColor.withOpacity(0.5), width: 1.5),
            ),
            child: Text(
              GameColors.name((_logic.ballColorIndex + 1) % GameColors.colors.length),
              style: TextStyle(color: nextColor.withOpacity(0.7),
                  fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTapHint() {
    return Center(
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _showTapHint ? 0.9 : 0.0,
          duration: const Duration(milliseconds: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.touch_app_rounded, color: Colors.white54, size: 40),
              SizedBox(height: 8),
              Text('TAP TO CHANGE COLOR',
                  style: TextStyle(color: Colors.white54, letterSpacing: 3,
                      fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComboLabel() {
    return Positioned(
      top: MediaQuery.of(context).size.height * 0.18,
      left: 0, right: 0,
      child: ScaleTransition(
        scale: _comboScale,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  GameColors.get(_logic.ballColorIndex).withOpacity(0.2),
                  GameColors.get(_logic.ballColorIndex).withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: GameColors.get(_logic.ballColorIndex).withOpacity(0.6), width: 1.5),
            ),
            child: Text(
              'COMBO ×${_logic.combo}',
              style: TextStyle(
                color: GameColors.get(_logic.ballColorIndex),
                fontWeight: FontWeight.w900,
                fontSize: 16,
                letterSpacing: 3,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Pause Overlay ─────────────────────────────
  Widget _buildPauseOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.78),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 36),
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: const Color(0xFF0D0D2B),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
                color: GameColors.get(_logic.ballColorIndex).withOpacity(0.5), width: 1.5),
            boxShadow: [BoxShadow(
                color: GameColors.get(_logic.ballColorIndex).withOpacity(0.15),
                blurRadius: 40)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('PAUSED',
                  style: TextStyle(
                      color: GameColors.get(_logic.ballColorIndex),
                      fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 8)),
              const SizedBox(height: 6),
              Text('SCORE: ${_logic.score}',
                  style: const TextStyle(color: Colors.white38,
                      fontSize: 13, letterSpacing: 3)),
              const SizedBox(height: 24),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('MUSIC', style: TextStyle(color: Colors.white38,
                    fontSize: 11, letterSpacing: 3)),
                const SizedBox(width: 12),
                MusicToggle(size: 42, key: ValueKey(AudioService().isMusicOn)),
              ]),
              const SizedBox(height: 24),
              GameButton(label: 'RESUME', icon: Icons.play_arrow_rounded,
                  color: GameColors.get(_logic.ballColorIndex),
                  width: 200, onTap: () { _logic.resumeGame(); setState(() {}); }),
              const SizedBox(height: 12),
              GameButton(label: 'RESTART', icon: Icons.replay_rounded,
                  color: const Color(0xFFFF006E),
                  width: 200, onTap: () { _logic.restartGame(); setState(() {}); }),
              const SizedBox(height: 12),
              GameButton(label: 'HOME', icon: Icons.home_rounded,
                  color: Colors.white.withOpacity(0.12), textColor: Colors.white60,
                  width: 200, onTap: () { _logic.stopGame(); Navigator.of(context).pop(); }),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  PAINTER
// ─────────────────────────────────────────────
class _GamePainter extends CustomPainter {
  final GameLogic logic;
  final double glowPulse;
  final double flashOpacity;

  _GamePainter({
    required this.logic,
    required this.glowPulse,
    required this.flashOpacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size);
    _drawObstacles(canvas, size);
    _drawBall(canvas, size);
    _drawFlash(canvas, size);
    _drawFloorCeiling(canvas, size);
  }

  void _drawBackground(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF080818), Color(0xFF050510)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    // Subtle grid
    final gp = Paint()..color = const Color(0xFF00F5FF).withOpacity(0.03)..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 38) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gp);
    }
    for (double y = 0; y < size.height; y += 38) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gp);
    }
  }

  void _drawObstacles(Canvas canvas, Size size) {
    final cx = size.width / 2;
    for (final obs in logic.obstacles) {
      _drawRing(canvas, obs, cx);
    }
  }

  void _drawRing(Canvas canvas, Obstacle obs, double cx) {
    final center = Offset(cx, obs.y);
    final segAngle = (pi * 2) / obs.segments;
    final midR = (obs.outerRadius + obs.innerRadius) / 2;
    final thickness = obs.outerRadius - obs.innerRadius;

    for (int i = 0; i < obs.segments; i++) {
      final color = GameColors.get(obs.segmentColors[i]);
      final segStart = obs.rotation + i * segAngle;

      // Solid arc = segment minus the gap on both sides
      final solidStart = segStart + obs.gapAngle / 2;
      final solidSweep = segAngle - obs.gapAngle;

      if (solidSweep <= 0.05) continue;

      // Glow layer (slightly narrower than solid so gap stays clean)
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: midR),
        solidStart, solidSweep, false,
        Paint()
          ..color = color.withOpacity(0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness + 8
          ..strokeCap = StrokeCap.butt   // ← butt keeps gap edges sharp
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );

      // Solid arc — butt cap so ends are flat, gap stays open
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: midR),
        solidStart, solidSweep, false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..strokeCap = StrokeCap.butt,  // ← critical: no rounded ends
      );

      // Small colour dot at gap center so player knows which colour is there
      final gapMidAngle = segStart + segAngle / 2;
      final dotX = cx + cos(gapMidAngle) * midR;
      final dotY = obs.y + sin(gapMidAngle) * midR;
      canvas.drawCircle(
        Offset(dotX, dotY), 5,
        Paint()..color = color.withOpacity(0.6),
      );
    }
  }

  void _drawBall(Canvas canvas, Size size) {
    final ballColor = GameColors.get(logic.ballColorIndex);
    final ballGlow = GameColors.glow(logic.ballColorIndex);
    final center = Offset(logic.ballX, logic.ballY);
    final r = logic.ballRadius;

    // Outer glow
    canvas.drawCircle(center, r + 14 * glowPulse,
        Paint()..color = ballGlow.withOpacity(0.35 * glowPulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));

    // Mid glow
    canvas.drawCircle(center, r + 5,
        Paint()..color = ballColor.withOpacity(0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));

    // Ball body gradient
    canvas.drawCircle(center, r,
        Paint()..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [Colors.white, ballColor, ballColor.withOpacity(0.7)],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)));

    // Specular shine
    canvas.drawCircle(
      Offset(center.dx - r * 0.28, center.dy - r * 0.28),
      r * 0.28,
      Paint()..color = Colors.white.withOpacity(0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }

  void _drawFlash(Canvas canvas, Size size) {
    if (flashOpacity <= 0) return;
    final ballColor = GameColors.get(logic.ballColorIndex);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = ballColor.withOpacity(flashOpacity * 0.12),
    );
  }

  void _drawFloorCeiling(Canvas canvas, Size size) {
    final lp = Paint()
      ..color = const Color(0xFF00F5FF).withOpacity(0.25)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(0, 50), Offset(size.width, 50), lp);
    canvas.drawLine(
        Offset(0, size.height - 40), Offset(size.width, size.height - 40), lp);
  }

  @override
  bool shouldRepaint(_GamePainter old) => true;
}