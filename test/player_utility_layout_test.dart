import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/player_utility_layout.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const key = 'player_utility_layout';
  const defaults = [
    PlayerUtility.lyrics,
    PlayerUtility.sleepTimer,
    PlayerUtility.shuffle,
    PlayerUtility.repeat,
  ];

  test('unsaved layout shows the original four controls', () async {
    SharedPreferences.setMockInitialValues({});
    expect((await PlayerUtilityLayout.load()).order, defaults);
  });

  test(
    'maximum four tools, no duplicates, removal, reorder and reset',
    () async {
      SharedPreferences.setMockInitialValues({});
      const initial = PlayerUtilityLayout();
      expect(PlayerUtility.values, hasLength(11));
      expect(initial.add(PlayerUtility.search).order, defaults);

      final reduced = initial.remove(PlayerUtility.shuffle);
      expect(reduced.add(PlayerUtility.lyrics).order, reduced.order);
      final arranged = reduced.add(PlayerUtility.search).move(3, 0);
      expect(arranged.order, [
        PlayerUtility.search,
        PlayerUtility.lyrics,
        PlayerUtility.sleepTimer,
        PlayerUtility.repeat,
      ]);
      await arranged.save();
      SharedPreferences.resetStatic();
      expect((await PlayerUtilityLayout.load()).order, arranged.order);

      await initial.save();
      expect((await PlayerUtilityLayout.load()).order, defaults);
    },
  );

  test(
    'legacy visibility and order migrate without changing appearance',
    () async {
      const appearance = ['true', 'artwork', '28', '1', 'blue'];
      SharedPreferences.setMockInitialValues({
        'player_appearance': appearance,
        key: [
          'repeat:true',
          'lyrics:false',
          'shuffle:true',
          'sleepTimer:false',
        ],
      });
      final layout = await PlayerUtilityLayout.load();
      expect(layout.order, [PlayerUtility.repeat, PlayerUtility.shuffle]);
      await layout.save();
      SharedPreferences.resetStatic();
      expect((await PlayerUtilityLayout.load()).order, layout.order);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(key), ['repeat', 'shuffle']);
      expect(prefs.getStringList('player_appearance'), appearance);
    },
  );

  test(
    'all hidden legacy tools and a saved empty selection stay empty',
    () async {
      SharedPreferences.setMockInitialValues({
        key: [
          'repeat:false',
          'lyrics:false',
          'shuffle:false',
          'sleepTimer:false',
        ],
      });
      final empty = await PlayerUtilityLayout.load();
      expect(empty.order, isEmpty);
      await empty.save();
      SharedPreferences.resetStatic();
      expect((await PlayerUtilityLayout.load()).order, isEmpty);
    },
  );

  test('invalid saved layouts fall back to the original four tools', () async {
    for (final value in <Object>[
      'not a list',
      ['unknown'],
      ['lyrics', 'lyrics'],
      ['lyrics', 'sleepTimer', 'shuffle', 'repeat', 'search'],
      ['lyrics:true', 'sleepTimer:invalid', 'shuffle:false', 'repeat:true'],
    ]) {
      SharedPreferences.setMockInitialValues({key: value});
      expect((await PlayerUtilityLayout.load()).order, defaults);
    }
  });
}
