import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/player_navigation_layout.dart';
import 'package:my_music_player/player_ui_mode.dart';
import 'package:my_music_player/player_utility_layout.dart';

void main() {
  test(
    'each preset has the specified tool order and navigation visibility',
    () {
      const tools = {
        PlayerUiMode.original: [
          PlayerUtility.lyrics,
          PlayerUtility.sleepTimer,
          PlayerUtility.shuffle,
          PlayerUtility.repeat,
        ],
        PlayerUiMode.simple: [PlayerUtility.shuffle, PlayerUtility.repeat],
        PlayerUiMode.advanced: [
          PlayerUtility.editLyrics,
          PlayerUtility.googleLyrics,
          PlayerUtility.inAppLyrics,
          PlayerUtility.appearance,
        ],
      };
      for (final mode in PlayerUiMode.values) {
        expect(mode.utilityLayout.order, tools[mode]);
        expect(mode.navigationLayout.order, PlayerNavigationItem.values);
        expect(
          mode.navigationLayout.visibleItems,
          mode == PlayerUiMode.simple
              ? [PlayerNavigationItem.library, PlayerNavigationItem.settings]
              : PlayerNavigationItem.values,
        );
        expect(
          PlayerUiMode.match(mode.utilityLayout, mode.navigationLayout),
          mode,
        );
      }
    },
  );

  test('manual changes are custom until both layouts match again', () {
    final simple = PlayerUiMode.simple;
    final utility = simple.utilityLayout.move(0, 1);
    final navigation = simple.navigationLayout.withVisibility(
      PlayerNavigationItem.search,
      true,
    );
    expect(PlayerUiMode.match(utility, simple.navigationLayout), isNull);
    expect(PlayerUiMode.match(simple.utilityLayout, navigation), isNull);
    expect(
      PlayerUiMode.match(
        utility.move(1, 0),
        navigation.withVisibility(PlayerNavigationItem.search, false),
      ),
      simple,
    );
  });
}
