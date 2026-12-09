import 'package:shared_preferences/shared_preferences.dart';

enum PlayerUtility {
  lyrics('全画面歌詞'),
  sleepTimer('スリープタイマー'),
  shuffle('シャッフル'),
  repeat('リピート');

  const PlayerUtility(this.label);
  final String label;
}

class PlayerUtilityLayout {
  const PlayerUtilityLayout()
    : order = PlayerUtility.values,
      _hidden = const {};

  PlayerUtilityLayout._(
    Iterable<PlayerUtility> order,
    Set<PlayerUtility> hidden,
  ) : order = List.unmodifiable(order),
      _hidden = Set.unmodifiable(hidden);

  static const _key = 'player_utility_layout';

  final List<PlayerUtility> order;
  final Set<PlayerUtility> _hidden;

  bool isVisible(PlayerUtility button) => !_hidden.contains(button);

  Iterable<PlayerUtility> get visibleButtons => order.where(isVisible);

  PlayerUtilityLayout withVisibility(PlayerUtility button, bool visible) {
    final hidden = {..._hidden};
    if (visible) {
      hidden.remove(button);
    } else {
      hidden.add(button);
    }
    return PlayerUtilityLayout._(order, hidden);
  }

  PlayerUtilityLayout move(int from, int to) {
    final reordered = [...order];
    final button = reordered.removeAt(from);
    reordered.insert(to, button);
    return PlayerUtilityLayout._(reordered, _hidden);
  }

  static Future<PlayerUtilityLayout> load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_key);
    if (stored == null) return const PlayerUtilityLayout();

    final buttonsByName = PlayerUtility.values.asNameMap();
    final ordered = <PlayerUtility, bool>{};
    for (final entry in stored) {
      final fields = entry.split(':');
      if (fields.length != 2) continue;
      final button = buttonsByName[fields[0]];
      final visible = bool.tryParse(fields[1]);
      if (button != null && visible != null) {
        ordered.putIfAbsent(button, () => visible);
      }
    }
    for (final button in PlayerUtility.values) {
      ordered.putIfAbsent(button, () => true);
    }
    return PlayerUtilityLayout._(ordered.keys, {
      for (final entry in ordered.entries)
        if (!entry.value) entry.key,
    });
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setStringList(_key, [
      for (final button in order) '${button.name}:${isVisible(button)}',
    ]);
    if (!saved) throw StateError('Could not save player utility layout');
  }
}
