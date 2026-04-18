import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioService with WidgetsBindingObserver {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _player = AudioPlayer();
  bool _isMusicOn = false;
  bool _isInitialized = false;

  bool get isMusicOn => _isMusicOn;

  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    // Load saved preference
    final prefs = await SharedPreferences.getInstance();
    _isMusicOn = prefs.getBool('music_on') ?? false;

    // Configure player for looping
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.setVolume(0.6);

    // Listen to app lifecycle
    WidgetsBinding.instance.addObserver(this);

    if (_isMusicOn) {
      await _startMusic();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _player.pause();
    } else if (state == AppLifecycleState.resumed && _isMusicOn) {
      _player.resume();
    }
  }

  Future<void> _startMusic() async {
    try {
      await _player.play(AssetSource('audio/bg_music.mp3'));
    } catch (e) {
      // Audio file may not exist in development
      debugPrint('Audio play error: $e');
    }
  }

  Future<void> toggleMusic() async {
    _isMusicOn = !_isMusicOn;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('music_on', _isMusicOn);

    if (_isMusicOn) {
      await _startMusic();
    } else {
      await _player.stop();
    }
  }

  Future<void> setMusicOn(bool value) async {
    if (_isMusicOn == value) return;
    await toggleMusic();
  }

  Future<void> stopMusic() async {
    await _player.stop();
  }

  Future<void> resumeIfOn() async {
    if (_isMusicOn) {
      await _startMusic();
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _player.dispose();
  }
}
