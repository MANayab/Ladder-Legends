import '../models/board_layout.dart';
import '../models/game_rules.dart';
import '../models/player_config.dart';
import '../models/character.dart';
import 'board_generator.dart';
import 'game_engine.dart';
import 'adventure_rules.dart';

enum SimulationMode { classic, adventure }

class SimulationMetrics {
  const SimulationMetrics({
    required this.mode,
    required this.boardName,
    required this.playerCount,
    required this.games,
    required this.completedGames,
    required this.turnCap,
    required this.totalTurns,
    required this.winsBySeat,
    required this.specialLandings,
  });

  final SimulationMode mode;
  final String boardName;
  final int playerCount;
  final int games;
  final int completedGames;
  final int turnCap;
  final int totalTurns;
  final List<int> winsBySeat;
  final Map<AdventureSquareType, int> specialLandings;

  double get averageTurns => totalTurns / games;
  double get completedShare => completedGames / games;
  List<double> get winRateBySeat => [
        for (final wins in winsBySeat) wins / games,
      ];

  String describe() {
    final rates = winRateBySeat.map((rate) => (rate * 100).toStringAsFixed(1) + '%').join(', ');
    final special = AdventureSquareType.values
        .map((type) => type.name + '=' + (specialLandings[type] ?? 0).toString())
        .join(', ');
    return mode.name +
        ' | ' + boardName +
        ' | seats=' + playerCount.toString() +
        ' | games=' + games.toString() +
        ' | avgTurns=' + averageTurns.toStringAsFixed(2) +
        ' | withinCap=' + (completedShare * 100).toStringAsFixed(1) + '%' +
        ' | winRateBySeat=[' + rates + ']' +
        ' | specialLandings=[' + special + ']';
  }
}

/// Deterministic simulation harness. Dice streams are seeded independently
/// from board generation; Classic games use the existing, unchanged GameEngine.
class AdventureSimulation {
  AdventureSimulation._();

  static const int defaultTurnCap = 200;

  static SimulationMetrics runCohort({
    required SimulationMode mode,
    required BoardLayout baseBoard,
    required int playerCount,
    int games = 1000,
    int seedStart = 1,
    int turnCap = defaultTurnCap,
  }) {
    if (games <= 0) throw ArgumentError.value(games, 'games');
    if (playerCount < 2 || playerCount > 4) throw ArgumentError.value(playerCount, 'playerCount');
    if (turnCap <= 0) throw ArgumentError.value(turnCap, 'turnCap');

    var completed = 0;
    var totalTurns = 0;
    final wins = List<int>.filled(playerCount, 0);
    final specialLandings = <AdventureSquareType, int>{
      for (final type in AdventureSquareType.values) type: 0,
    };

    for (var gameIndex = 0; gameIndex < games; gameIndex++) {
      final gameSeed = seedStart + gameIndex * 104729;
      final dice = AdventureRandom(gameSeed ^ 0x9e3779b9);
      var gameTurns = 0;
      int? gameWinner;

      if (mode == SimulationMode.adventure) {
        final board = AdventureBoardGenerator.generate(seed: gameSeed, baseLayout: baseBoard);
        final game = AdventureGame(board: board, playerCount: playerCount);
        while (gameTurns < turnCap && !game.isOver) {
          final result = game.applyRoll(dice.nextInt(6) + 1);
          gameTurns++;
          final type = result.specialType;
          if (type != null) specialLandings[type] = specialLandings[type]! + 1;
        }
        gameWinner = game.winner;
      } else {
        final players = [
          for (var i = 0; i < playerCount; i++)
            PlayerConfig(
              name: 'Seat ' + (i + 1).toString(),
              character: GameCharacter.values[i % GameCharacter.values.length],
            ),
        ];
        final game = GameEngine(
          layout: baseBoard,
          players: players,
          rules: const GameRules(),
        );
        while (gameTurns < turnCap && !game.isOver) {
          game.applyRoll(dice.nextInt(6) + 1);
          gameTurns++;
        }
        gameWinner = game.winner;
      }

      totalTurns += gameTurns;
      if (gameWinner != null) {
        completed++;
        wins[gameWinner]++;
      }
    }

    return SimulationMetrics(
      mode: mode,
      boardName: baseBoard.name,
      playerCount: playerCount,
      games: games,
      completedGames: completed,
      turnCap: turnCap,
      totalTurns: totalTurns,
      winsBySeat: List<int>.unmodifiable(wins),
      specialLandings: Map<AdventureSquareType, int>.unmodifiable(specialLandings),
    );
  }

  static List<SimulationMetrics> runMatrix({
    int gamesPerCohort = 1000,
    int seedStart = 1,
    int turnCap = defaultTurnCap,
  }) {
    final boards = [BoardPresets.easy, BoardPresets.classic, BoardPresets.hard];
    final reports = <SimulationMetrics>[];
    for (var boardIndex = 0; boardIndex < boards.length; boardIndex++) {
      final board = boards[boardIndex];
      for (var seatIndex = 0; seatIndex < 3; seatIndex++) {
        final seats = seatIndex + 2;
        // Pair Classic and Adventure on identical dice/board seed cohorts.
        final cohortSeed = seedStart + (boardIndex * 3 + seatIndex) * 110000003;
        for (final mode in SimulationMode.values) {
          reports.add(runCohort(
            mode: mode,
            baseBoard: board,
            playerCount: seats,
            games: gamesPerCohort,
            seedStart: cohortSeed,
            turnCap: turnCap,
          ));
        }
      }
    }
    return reports;
  }
}
