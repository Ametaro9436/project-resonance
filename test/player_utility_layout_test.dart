import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/player_utility_layout.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'unsaved layout shows all four controls in their original order',
    () async {
      SharedPreferences.setMockInitialValues({});
      final layout = await PlayerUtilityLayout.load();
      expect(layout.visibleButtons, [
        PlayerUtility.lyrics,
        PlayerUtility.sleepTimer,
        PlayerUtility.shuffle,
        PlayerUtility.repeat,
      ]);
    },
  );

  test(
    'reload restores order and visibility independently of appearance',
    () async {
      const appearance = ['true', 'artwork', '28', '1', 'blue'];
      SharedPreferences.setMockInitialValues({'player_appearance': appearance});
      final layout = const PlayerUtilityLayout()
          .move(3, 0)
          .withVisibility(PlayerUtility.repeat, false)
          .withVisibility(PlayerUtility.lyrics, false);
      await layout.save();
      SharedPreferences.resetStatic();

      final restored = await PlayerUtilityLayout.load();
      expect(restored.order, [
        PlayerUtility.repeat,
        PlayerUtility.lyrics,
        PlayerUtility.sleepTimer,
        PlayerUtility.shuffle,
      ]);
      expect(restored.visibleButtons, [
        PlayerUtility.sleepTimer,
        PlayerUtility.shuffle,
      ]);
      expect(
        (await SharedPreferences.getInstance()).getStringList(
          'player_appearance',
        ),
        appearance,
      );
    },
  );

  test(
    'unknown or duplicate identifiers leave known controls usable',
    () async {
      SharedPreferences.setMockInitialValues({
        'player_utility_layout': [
          'unknown:false',
          'shuffle:false',
          'shuffle:true',
          'repeat:true',
        ],
      });
      final layout = await PlayerUtilityLayout.load();
      expect(layout.order, [
        PlayerUtility.shuffle,
        PlayerUtility.repeat,
        PlayerUtility.lyrics,
        PlayerUtility.sleepTimer,
      ]);
      expect(layout.visibleButtons, [
        PlayerUtility.repeat,
        PlayerUtility.lyrics,
        PlayerUtility.sleepTimer,
      ]);
    },
  );
}
