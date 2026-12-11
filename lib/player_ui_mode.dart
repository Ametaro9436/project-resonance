import 'package:flutter/foundation.dart';

import 'player_navigation_layout.dart';
import 'player_utility_layout.dart';

enum PlayerUiMode {
  original('Original'),
  simple('Simple'),
  advanced('Advanced');

  const PlayerUiMode(this.label);

  final String label;

  PlayerUtilityLayout get utilityLayout => switch (this) {
    PlayerUiMode.original => const PlayerUtilityLayout(),
    PlayerUiMode.simple => PlayerUtilityLayout.fromTools([
      PlayerUtility.shuffle,
      PlayerUtility.repeat,
    ]),
    PlayerUiMode.advanced => PlayerUtilityLayout.fromTools([
      PlayerUtility.editLyrics,
      PlayerUtility.googleLyrics,
      PlayerUtility.inAppLyrics,
      PlayerUtility.appearance,
    ]),
  };

  PlayerNavigationLayout get navigationLayout {
    const original = PlayerNavigationLayout();
    return this == PlayerUiMode.simple
        ? original
              .withVisibility(PlayerNavigationItem.search, false)
              .withVisibility(PlayerNavigationItem.queue, false)
        : original;
  }

  static PlayerUiMode? match(
    PlayerUtilityLayout utility,
    PlayerNavigationLayout navigation,
  ) {
    for (final mode in values) {
      final presetNavigation = mode.navigationLayout;
      if (listEquals(utility.order, mode.utilityLayout.order) &&
          listEquals(navigation.order, presetNavigation.order) &&
          listEquals(
            navigation.visibleItems.toList(),
            presetNavigation.visibleItems.toList(),
          )) {
        return mode;
      }
    }
    return null;
  }
}
