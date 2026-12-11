import 'package:shared_preferences/shared_preferences.dart';

enum PlayerUtility {
  lyrics('全画面歌詞'),
  sleepTimer('スリープタイマー'),
  shuffle('シャッフル'),
  repeat('リピート'),
  editLyrics('歌詞編集'),
  googleLyrics('Googleで歌詞を検索'),
  inAppLyrics('アプリ内歌詞検索（テスト）'),
  appearance('外観設定'),
  queue('再生キュー'),
  search('検索'),
  settings('設定');

  const PlayerUtility(this.label);
  final String label;
}

class PlayerUtilityLayout {
  const PlayerUtilityLayout() : order = _defaults;

  PlayerUtilityLayout._(Iterable<PlayerUtility> order)
    : order = List.unmodifiable(order);

  factory PlayerUtilityLayout.fromTools(List<PlayerUtility> tools) {
    if (tools.length > maxTools || tools.toSet().length != tools.length) {
      throw ArgumentError.value(
        tools,
        'tools',
        'Expected up to four unique tools',
      );
    }
    return PlayerUtilityLayout._(tools);
  }

  static const _key = 'player_utility_layout';
  static const maxTools = 4;
  static const _defaults = [
    PlayerUtility.lyrics,
    PlayerUtility.sleepTimer,
    PlayerUtility.shuffle,
    PlayerUtility.repeat,
  ];

  final List<PlayerUtility> order;

  bool get canAdd => order.length < maxTools;

  PlayerUtilityLayout add(PlayerUtility tool) => !canAdd || order.contains(tool)
      ? this
      : PlayerUtilityLayout._([...order, tool]);

  PlayerUtilityLayout remove(PlayerUtility tool) =>
      PlayerUtilityLayout._(order.where((item) => item != tool));

  PlayerUtilityLayout move(int from, int to) {
    final reordered = [...order];
    final tool = reordered.removeAt(from);
    reordered.insert(to, tool);
    return PlayerUtilityLayout._(reordered);
  }

  static Future<PlayerUtilityLayout> load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.get(_key);
    if (stored is! List || stored.length > maxTools) {
      return const PlayerUtilityLayout();
    }

    final byName = PlayerUtility.values.asNameMap();
    final legacy = stored.any(
      (value) => value is String && value.contains(':'),
    );
    if (legacy && stored.length != _defaults.length) {
      return const PlayerUtilityLayout();
    }

    final seen = <PlayerUtility>{};
    final selected = <PlayerUtility>[];
    for (final value in stored) {
      if (value is! String) return const PlayerUtilityLayout();
      final parts = value.split(':');
      final tool = byName[parts.first];
      if (tool == null || !seen.add(tool)) return const PlayerUtilityLayout();
      if (legacy) {
        if (parts.length != 2 || !_defaults.contains(tool)) {
          return const PlayerUtilityLayout();
        }
        final visible = bool.tryParse(parts[1]);
        if (visible == null) return const PlayerUtilityLayout();
        if (visible) selected.add(tool);
      } else {
        selected.add(tool);
      }
    }
    return PlayerUtilityLayout._(selected);
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setStringList(_key, [
      for (final tool in order) tool.name,
    ]);
    if (!saved) throw StateError('Could not save player utility layout');
  }
}
