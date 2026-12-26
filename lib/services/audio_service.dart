import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

import 'wav_synth.dart';

enum Sfx { dice, diceBounce, diceSettle, hop, snake, ladder, win }

/// Plays code-generated sounds. Every call is wrapped in try/catch so a device
/// without audio support never crashes the game.
class AudioService {
  AudioService._();

  static final AudioService instance = AudioService._();

  bool soundOn = true;
  bool musicOn = true;

  bool _failed = false;
  bool _active = false;
  bool _musicPlaying = false;
  int _next = 0;
  AudioPlayer? _music;
  Uint8List? _musicBytes;
  final Map<Sfx, Uint8List> _bytes = {};
  final List<AudioPlayer> _pool = [];

  /// Called by the app once the first frame is ready.
  void activate() {
    _active = true;
    if (musicOn) startMusic();
  }

  void configure({required bool sound, required bool music}) {
    soundOn = sound;
    final wasOn = musicOn;
    musicOn = music;
    if (!music) {
      stopMusic();
    } else if (!wasOn && _active) {
      startMusic();
    }
  }

  void _ensureBytes() {
    if (_bytes.isNotEmpty) return;
    _bytes[Sfx.dice] = WavSynth.dice();
    _bytes[Sfx.diceBounce] = WavSynth.diceBounce();
    _bytes[Sfx.diceSettle] = WavSynth.diceSettle();
    _bytes[Sfx.hop] = WavSynth.hop();
    _bytes[Sfx.snake] = WavSynth.snake();
    _bytes[Sfx.ladder] = WavSynth.ladder();
    _bytes[Sfx.win] = WavSynth.win();
  }

  Future<void> play(Sfx sfx) async {
    if (!soundOn || _failed) return;
    try {
      _ensureBytes();
      if (_pool.isEmpty) {
        for (var i = 0; i < 3; i++) {
          final p = AudioPlayer();
          await p.setReleaseMode(ReleaseMode.stop);
          _pool.add(p);
        }
      }
      final player = _pool[_next];
      _next = (_next + 1) % _pool.length;
      await player.play(BytesSource(_bytes[sfx]!), volume: 0.9);
    } catch (_) {
      _failed = true;
    }
  }

  Future<void> startMusic() async {
    if (!musicOn || _failed || _musicPlaying) return;
    _musicPlaying = true;
    try {
      _musicBytes ??= WavSynth.music();
      final player = _music ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.play(BytesSource(_musicBytes!), volume: 0.3);
    } catch (_) {
      _failed = true;
      _musicPlaying = false;
    }
  }

  Future<void> stopMusic() async {
    _musicPlaying = false;
    try {
      await _music?.stop();
    } catch (_) {}
  }

  /// Pause music while the app is in the background.
  void onAppPaused() {
    stopMusic();
  }

  void onAppResumed() {
    if (_active && musicOn) startMusic();
  }

  Future<void> dispose() async {
    try {
      await _music?.dispose();
      for (final p in _pool) {
        await p.dispose();
      }
    } catch (_) {}
    _pool.clear();
    _music = null;
    _musicPlaying = false;
  }
}
