import 'package:flutter/material.dart';

import '../../models/character.dart';
import '../../models/player_config.dart';
import '../../services/app_state.dart';
import '../../theme/game_theme.dart';
import '../widgets/character_avatar.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

class PlayerSetupScreen extends StatefulWidget {
  const PlayerSetupScreen({super.key, this.mode, this.editOnly = false});

  /// Mode chosen on the home screen (applies its preset). Null keeps the saved mode.
  final GameMode? mode;

  /// When true the screen only saves the players (opened from "Players").
  final bool editOnly;

  @override
  State<PlayerSetupScreen> createState() => _PlayerSetupScreenState();
}

class _PlayerSetupScreenState extends State<PlayerSetupScreen> {
  late List<PlayerConfig> _players;
  late int _count;
  late GameMode _mode;
  late BoardDifficulty _board;
  late GameVariant _variant;
  final List<TextEditingController> _controllers = [];
  final ScrollController _setupScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    _players = [for (final p in app.players) p.copy()];
    _count = app.playerCount;
    _mode = widget.mode ?? app.mode;
    _board = app.board;
    _variant = app.variant;
    for (final p in _players) {
      _controllers.add(TextEditingController(text: p.name));
    }
    if (widget.mode != null) _applyMode(widget.mode!);
    _normalize();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    _setupScrollController.dispose();
    super.dispose();
  }

  void _applyMode(GameMode mode) {
    _mode = mode;
    for (var i = 0; i < _players.length; i++) {
      switch (mode) {
        case GameMode.passAndPlay:
          _players[i].isCpu = false;
        case GameMode.vsComputer:
          _players[i].isCpu = i != 0;
        case GameMode.quickMatch:
          break;
      }
    }
    if (mode == GameMode.quickMatch) _board = BoardDifficulty.random;
  }

  /// Makes sure the active players never share a character.
  void _normalize() {
    final used = <GameCharacter>{};
    for (var i = 0; i < _count; i++) {
      if (used.contains(_players[i].character)) {
        _players[i].character = GameCharacter.values.firstWhere((c) => !used.contains(c));
      }
      used.add(_players[i].character);
    }
  }

  bool _takenByOther(GameCharacter c, int index) {
    for (var j = 0; j < _count; j++) {
      if (j != index && _players[j].character == c) return true;
    }
    return false;
  }

  void _start() {
    final app = AppScope.read(context);
    for (var i = 0; i < _players.length; i++) {
      final name = _players[i].name.trim();
      _players[i].name = name.isEmpty ? 'Player ${i + 1}' : name;
    }
    app.savePlayers(all: _players, count: _count, newMode: _mode, newBoard: _board, newVariant: _variant);
    if (widget.editOnly) {
      Navigator.of(context).pop();
      return;
    }
    final config = GameConfig(players: _players.take(_count).toList(), mode: _mode, board: _board, variant: _variant);
    Navigator.of(context).push(fadeSlideRoute<void>(GameScreen(config: config)));
  }

  Widget _woodLabel(String text, {double fontSize = 16, bool bold = true}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF80502D), Color(0xFF684126), Color(0xFF432819)],
        ),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFD6B66C), width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: const Color(0xFFF6EDC9),
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
        ),
      ),
    );
  }

  Widget _playerCard(int i) {
    final p = _players[i];
    return KeyedSubtree(
      key: ValueKey('player-card-$i'),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CharacterAvatar(character: p.character, size: 52),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _controllers[i],
                    maxLength: 12,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Player ${i + 1} name',
                      counterText: '',
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onChanged: (v) => _players[i].name = v,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(p.character.displayName, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(p.character.blurb, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            SizedBox(
              height: 70,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: GameCharacter.values.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, k) {
                  final c = GameCharacter.values[k];
                  final taken = _takenByOther(c, i);
                  final selected = p.character == c;
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: taken ? null : () => setState(() => p.character = c),
                    child: Container(
                      width: 64,
                      height: 64,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: c.primary.withValues(alpha: selected ? 0.35 : 0.12),
                        border: Border.all(color: selected ? kGold : Colors.transparent, width: 3),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CharacterAvatar(character: c, size: 54, animate: selected, dimmed: taken),
                          if (taken) const Icon(Icons.lock_rounded, size: 20),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment<bool>(value: false, icon: Icon(Icons.person_rounded), label: Text('Human')),
                      ButtonSegment<bool>(value: true, icon: Icon(Icons.smart_toy_rounded), label: Text('CPU')),
                    ],
                    selected: {p.isCpu},
                    onSelectionChanged: (s) => setState(() => p.isCpu = s.first),
                  ),
                ),
              ],
            ),
            if (p.isCpu) ...[
              const SizedBox(height: 8),
              SegmentedButton<AiLevel>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<AiLevel>(value: AiLevel.easy, label: Text('Easy CPU')),
                  ButtonSegment<AiLevel>(value: AiLevel.hard, label: Text('Hard CPU')),
                ],
                selected: {p.ai},
                onSelectionChanged: (s) => setState(() => p.ai = s.first),
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quick = _mode == GameMode.quickMatch;
    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: widget.editOnly ? 'Players' : 'Player Setup'),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    controller: _setupScrollController,
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _woodLabel('Mode'),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<GameMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment<GameMode>(value: GameMode.passAndPlay, label: Text('Pass & Play')),
                            ButtonSegment<GameMode>(value: GameMode.vsComputer, label: Text('vs CPU')),
                            ButtonSegment<GameMode>(value: GameMode.quickMatch, label: Text('Quick')),
                          ],
                          selected: {_mode},
                          onSelectionChanged: (s) => setState(() => _applyMode(s.first)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _woodLabel('Game'),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<GameVariant>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment<GameVariant>(value: GameVariant.classic, icon: Icon(Icons.grid_view_rounded), label: Text('Classic')),
                            ButtonSegment<GameVariant>(value: GameVariant.adventure, icon: Icon(Icons.auto_awesome_rounded), label: Text('Adventure')),
                          ],
                          selected: {_variant},
                          onSelectionChanged: (s) => setState(() => _variant = s.first),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _woodLabel(_variant.description, fontSize: 12, bold: false),
                      const SizedBox(height: 14),
                      _woodLabel('Players'),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<int>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment<int>(value: 2, label: Text('2')),
                            ButtonSegment<int>(value: 3, label: Text('3')),
                            ButtonSegment<int>(value: 4, label: Text('4')),
                          ],
                          selected: {_count},
                          onSelectionChanged: (s) => setState(() {
                            _count = s.first;
                            _normalize();
                          }),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _woodLabel(quick ? 'Board (random in Quick Match)' : 'Board'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final d in BoardDifficulty.values)
                            ChoiceChip(
                              label: Text(d.label),
                              selected: _board == d,
                              onSelected: quick ? null : (_) => setState(() => _board = d),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      for (var i = 0; i < _count; i++) _playerCard(i),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: GameButton(
                    label: widget.editOnly ? 'Save players' : 'START GAME',
                    icon: widget.editOnly ? Icons.check_rounded : Icons.play_arrow_rounded,
                    kind: ButtonKind.gold,
                    height: 60,
                    onPressed: _start,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
