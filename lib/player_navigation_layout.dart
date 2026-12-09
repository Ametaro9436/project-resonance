import 'package:shared_preferences/shared_preferences.dart';

enum PlayerNavigationItem {
  library(0, 'ライブラリ'),
  search(1, '検索'),
  settings(2, '設定'),
  queue(3, '再生キュー');

  const PlayerNavigationItem(this.logicalIndex, this.label);

  final int logicalIndex;
  final String label;
}

class PlayerNavigationLayout {
  const PlayerNavigationLayout() : order = PlayerNavigationItem.values;

  PlayerNavigationLayout._(Iterable<PlayerNavigationItem> items)
    : order = List.unmodifiable(items);

  static const _key = 'player_navigation_layout';

  final List<PlayerNavigationItem> order;

  PlayerNavigationLayout move(int from, int to) {
    final reordered = [...order];
    final item = reordered.removeAt(from);
    reordered.insert(to, item);
    return PlayerNavigationLayout._(reordered);
  }

  static Future<PlayerNavigationLayout> load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.get(_key);
    if (stored is! List) return const PlayerNavigationLayout();

    final byName = PlayerNavigationItem.values.asNameMap();
    return PlayerNavigationLayout._({
      for (final name in stored) ?byName[name],
      ...PlayerNavigationItem.values,
    });
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setStringList(_key, [
      for (final item in order) item.name,
    ]);
    if (!saved) throw StateError('Could not save player navigation layout');
  }
}
