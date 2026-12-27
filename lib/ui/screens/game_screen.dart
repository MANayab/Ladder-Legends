import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../logic/ai.dart';
import '../../logic/adventure_rules.dart';
import '../../logic/board_generator.dart';
import '../../logic/dice.dart';
import '../../logic/game_engine.dart';
import '../../models/board_layout.dart';
import '../../models/player_config.dart';
import '../../services/app_state.dart';
import '../../services/audio_service.dart';
import '../../theme/game_theme.dart';
import '../painters/board_art_painter.dart';
import '../painters/board_painter.dart';
import '../painters/character_painter.dart';
import '../painters/table_dice_painter.dart';
import '../widgets/common.dart';
import 'winner_screen.dart';

const Duration _adventureEventMessageHold = Duration(milliseconds: 1500);

/// Token position and pose, in board "cell units".
class _AdventureLegend extends StatelessWidget {
  const _AdventureLegend({required this.board});

  final AdventureBoard board;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: IconButton.filledTonal(
          tooltip: 'Adventure legend',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.auto_awesome_rounded, size: 17),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Adventure legend'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LegendLine(icon: '⚑', color: Color(0xFFF2B84B), title: 'Checkpoint', detail: 'Crossing one protects you from a later snake.'),
                  _LegendLine(icon: '✦', color: Color(0xFF22A06B), title: 'Treasure', detail: 'Landing here moves you +2 squares.'),
                  _LegendLine(icon: '!', color: Color(0xFFDC5260), title: 'Trap', detail: 'Landing here moves you -2 squares.'),
                  _LegendLine(icon: '◎', color: Color(0xFF8B5CF6), title: 'Portal', detail: 'A/B rings teleport to their matching partner.'),
                  SizedBox(height: 4),
                  Text('This board has ${board.checkpoints.length} checkpoints, ${board.treasures.length} treasures, ${board.traps.length} traps and ${board.portals.length} portal pairs.', style: TextStyle(fontSize: 11)),
                ],
              ),
              actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Got it'))],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({required this.icon, required this.color, required this.title, required this.detail});
  final String icon;
  final Color color;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(children: [
      CircleAvatar(radius: 15, backgroundColor: color, child: Text(icon, style: const TextStyle(color: Color(0xFFF6EDC9), fontWeight: FontWeight.w900))),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        Text(detail, style: const TextStyle(fontSize: 12)),
      ])),
    ]),
  );
}

class _TokenVis {
  _TokenVis(this.x, this.y);

