import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/services/app_state.dart';
import 'package:ladder_legends/theme/game_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('theme selector exposes only the Jungle theme', () {
    expect(kThemes.map((theme) => theme.id).toList(), ['jungle']);
  });

  test('legacy candy, neon and jungle theme IDs migrate to persisted jungle', () async {
    const legacyIds = ['candy', 'neon', 'jungle'];
    for (var index = 0; index < legacyIds.length; index++) {
      SharedPreferences.setMockInitialValues({
        'themeId': legacyIds[index],
        'theme': index,
      });

      final state = (await AppState.load());
      final prefs = await SharedPreferences.getInstance();

      expect(state.theme.id, 'jungle', reason: 'legacy ID: ${legacyIds[index]}');
      expect(state.themeIndex, 0);
      expect(prefs.getString('themeId'), 'jungle');
      expect(prefs.getInt('theme'), 0);
    }
  });

  test('legacy numeric theme selections migrate to Jungle', () async {
    for (final legacyIndex in [0, 1, 2]) {
      SharedPreferences.setMockInitialValues({'theme': legacyIndex});
      final state = await AppState.load();
      final prefs = await SharedPreferences.getInstance();

      expect(state.theme.id, 'jungle');
      expect(prefs.getString('themeId'), 'jungle');
      expect(prefs.getInt('theme'), 0);
    }
  });
}
