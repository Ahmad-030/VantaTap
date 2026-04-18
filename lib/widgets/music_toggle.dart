import 'package:flutter/material.dart';
import '../services/audio_service.dart';

class MusicToggle extends StatefulWidget {
  final double size;
  const MusicToggle({super.key, this.size = 48});

  @override
  State<MusicToggle> createState() => _MusicToggleState();
}

class _MusicToggleState extends State<MusicToggle>
    with SingleTickerProviderStateMixin {
  final _audio = AudioService();
  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _pulse = Tween(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOn = _audio.isMusicOn;
    return GestureDetector(
      onTap: () async {
        await _audio.toggleMusic();
        setState(() {});
      },
      child: ScaleTransition(
        scale: isOn ? _pulse : const AlwaysStoppedAnimation(1.0),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isOn
                ? const Color(0xFF00F5FF).withOpacity(0.15)
                : Colors.white.withOpacity(0.08),
            border: Border.all(
              color: isOn
                  ? const Color(0xFF00F5FF)
                  : Colors.white.withOpacity(0.3),
              width: 1.5,
            ),
            boxShadow: isOn
                ? [
                    BoxShadow(
                      color: const Color(0xFF00F5FF).withOpacity(0.4),
                      blurRadius: 12,
                      spreadRadius: 2,
                    )
                  ]
                : [],
          ),
          child: Icon(
            isOn ? Icons.music_note_rounded : Icons.music_off_rounded,
            color: isOn ? const Color(0xFF00F5FF) : Colors.white38,
            size: widget.size * 0.48,
          ),
        ),
      ),
    );
  }
}