  double x;
  double y;
  double lift = 0;
  double squash = 0;
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.config, this.dice});

  final GameConfig config;
  final Dice? dice;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AppState _app;
  late final GameEngine _engine;
  late final BoardLayout _layout;
  late final AdventureBoard? _adventureBoard;
  late final List<SnakeSpec> _snakes;
  late final List<_TokenVis> _vis;
  late final List<Mood> _moods;
  late final AnimationController _anim;
  late final AnimationController _pulse;
  late final AnimationController _diceAnim;
  Offset _lastDiceStart = Offset.zero;
  Offset _lastDiceEnd = Offset.zero;
  bool _diceThrowing = false;
  bool _diceAtRest = false;
  bool _diceReduceMotion = false;
  bool _diceArcDown = true;
  double _boardCellW = 1;
  double _boardCellH = 1;
  int _bouncePlayed = 0;
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  Timer? _cpuTimer;

  bool _busy = false;
  bool _paused = false;
  bool _flatView = false;
  int _diceValue = 1;
  String _status = '';
  int _snakesHit = 0;
  int _laddersClimbed = 0;
  int _sixes = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _app = AppScope.read(context);
    _flatView = _app.flatView;
    final cfg = widget.config;
    final rng = math.Random();
    _layout = (cfg.mode == GameMode.quickMatch || cfg.board == BoardDifficulty.random)
        ? BoardGenerator.generateRandom(rng)
        : BoardGenerator.forDifficulty(cfg.board);
    _adventureBoard = cfg.variant == GameVariant.adventure
        ? AdventureBoardGenerator.generate(seed: rng.nextInt(0x7fffffff), baseLayout: _layout)
        : null;
    _engine = GameEngine(
      layout: _layout,
      players: cfg.players,
      rules: _app.rules,
      adventureBoard: _adventureBoard,
      dice: widget.dice,
    );
    _snakes = snakeSpecsFor(_layout);
    final start = SnakeGeometry.centerOf(1);
    _vis = [for (var i = 0; i < cfg.players.length; i++) _TokenVis(start.dx, start.dy)];
    _moods = List<Mood>.filled(cfg.players.length, Mood.idle);
    _anim = AnimationController(vsync: this);
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
    _diceAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1150));
    _diceAnim.addListener(_onDiceFrame);
    _status = _turnText();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeCpuTurn());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Stop the active turn before disposing its controllers. Their orCancel
    // futures unwind immediately; delayed stages also check mounted before
    // any later state, navigation, haptic or audio work.
    _cpuTimer?.cancel();
    _anim.stop(canceled: true);
    _diceAnim.stop(canceled: true);
    _anim.dispose();
    _diceAnim.removeListener(_onDiceFrame);
    _diceAnim.dispose();
    _pulse.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _paused = false;
      _maybeCpuTurn();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _paused = true;
      _cpuTimer?.cancel();
    }
  }

  String _turnText() {
    final cfg = _engine.currentPlayer.config;
    return cfg.isCpu ? '${cfg.name} (CPU) is thinking…' : '${cfg.name}, tap ROLL!';
  }

  void _maybeCpuTurn() {
    if (!mounted || _engine.isOver || _busy || _paused) return;
    if (_engine.currentPlayer.config.isCpu) {
      _cpuTimer?.cancel();
      _cpuTimer = Timer(const Duration(milliseconds: 750), () {
        if (mounted && !_paused) _takeTurn();
      });
    }
  }

  void _onDiceFrame() {
    if (!mounted || _diceReduceMotion || !_diceThrowing) return;
    final t = _diceAnim.value;
    const marks = [0.72, 0.81, 0.90];
    while (_bouncePlayed < marks.length && t >= marks[_bouncePlayed]) {
      _bouncePlayed++;
      AudioService.instance.play(Sfx.diceBounce);
    }
  }

  /// Runs one animation segment on the shared controller.
  Future<void> _run(Duration d, void Function(double t) onT, {Curve curve = Curves.linear}) async {
    if (!mounted) return;
    _anim.duration = d;
    void listener() {
      onT(curve.transform(_anim.value));
      _frame.value++;
    }

    _anim.addListener(listener);
    try {
      await _anim.forward(from: 0).orCancel;
    } catch (_) {
      // Controller disposed while running: nothing to do.
    } finally {
      if (mounted) _anim.removeListener(listener);
    }
    if (!mounted) return;
    onT(curve.transform(1.0));
    _frame.value++;
  }

  bool get _canHumanRoll =>
      mounted && !_busy && !_engine.isOver && !_paused && !_engine.currentPlayer.config.isCpu;

  void _onRollTap() {
    if (_canHumanRoll) _takeTurn();
  }

  Future<void> _takeTurn() async {
    if (_busy || _engine.isOver || !mounted) return;
    final idx = _engine.current;
    final cfg = _engine.players[idx].config;
    if (!cfg.isCpu && !_canHumanRoll) return;
    _busy = true;
    _cpuTimer?.cancel();

    // The engine determines the result before the visual throw begins.
    final roll = cfg.isCpu ? AiPlayer.chooseRoll(_engine, cfg.ai) : _engine.dice.roll();
    final result = _engine.preview(roll);
    _diceReduceMotion = _app.reduceEffects || (MediaQuery.maybeOf(context)?.disableAnimations ?? false);
    _bouncePlayed = 0;
    setState(() {
      _diceValue = roll;
      _diceThrowing = true;
      _diceAtRest = false;
      _status = '${cfg.name} rolled ${roll}…';
    });
    AudioService.instance.play(Sfx.dice);
    _diceAnim.duration = Duration(milliseconds: _diceReduceMotion ? 430 : 1150);
    try {
      await _diceAnim.forward(from: 0).orCancel;
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _diceThrowing = false;
      _diceAtRest = true;
    });
    AudioService.instance.play(Sfx.diceSettle);
    _app.lightHaptic();
    await Future<void>.delayed(Duration(milliseconds: _diceReduceMotion ? 100 : 320));
    if (!mounted) return;

    if (!cfg.isCpu && roll == 6) _sixes++;
    _engine.applyRoll(roll);
    await _animateMove(result, cfg);
    if (!mounted) return;
    _diceAtRest = false;

    if (_engine.isOver) {
      await _finish();
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    _moods[idx] = Mood.idle;
    _busy = false;
    setState(() {
      _status = result.extraTurn ? '${cfg.name} rolled a 6 — roll again!' : _turnText();
    });
    _maybeCpuTurn();
  }

  Future<void> _animateMove(MoveResult r, PlayerConfig cfg) async {
    final idx = r.playerIndex;
    final v = _vis[idx];
    if (!r.moved) {
      setState(() => _status = '${cfg.name} needs the exact number to finish!');
      await Future<void>.delayed(const Duration(milliseconds: 900));
      return;
    }
    var prev = r.from;
    for (final sq in r.steps) {
      await _hop(idx, prev, sq);
      if (!mounted) return;
      prev = sq;
    }
    if (r.checkpointProtected) {
      final a = SnakeGeometry.centerOf(r.landing);
      final b = SnakeGeometry.centerOf(r.finalSquare);
      setState(() {
        _moods[idx] = Mood.happy;
        _status = r.specialMessage ?? 'Checkpoint shield protected you!';
      });
      await _run(const Duration(milliseconds: 650), (t) {
        v.x = a.dx + (b.dx - a.dx) * t;
        v.y = a.dy + (b.dy - a.dy) * t;
        v.lift = 0.08 * math.sin(t * math.pi * 4).abs();
      }, curve: Curves.easeInOut);
      v.lift = 0;
      await Future<void>.delayed(_adventureEventMessageHold);
    } else if (r.hitSnake) {
      final spec = _snakes.firstWhere((s) => s.head == r.landing);
      final pts = SnakeGeometry.build(spec.head, spec.tail, spec.index, cellW: _boardCellW, cellH: _boardCellH);
      if (!cfg.isCpu) _snakesHit++;
      setState(() {
        _moods[idx] = Mood.sad;
        _status = 'Oh no! ${spec.species.label} the snake got ${cfg.name}!';
      });
      AudioService.instance.play(Sfx.snake);
      _app.heavyHaptic();
      await _run(const Duration(milliseconds: 1300), (t) {
        final p = SnakeGeometry.pointAt(pts, t);
        v.x = p.dx;
        v.y = p.dy;
        v.lift = 0;
        v.squash = math.sin(t * math.pi * 6) * 0.4;
      }, curve: Curves.easeInOut);
      v.squash = 0;
    } else if (r.climbedLadder) {
      final a = SnakeGeometry.centerOf(r.landing);
      final b = SnakeGeometry.centerOf(r.finalSquare);
      if (!cfg.isCpu) _laddersClimbed++;
      setState(() {
        _moods[idx] = Mood.happy;
        _status = 'Ladder! ${cfg.name} climbs up!';
      });
      AudioService.instance.play(Sfx.ladder);
      _app.mediumHaptic();
      await _run(const Duration(milliseconds: 1000), (t) {
        v.x = a.dx + (b.dx - a.dx) * t;
        v.y = a.dy + (b.dy - a.dy) * t;
        v.lift = 0.12 * math.sin(t * math.pi * 8).abs();
        v.squash = 0;
      }, curve: Curves.easeInOut);
      v.lift = 0;
    } else if (r.specialMessage != null) {
      final a = SnakeGeometry.centerOf(r.landing);
      final b = SnakeGeometry.centerOf(r.finalSquare);
      setState(() {
        _moods[idx] = r.finalSquare >= r.landing ? Mood.happy : Mood.sad;
        _status = r.specialMessage!;
      });
      if (r.finalSquare != r.landing) {
        AudioService.instance.play(Sfx.hop);
        await _run(const Duration(milliseconds: 720), (t) {
          v.x = a.dx + (b.dx - a.dx) * Curves.easeInOutCubic.transform(t);
          v.y = a.dy + (b.dy - a.dy) * Curves.easeInOutCubic.transform(t);
          v.lift = math.sin(math.pi * t) * 0.18;
        }, curve: Curves.easeInOut);
        v.lift = 0;
      } else {
        await Future<void>.delayed(_adventureEventMessageHold);
      }
      if (r.finalSquare != r.landing) {
        await Future<void>.delayed(_adventureEventMessageHold);
      }
    }
  }

  Future<void> _hop(int idx, int from, int to) async {
    if (!mounted) return;
    final a = SnakeGeometry.centerOf(from);
    final b = SnakeGeometry.centerOf(to);
    final v = _vis[idx];
    AudioService.instance.play(Sfx.hop);
    _app.lightHaptic();
    await _run(const Duration(milliseconds: 220), (t) {
      v.x = a.dx + (b.dx - a.dx) * t;
      v.y = a.dy + (b.dy - a.dy) * t;
      v.lift = math.sin(math.pi * t);
      v.squash = t > 0.85 ? 0.4 * (1 - t) / 0.15 : -0.2 * math.sin(math.pi * t);
    }, curve: Curves.easeInOut);
    v.lift = 0;
    v.squash = 0;
  }

  Future<void> _finish() async {
    final winnerIdx = _engine.winner!;
    final winner = _engine.players[winnerIdx].config;
    setState(() {
      for (var i = 0; i < _moods.length; i++) {
        _moods[i] = i == winnerIdx ? Mood.happy : Mood.sad;
      }
      _status = '${winner.name} wins!';
    });
    AudioService.instance.play(Sfx.win);
    _app.heavyHaptic();
    _app.recordGame(winner: winner, snakes: _snakesHit, ladders: _laddersClimbed, sixes: _sixes);
    await Future<void>.delayed(const Duration(milliseconds: 1700));
    if (!mounted) return;
    final ranking = [for (final p in _engine.ranking()) RankEntry(p.config, p.position)];
    Navigator.of(context).pushReplacement(
      fadeSlideRoute<void>(WinnerScreen(config: widget.config, ranking: ranking)),
    );
  }

  Future<void> _askQuit() async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quit this game?'),
        content: const Text('Your current game will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep playing')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Quit')),
        ],
      ),
    );
    if (quit == true && mounted) {
      _cpuTimer?.cancel();
      Navigator.of(context).pop();
    }
  }

  // ---------- UI ----------

  Widget _topBar(AppState app) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 3, 8, 0),
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF80502D), Color(0xFF684126), Color(0xFF432819)],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE0B777), width: 1.5),
          boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Row(
          children: [
            IconButton(
              iconSize: 26,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Quit',
              color: const Color(0xFFF6EDC9),
              icon: const Icon(Icons.close_rounded),
              onPressed: _askQuit,
            ),
            const Icon(Icons.eco_rounded, color: Color(0xFFD6B66C), size: 19),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                _layout.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFF6EDC9),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: Color(0xAA241307), blurRadius: 3, offset: Offset(0, 2))],
                ),
              ),
            ),
            IconButton(
              iconSize: 22,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              tooltip: _flatView ? 'Enable perspective' : 'Flat view',
              color: const Color(0xFFF6EDC9),
              icon: Icon(_flatView ? Icons.crop_square_rounded : Icons.view_in_ar_rounded),
              onPressed: () {
                setState(() => _flatView = !_flatView);
                _app.setFlatView(_flatView);
              },
            ),
            IconButton(
              iconSize: 25,
              constraints: const BoxConstraints(minWidth: 46, minHeight: 46),
              tooltip: app.muted ? 'Unmute' : 'Mute',
              color: const Color(0xFFF6EDC9),
              icon: Icon(app.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
              onPressed: app.toggleMute,
            ),
          ],
        ),
      ),
    );
  }

  Widget _diceOverlay() {
    return AnimatedBuilder(
      animation: _diceAnim,
      builder: (context, _) {
        final t = _diceThrowing ? _diceAnim.value : 0.0;
        var center = _diceAtRest ? _lastDiceEnd : _lastDiceStart;
        var rx = DiceThrowPainter.settledRotationX;
        var ry = DiceThrowPainter.settledRotationY;
        var rz = DiceThrowPainter.settledRotationZ;
        if (_diceThrowing) {
          final eased = Curves.easeInOutCubic.transform(t);
          final arcHeight = _diceReduceMotion ? 42.0 : 100.0;
          final arc = math.sin(math.pi * t) * arcHeight * (_diceArcDown ? 1 : -1);
          var bounce = 0.0;
          if (!_diceReduceMotion && t >= 0.70) {
            final phase = ((t - 0.70) / 0.30).clamp(0.0, 1.0);
            bounce = math.sin(phase * math.pi * 6) * (1 - phase) * 15;
          }
          center = Offset(
            _lastDiceStart.dx + (_lastDiceEnd.dx - _lastDiceStart.dx) * eased,
            _lastDiceStart.dy + (_lastDiceEnd.dy - _lastDiceStart.dy) * eased + arc + bounce,
          );
          final turns = _diceReduceMotion ? 0.65 : 3.5;
          rx = math.pi * turns * (1 - t);
          ry = math.pi * (turns + 0.5) * (1 - t);
          rz = math.pi * (turns * 0.55) * (1 - t);
        }
        return Positioned(
          left: center.dx - 34,
          top: center.dy - 34,
          width: 68,
          height: 68,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onRollTap,
            child: Semantics(
              button: true,
              label: _canHumanRoll ? 'Tap to roll dice' : 'Dice showing $_diceValue',
              child: RepaintBoundary(
                key: const ValueKey('throwing-die'),
                child: CustomPaint(
                  painter: DiceThrowPainter(
                    theme: _app.theme,
                    value: _diceValue,
                    rotationX: rx,
                    rotationY: ry,
                    rotationZ: rz,
                    reduceEffects: _diceReduceMotion || _app.reduceEffects,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// [inner] is the side of the playable 10 x 10 grid. Token maths use inner / 10,
  /// the frame only adds padding around it.
  Widget _board(double innerW, double innerH, GameTheme theme, double frame) {
    final unit = math.min(innerW / 10, innerH / 10);
    return Container(
      key: const ValueKey('full-screen-board'),
      padding: EdgeInsets.all(frame),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(unit * 0.3),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.frameA, theme.frameB],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: theme.glow ? theme.inlay.withValues(alpha: 0.28) : Colors.black.withValues(alpha: 0.35),
            blurRadius: _app.reduceEffects ? 5 : (theme.glow ? 14 : 12),
            offset: _app.reduceEffects ? const Offset(0, 2) : (theme.glow ? Offset.zero : const Offset(0, 6)),
          ),
        ],
      ),
      child: SizedBox(
        width: innerW,
        height: innerH,
        child: Stack(
          children: [
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: BoardPainter(theme)))),
            Positioned.fill(
              child: RepaintBoundary(child: CustomPaint(painter: BoardArtPainter(theme: theme, layout: _layout, adventure: _adventureBoard))),
            ),
            Positioned.fill(
              child: RepaintBoundary(child: CustomPaint(painter: BoardNumbersPainter(theme))),
            ),
            if (_adventureBoard != null)
              Positioned.fill(child: _AdventureLegend(board: _adventureBoard)),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge([_frame, _pulse]),
                builder: (context, _) => _tokens(innerW / 10, innerH / 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Tokens are drawn in the lower half of their square, below the number plaque.
  Widget _tokens(double cellW, double cellH) {
    final order = [for (var i = 0; i < _vis.length; i++) i];
    order.sort((a, b) {
      if (a == _engine.current) return 1;
      if (b == _engine.current) return -1;
      return a.compareTo(b);
    });
    const offsets = [-0.2, 0.2, -0.07, 0.07];
    final ringT = 0.5 + 0.5 * math.sin(_pulse.value * 2 * math.pi);
    final children = <Widget>[];
    for (final i in order) {
      final v = _vis[i];
      final box = TokenMetrics.box(Offset(v.x, v.y), offsets[i % offsets.length], cellW, cellH);
      final isCurrent = i == _engine.current && !_engine.isOver;
      children.add(
        Positioned(
          left: box.left,
          top: box.top,
          width: box.width,
          height: box.height,
          child: CustomPaint(
            painter: CharacterPainter(
              character: _engine.players[i].config.character,
              phase: (_pulse.value + i * 0.23) % 1.0,
              lift: v.lift,
              squash: v.squash,
              mood: _moods[i],
              ring: isCurrent ? kGold : null,
              ringT: ringT,
            ),
          ),
        ),
      );
    }
    return IgnorePointer(child: Stack(clipBehavior: Clip.none, children: children));
  }

  Widget _playerChip(int i, GameTheme theme) {
    final p = _engine.players[i];
    final active = i == _engine.current && !_engine.isOver;
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 3, 7, 3),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF80502D), Color(0xFF684126), Color(0xFF432819)],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: active ? kGold : theme.inlay.withValues(alpha: 0.35), width: active ? 2 : 1),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: _app.reduceEffects ? 0.12 : 0.28),
          blurRadius: _app.reduceEffects ? 5 : 10, offset: const Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 30,
            height: 30,
            child: CustomPaint(
              painter: CharacterPainter(character: p.config.character, mood: _moods[i], shadow: false),
            ),
          ),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 76),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  p.config.isCpu ? '${p.config.name} 🤖' : p.config.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFFF6EDC9), fontSize: 12, fontWeight: FontWeight.w800),
                ),
                Text(
                  p.position == 0 ? 'Start' : 'Square ${p.position}',
                  style: const TextStyle(color: Color(0xFFF6EDC9), fontSize: 10, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableSeat(int index) {
    final p = _engine.players[index];
    final active = index == _engine.current && !_engine.isOver;
    final tappable = active && !p.config.isCpu && _canHumanRoll;
    return Semantics(
      button: tappable,
      label: '${p.config.name}, ${p.config.isCpu ? 'computer' : 'human'}, square ${p.position}${active ? ', active player' : ''}${tappable ? ', tap to roll' : ''}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tappable ? _onRollTap : null,
        child: _playerChip(index, _app.theme),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = app.theme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _askQuit();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ThemedBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                // Size the board from safe width first. Controls and player plaques
                // float in the remaining vertical space and never reserve a header
                // or footer band that would shrink the playable grid.
                // Use safe width for the grid width and 70% of safe height for
                // the portrait board height. The two cell dimensions stay independent.
                final boardOuterWidth = w;
                final boardOuterHeight = h * 0.70;
                final frame = w <= 340 ? 5.0 : BoardMetrics.frame;
                final boardInnerWidth = boardOuterWidth - frame * 2;
                final boardInnerHeight = boardOuterHeight - frame * 2;
                final cellW = boardInnerWidth / 10;
                final cellH = boardInnerHeight / 10;
                _boardCellW = cellW;
                _boardCellH = cellH;
                final boardTop = (h - boardOuterHeight) / 2;
                final boardLeft = (w - boardOuterWidth) / 2;
                final seatTop = math.max(52.0, boardTop - 38);
                final seatBottomTop = math.min(h - 42, boardTop + boardOuterHeight + 4);
                // Keep the ivory die in the lower clearing beneath the board.
                _lastDiceStart = Offset(w / 2, math.min(h - 66.0, boardTop + boardOuterHeight + 54));
                _lastDiceEnd = _lastDiceStart;
                _diceArcDown = false;
                final top = <Widget>[];
                final bottom = <Widget>[];
                if (_engine.players.length == 2) {
                  top.add(Positioned(left: 4, top: seatTop, child: _tableSeat(0)));
                  bottom.add(Positioned(right: 4, top: seatBottomTop, child: _tableSeat(1)));
                } else if (_engine.players.length == 3) {
                  top.add(Positioned(left: 4, top: seatTop, child: _tableSeat(0)));
                  top.add(Positioned(right: 4, top: seatTop, child: _tableSeat(1)));
                  bottom.add(Positioned(left: 4, top: seatBottomTop, child: _tableSeat(2)));
                } else {
                  top.add(Positioned(left: 4, top: seatTop, child: _tableSeat(0)));
                  top.add(Positioned(right: 4, top: seatTop, child: _tableSeat(1)));
                  bottom.add(Positioned(left: 4, top: seatBottomTop, child: _tableSeat(3)));
                  bottom.add(Positioned(right: 4, top: seatBottomTop, child: _tableSeat(2)));
                }
                final tilt = _flatView || app.boardPresentation == 2
                    ? 0.0
                    : app.boardPresentation == 1
                        ? (app.reduceEffects ? -0.035 : -0.06)
                        : (app.reduceEffects ? -0.018 : -0.035);
                final perspective = Matrix4.identity()
                  ..setEntry(3, 2, 0.0010)
                  ..rotateX(tilt);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: boardLeft,
                      top: boardTop,
                      width: boardOuterWidth,
                      height: boardOuterHeight,
                      child: Transform(
                        alignment: Alignment.center,
                        transform: perspective,
                        child: _board(boardInnerWidth, boardInnerHeight, theme, frame),
                      ),
                    ),
                    Positioned(left: 0, right: 0, top: 0, child: _topBar(app)),
                    ...top,
                    ...bottom,
                    if (_busy) const SizedBox.shrink(key: ValueKey('turn-busy')),
                    _diceOverlay(),
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 4,
                      child: IgnorePointer(
                        child: Center(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFC18A4E), Color(0xFF89552F), Color(0xFF57351F)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE0B777), width: 1.3),
                              boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 7, offset: Offset(0, 3))],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: Text(
                                _status,
                                textAlign: TextAlign.center,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Color(0xFFF6EDC9), fontSize: 13, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
