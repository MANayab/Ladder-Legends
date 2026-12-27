import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/character.dart';
import '../models/game_rules.dart';
import '../models/player_config.dart';
import '../models/player_stats.dart';
import '../theme/game_theme.dart';
import 'audio_service.dart';

/// Settings, last-used players, theme and statistics (saved with shared_preferences).
class AppState extends ChangeNotifier {
  AppState._(this._prefs);

  final SharedPreferences? _prefs;

  bool extraTurnOnSix = true;
  bool sound = true;
  bool music = true;
  bool haptics = true;
  bool flatView = false;
  bool reduceEffects = false;
  /// 0 = full width/gentle tilt, 1 = full width/stronger tilt, 2 = full width/flat.
  int boardPresentation = 0;
  int themeIndex = 0;
  bool _themeNeedsMigration = false;
  int playerCount = 2;
  GameMode mode = GameMode.vsComputer;
  BoardDifficulty board = BoardDifficulty.classic;
  GameVariant variant = GameVariant.classic;
  List<PlayerConfig> players = defaultPlayers();
  PlayerStats stats = PlayerStats();

  static List<PlayerConfig> defaultPlayers() => [
        PlayerConfig(name: 'Player 1', character: GameCharacter.emberFox),
        PlayerConfig(name: 'Player 2', character: GameCharacter.lunaOwl, isCpu: true),
        PlayerConfig(name: 'Player 3', character: GameCharacter.mossyTurtle),
        PlayerConfig(name: 'Player 4', character: GameCharacter.coralAxolotl),
      ];

  GameTheme get theme => kThemes[themeIndex];
  GameRules get rules => GameRules(extraTurnOnSix: extraTurnOnSix);
  bool get muted => !sound && !music;

  static Future<AppState> load() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      prefs = null;
    }
    final state = AppState._(prefs);
    state._read();
    if (state._themeNeedsMigration) await state._persist();
    AudioService.instance.configure(sound: state.sound, music: state.music);
    return state;
  }

  void _read() {
    final p = _prefs;
    if (p == null) return;
    try {
      extraTurnOnSix = p.getBool('extraTurn') ?? true;
      sound = p.getBool('sound') ?? true;
      music = p.getBool('music') ?? true;
      haptics = p.getBool('haptics') ?? true;
      flatView = p.getBool('flatView') ?? false;
      reduceEffects = p.getBool('reduceEffects') ?? false;
      boardPresentation = (p.getInt('boardPresentation') ?? 0).clamp(0, 2).toInt();
      final savedThemeId = p.getString('themeId');
      final savedThemeIndex = p.getInt('theme');
      // Earlier releases stored the IDs candy/neon/jungle and an index. All
      // three now resolve to the sole supported Jungle theme.
      themeIndex = 0;
      _themeNeedsMigration = savedThemeId != null
          ? savedThemeId != kJungleThemeId || savedThemeIndex != 0
          : savedThemeIndex != null;
      playerCount = (p.getInt('count') ?? 2).clamp(2, 4).toInt();
      mode = GameMode.values[(p.getInt('mode') ?? 1).clamp(0, GameMode.values.length - 1).toInt()];
      board = BoardDifficulty.values[(p.getInt('board') ?? 1).clamp(0, BoardDifficulty.values.length - 1).toInt()];
      variant = GameVariant.values[(p.getInt('variant') ?? 0).clamp(0, GameVariant.values.length - 1).toInt()];
      final rawPlayers = p.getString('players');
      if (rawPlayers != null) {
        final list = jsonDecode(rawPlayers) as List<dynamic>;
        final parsed = [
          for (final e in list) PlayerConfig.fromJson(Map<String, dynamic>.from(e as Map)),
        ];
        if (parsed.length == 4) players = parsed;
      }
      final rawStats = p.getString('stats');
      if (rawStats != null) {
        stats = PlayerStats.fromJson(Map<String, dynamic>.from(jsonDecode(rawStats) as Map));
      }
    } catch (_) {
      // Corrupt data: keep the defaults.
    }
  }

  Future<void> _persist() async {
    final p = _prefs;
    if (p == null) return;
    try {
      await p.setBool('extraTurn', extraTurnOnSix);
      await p.setBool('sound', sound);
      await p.setBool('music', music);
      await p.setBool('haptics', haptics);
      await p.setBool('flatView', flatView);
      await p.setBool('reduceEffects', reduceEffects);
      await p.setInt('boardPresentation', boardPresentation);
      await p.setInt('theme', 0);
      await p.setString('themeId', kJungleThemeId);
      await p.setInt('count', playerCount);
      await p.setInt('mode', mode.index);
      await p.setInt('board', board.index);
      await p.setInt('variant', variant.index);
      await p.setString('players', jsonEncode([for (final x in players) x.toJson()]));
      await p.setString('stats', jsonEncode(stats.toJson()));
    } catch (_) {
      // Saving is best-effort.
    }
  }

  void _commit() {
    AudioService.instance.configure(sound: sound, music: music);
    notifyListeners();
    _persist();
  }

  void setExtraTurn(bool v) {
    extraTurnOnSix = v;
    _commit();
  }

  void setSound(bool v) {
    sound = v;
    _commit();
  }

  void setMusic(bool v) {
    music = v;
    _commit();
  }

  void setHaptics(bool v) {
    haptics = v;
    _commit();
  }

  void setFlatView(bool v) {
    flatView = v;
    _commit();
  }

  void setReduceEffects(bool v) {
    reduceEffects = v;
    _commit();
  }

  void setBoardPresentation(int value) {
    boardPresentation = value.clamp(0, 2).toInt();
    _commit();
  }

  void setTheme(int index) {
    themeIndex = index.clamp(0, kThemes.length - 1).toInt();
    _commit();
  }

  /// One-tap mute used on the game screen: turns both sound and music off or on.
  void toggleMute() {
    final turnOn = muted;
    sound = turnOn;
    music = turnOn;
    _commit();
  }

  void savePlayers({
    required List<PlayerConfig> all,
    required int count,
    required GameMode newMode,
    required BoardDifficulty newBoard,
    GameVariant? newVariant,
  }) {
    players = [for (final p in all) p.copy()];
    playerCount = count.clamp(2, 4).toInt();
    mode = newMode;
    board = newBoard;
    if (newVariant != null) variant = newVariant;
    _commit();
  }

  void recordGame({
    required PlayerConfig winner,
    required int snakes,
    required int ladders,
    required int sixes,
  }) {
    stats.games++;
    if (winner.isCpu) {
      stats.cpuWins++;
    } else {
      stats.humanWins++;
    }
    stats.winsByCharacter[winner.character.index]++;
    stats.snakesHit += snakes;
    stats.laddersClimbed += ladders;
    stats.sixes += sixes;
    _commit();
  }

  void resetStats() {
    stats = PlayerStats();
    _commit();
  }

  void lightHaptic() {
    if (haptics) HapticFeedback.lightImpact();
  }

  void mediumHaptic() {
    if (haptics) HapticFeedback.mediumImpact();
  }

  void heavyHaptic() {
    if (haptics) HapticFeedback.heavyImpact();
  }
}

/// Gives every widget access to [AppState] without extra packages.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  /// Use in build(): rebuilds when the state changes.
  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }

  /// Use in initState() and callbacks: does not subscribe.
  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }
}
