import 'package:flutter/material.dart';

class ScoreBoard extends StatelessWidget {
  final int score;
  final int? highScore;
  final bool compact;

  const ScoreBoard({
    super.key,
    required this.score,
    this.highScore,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.45),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: const Color(0xFF00F5FF).withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Text(
          '$score',
          style: const TextStyle(
            color: Color(0xFF00F5FF),
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
      );
    }

    return Column(
      children: [
        // Current score
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF00F5FF).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF00F5FF).withOpacity(0.4),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00F5FF).withOpacity(0.15),
                blurRadius: 20,
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                '$score',
                style: const TextStyle(
                  color: Color(0xFF00F5FF),
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'SCORE',
                style: TextStyle(
                  color: Color(0xFF00F5FF),
                  fontSize: 12,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        if (highScore != null) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                score >= highScore! && score > 0
                    ? Icons.emoji_events_rounded
                    : Icons.military_tech_rounded,
                color: const Color(0xFFFFD60A),
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                'BEST: $highScore',
                style: const TextStyle(
                  color: Color(0xFFFFD60A),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
