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
  const PlayerNavigationLayout()
    : order = PlayerNavigationItem.values,
      _hidden = const {};

  PlayerNavigationLayout._(
    Iterable<PlayerNavigationItem> items,
    Set<PlayerNavigationItem> hidden,
  ) : order = List.unmodifiable(items),
      _hidden = Set.unmodifiable(hidden);

  static const _key = 'player_navigation_layout';

  final List<PlayerNavigationItem> order;

  final Set<PlayerNavigationItem> _hidden;

  bool isVisible(PlayerNavigationItem item) =>
      item == PlayerNavigationItem.settings || !_hidden.contains(item);

  bool isVisibleIndex(int index) =>
      visibleItems.any((item) => item.logicalIndex == index);

  Iterable<PlayerNavigationItem> get visibleItems => order.where(isVisible);

  // Settings is a separate route, so the library remains the backing
  // page when there are no visible content tabs.
  int get firstVisibleContentIndex => visibleItems
      .firstWhere(
        (item) => item != PlayerNavigationItem.settings,
        orElse: () => PlayerNavigationItem.library,
      )
      .logicalIndex;

  PlayerNavigationLayout withVisibility(
    PlayerNavigationItem item,
    bool visible,
  ) {
    if (item == PlayerNavigationItem.settings) return this;
    final hidden = {..._hidden};
    if (visible) {
      hidden.remove(item);
    } else {
      hidden.add(item);
    }
    return PlayerNavigationLayout._(order, hidden);
  }

  PlayerNavigationLayout move(int from, int to) {
    final reordered = [...order];
    final item = reordered.removeAt(from);
    reordered.insert(to, item);
    return PlayerNavigationLayout._(reordered, _hidden);
  }

  static Future<PlayerNavigationLayout> load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.get(_key);
    if (stored is! List ||
        stored.length != PlayerNavigationItem.values.length) {
      return const PlayerNavigationLayout();
    }

    final byName = PlayerNavigationItem.values.asNameMap();
    final items = <PlayerNavigationItem>{};
    final hidden = <PlayerNavigationItem>{};
    final legacy = stored.every(
      (entry) => entry is String && !entry.contains(':'),
    );
    for (final entry in stored) {
      if (entry is! String) return const PlayerNavigationLayout();
      final fields = entry.split(':');
      if (fields.length != (legacy ? 1 : 2)) {
        return const PlayerNavigationLayout();
      }
      final item = byName[fields.first];
      if (item == null || !items.add(item)) {
        return const PlayerNavigationLayout();
      }
      if (!legacy) {
        final visible = bool.tryParse(fields[1]);
        if (visible == null) return const PlayerNavigationLayout();
        if (!visible && item != PlayerNavigationItem.settings) hidden.add(item);
      }
    }
    return PlayerNavigationLayout._(items, hidden);
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setStringList(_key, [
      for (final item in order) '${item.name}:${isVisible(item)}',
    ]);
    if (!saved) throw StateError('Could not save player navigation layout');
  }
}
