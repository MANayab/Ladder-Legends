import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/logic/adventure_rules.dart';
import 'package:ladder_legends/logic/adventure_simulation.dart';
import 'package:ladder_legends/logic/board_generator.dart';

void main() {
  test('deterministic 1,000-game cohorts across modes, presets and seat counts', () {
    final reports = AdventureSimulation.runMatrix(
      gamesPerCohort: 1000,
      seedStart: 20261221,
      turnCap: 200,
    );
    expect(reports.length, 18);
    for (final report in reports) {
      // CI prints the measured balance data; proposed rule values remain provisional.
      // ignore: avoid_print
      print(report.describe());
      expect(report.games, 1000);
      expect(report.turnCap, 200);
      expect(report.attemptedGames, greaterThanOrEqualTo(report.games));
      expect(report.attemptedGames, lessThanOrEqualTo(report.games * 3));
      expect(report.completedShare, greaterThanOrEqualTo(0));
      expect(report.completedShare, lessThanOrEqualTo(1));
      expect(report.averageTurns, lessThanOrEqualTo(200));
      expect(report.averageTurnsPerAttempt, lessThanOrEqualTo(200));
      expect(report.completedGames, report.games,
          reason: report.mode.name + ' ' + report.boardName + ' ' + report.playerCount.toString() + ' seats');
      expect(report.winsBySeat.reduce((a, b) => a + b), report.completedGames);
      expect(report.winRateBySeat.length, report.playerCount);
      expect(report.winRateBySeat.reduce((a, b) => a + b), closeTo(1, 0.0001));
      for (final count in report.specialLandings.values) {
        expect(count, greaterThanOrEqualTo(0));
      }
      if (report.mode == SimulationMode.classic) {
        expect(report.specialLandings.values.every((count) => count == 0), isTrue);
      }
    }
  });

  test('same cohort seed reproduces identical simulation metrics', () {
    final a = AdventureSimulation.runCohort(
      mode: SimulationMode.adventure,
      baseBoard: BoardPresets.classic,
      playerCount: 3,
      games: 25,
      seedStart: 445566,
    );
    final b = AdventureSimulation.runCohort(
      mode: SimulationMode.adventure,
      baseBoard: BoardPresets.classic,
      playerCount: 3,
      games: 25,
      seedStart: 445566,
    );
    expect(a.totalTurns, b.totalTurns);
    expect(a.completedGames, b.completedGames);
    expect(a.winsBySeat, equals(b.winsBySeat));
    expect(a.specialLandings, equals(b.specialLandings));
  });
}
