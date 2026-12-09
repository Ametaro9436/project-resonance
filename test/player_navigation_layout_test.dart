import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/player_navigation_layout.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const key = 'player_navigation_layout';

  test(
    'missing or entirely invalid data restores the original order',
    () async {
      for (final data in <Map<String, Object>>[
        {},
        {key: 'not a list'},
        {
          key: ['unrecognized'],
        },
      ]) {
        SharedPreferences.setMockInitialValues(data);
        expect(
          (await PlayerNavigationLayout.load()).order,
          PlayerNavigationItem.values,
        );
      }
    },
  );

  test('a reordered layout survives a preferences reload', () async {
    SharedPreferences.setMockInitialValues({});
    await const PlayerNavigationLayout().move(3, 0).save();
    SharedPreferences.resetStatic();
    expect((await PlayerNavigationLayout.load()).order, [
      PlayerNavigationItem.queue,
      PlayerNavigationItem.library,
      PlayerNavigationItem.search,
      PlayerNavigationItem.settings,
    ]);
  });

  test(
    'invalid and repeated items are skipped and missing items appended',
    () async {
      SharedPreferences.setMockInitialValues({
        key: ['queue', 'unknown', 'queue', 'search'],
      });
      expect((await PlayerNavigationLayout.load()).order, [
        PlayerNavigationItem.queue,
        PlayerNavigationItem.search,
        PlayerNavigationItem.library,
        PlayerNavigationItem.settings,
      ]);
    },
  );
}
