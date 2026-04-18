import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

// ─────────────────────────────────────────────
//  GAME COLORS  (4 distinct neon colours)
// ─────────────────────────────────────────────
class GameColors {
  static const List<Color> colors = [
    Color(0xFF00F5FF), // Cyan
    Color(0xFFFF006E), // Pink
    Color(0xFF7BFF00), // Lime
    Color(0xFFFFD60A), // Gold
  ];

  static const List<String> names = ['CYAN', 'PINK', 'LIME', 'GOLD'];

  static const List<Color> glows = [
    Color(0x8800F5FF),
    Color(0x88FF006E),
    Color(0x887BFF00),
    Color(0x88FFD60A),
  ];

  static Color get(int index) => colors[index % colors.length];
  static Color glow(int index) => glows[index % colors.length];
  static String name(int index) => names[index % names.length];
}

// ─────────────────────────────────────────────
//  OBSTACLE  – rotating coloured ring
// ─────────────────────────────────────────────
class Obstacle {
  double y;
  double speed;
  late double rotation;
  double rotationSpeed;
  int segments;
  late List<int> segmentColors;

  /// Angular width of each gap (one gap per segment, centered in it)
  /// Larger value = more visible gap. ~80 degrees per gap.
  final double gapAngle = 1.40;

  double outerRadius;
  double innerRadius;
  bool passed = false;
  final int id;

  Obstacle({
    required this.y,
    required this.speed,
    required this.rotationSpeed,
    required this.segments,
    required this.outerRadius,
    required this.innerRadius,
    required this.id,
  }) {
    final rng = Random();
    final available = List.generate(GameColors.colors.length, (i) => i)..shuffle(rng);
    segmentColors = List.generate(segments, (i) => available[i % available.length]);
    rotation = rng.nextDouble() * pi * 2;
    if (rng.nextBool()) rotationSpeed = -rotationSpeed;
  }

  /// Returns true if the ball collides with the solid ring body
  bool collidesWithBall({
    required double ballX,
    required double ballY,
    required double centerX,
    required double ballRadius,
    required int ballColorIndex,
  }) {
    final dx = ballX - centerX;
    final dy = ballY - y;
    final dist = sqrt(dx * dx + dy * dy);

    // Not touching the ring band at all
    if (dist < innerRadius - ballRadius || dist > outerRadius + ballRadius) {
      return false;
    }

    // Ball overlaps the ring band – find its angle
    final double raw = atan2(dy, dx);
    final double angleToBall = ((raw % (pi * 2)) + pi * 2) % (pi * 2);

    final double segAngle = (pi * 2) / segments;

    for (int i = 0; i < segments; i++) {
      final double segStart = ((rotation + i * segAngle) % (pi * 2) + pi * 2) % (pi * 2);
      // Gap is centered in each segment — must match gapAngle exactly
      final double gapMid = segStart + segAngle / 2;
      final double gs = ((gapMid - gapAngle / 2) % (pi * 2) + pi * 2) % (pi * 2);
      final double ge = ((gapMid + gapAngle / 2) % (pi * 2) + pi * 2) % (pi * 2);

      bool inGap;
      if (gs <= ge) {
        inGap = angleToBall >= gs && angleToBall <= ge;
      } else {
        inGap = angleToBall >= gs || angleToBall <= ge;
      }

      if (inGap) {
        // Inside a gap – safe only if colour matches
        return segmentColors[i] != ballColorIndex;
      }
    }
    // Solid ring segment – always collision
    return true;
  }

  void update() {
    y -= speed;
    rotation = (rotation + rotationSpeed) % (pi * 2);
  }
}

// ─────────────────────────────────────────────
//  GAME LOGIC
// ─────────────────────────────────────────────
class GameLogic extends ChangeNotifier {
  double screenWidth = 0;
  double screenHeight = 0;

  // Ball – always horizontally centred
  double get ballX => screenWidth / 2;
  double ballY = 0;
  double ballVelocityY = 0;
  final double ballRadius = 22;
  int ballColorIndex = 0;

  // Physics – gentle floaty feel
  final double gravity = 0.18;
  final double riseForce = -0.18; // net: nearly neutral
  // Tap gives upward burst
  final double tapImpulse = -5.0;

  // State
  bool isPlaying = false;
  bool isGameOver = false;
  bool isPaused = false;
  int score = 0;
  int highScore = 0;

  // Combo
  int combo = 0;
  bool showCombo = false;

  // Obstacles
  final List<Obstacle> obstacles = [];
  int _nextId = 0;
  double _spawnTimer = 0;
  double _spawnInterval = 140;
  final Random _rng = Random();

  // Loop
  Timer? _gameTimer;

  // ── Difficulty ────────────────────────────────
  double get _obstacleSpeed => 1.6 + (score * 0.07).clamp(0.0, 5.0);
  double get _rotSpeed => 0.010 + (score * 0.0006).clamp(0.0, 0.032);
  int get _segCount {
    if (score < 4) return 2;
    if (score < 10) return _rng.nextBool() ? 2 : 3;
    if (score < 20) return 2 + _rng.nextInt(2);
    return 2 + _rng.nextInt(3);
  }

  // ─────────────────────────────────────────────
  void initGame(double w, double h, int savedHighScore) {
    screenWidth = w;
    screenHeight = h;
    highScore = savedHighScore;
    _reset();
  }

  void _reset() {
    ballY = screenHeight * 0.72;
    ballVelocityY = 0;
    ballColorIndex = 0;
    obstacles.clear();
    score = 0;
    combo = 0;
    showCombo = false;
    _spawnTimer = 60; // first obstacle arrives quickly
    _spawnInterval = 140;
    isGameOver = false;
    isPaused = false;
    isPlaying = false;
  }

  // ─────────────────────────────────────────────
  void startGame() {
    isPlaying = true;
    isGameOver = false;
    _startLoop();
    notifyListeners();
  }

  void _startLoop() {
    _gameTimer?.cancel();
    _gameTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (isPlaying && !isPaused && !isGameOver) _update();
    });
  }

  void pauseGame() { isPaused = true; notifyListeners(); }
  void resumeGame() { isPaused = false; notifyListeners(); }

  void restartGame() {
    _gameTimer?.cancel();
    _reset();
    startGame();
  }

  void stopGame() {
    _gameTimer?.cancel();
    isPlaying = false;
  }

  // ─────────────────────────────────────────────
  /// Tap = change ball colour  +  slight upward burst
  void onTap() {
    if (!isPlaying || isPaused || isGameOver) return;
    ballColorIndex = (ballColorIndex + 1) % GameColors.colors.length;
    ballVelocityY = (ballVelocityY + tapImpulse).clamp(-8.0, 6.0);
    notifyListeners();
  }

  // ─────────────────────────────────────────────
  void _update() {
    // Physics
    ballVelocityY += gravity;
    ballY += ballVelocityY;

    // Floor → game over
    if (ballY + ballRadius >= screenHeight - 40) {
      ballY = screenHeight - 40 - ballRadius;
      _triggerGameOver();
      return;
    }

    // Ceiling bounce
    if (ballY - ballRadius <= 50) {
      ballY = 50 + ballRadius;
      ballVelocityY = ballVelocityY.abs() * 0.5;
    }

    // Spawn
    _spawnTimer++;
    if (_spawnTimer >= _spawnInterval) {
      _spawnObstacle();
      _spawnTimer = 0;
      if (_spawnInterval > 72) _spawnInterval -= 0.5;
    }

    // Update obstacles
    for (int i = obstacles.length - 1; i >= 0; i--) {
      final obs = obstacles[i];
      obs.update();

      // Remove when fully off top of screen
      if (obs.y + obs.outerRadius < 0) {
        obstacles.removeAt(i);
        continue;
      }

      // Collision check
      if (obs.collidesWithBall(
        ballX: ballX,
        ballY: ballY,
        centerX: screenWidth / 2,
        ballRadius: ballRadius,
        ballColorIndex: ballColorIndex,
      )) {
        _triggerGameOver();
        return;
      }

      // Score when ball center passes obstacle center
      if (!obs.passed && obs.y < ballY) {
        obs.passed = true;
        score++;
        combo++;
        showCombo = combo >= 3;
        if (score > highScore) highScore = score;
      }
    }

    notifyListeners();
  }

  void _spawnObstacle() {
    final segmentCount = _segCount;
    final outerR = (screenWidth * 0.44).clamp(120.0, 200.0);
    final thickness = 26.0 + (score * 0.3).clamp(0.0, 14.0);
    final innerR = outerR - thickness;

    obstacles.add(Obstacle(
      y: screenHeight + outerR + 20,
      speed: _obstacleSpeed,
      rotationSpeed: _rotSpeed,
      segments: segmentCount,
      outerRadius: outerR,
      innerRadius: innerR,
      id: _nextId++,
    ));
  }

  void _triggerGameOver() {
    isPlaying = false;
    isGameOver = true;
    combo = 0;
    showCombo = false;
    _gameTimer?.cancel();
    notifyListeners();
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    super.dispose();
  }
}