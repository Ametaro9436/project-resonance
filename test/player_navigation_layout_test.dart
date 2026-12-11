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

  test('legacy order is retained with all entries visible', () async {
    SharedPreferences.setMockInitialValues({
      key: ['queue', 'search', 'library', 'settings'],
    });
    final layout = await PlayerNavigationLayout.load();
    expect(layout.visibleItems, [
      PlayerNavigationItem.queue,
      PlayerNavigationItem.search,
      PlayerNavigationItem.library,
      PlayerNavigationItem.settings,
    ]);
  });

  test('visibility survives reload and reset restores all defaults', () async {
    SharedPreferences.setMockInitialValues({});
    final layout = const PlayerNavigationLayout()
        .move(3, 0)
        .withVisibility(PlayerNavigationItem.library, false)
        .withVisibility(PlayerNavigationItem.search, false);
    await layout.save();
    SharedPreferences.resetStatic();
    final restored = await PlayerNavigationLayout.load();
    expect(restored.order, layout.order);
    expect(restored.visibleItems, [
      PlayerNavigationItem.queue,
      PlayerNavigationItem.settings,
    ]);
    expect(
      restored.firstVisibleContentIndex,
      PlayerNavigationItem.queue.logicalIndex,
    );

    await const PlayerNavigationLayout().save();
    SharedPreferences.resetStatic();
    expect(
      (await PlayerNavigationLayout.load()).visibleItems,
      PlayerNavigationItem.values,
    );
  });

  test('settings cannot be hidden by a stored value or a toggle', () async {
    SharedPreferences.setMockInitialValues({
      key: ['library:false', 'search:false', 'settings:false', 'queue:false'],
    });
    final layout = await PlayerNavigationLayout.load();
    expect(
      layout.withVisibility(PlayerNavigationItem.settings, false).visibleItems,
      [PlayerNavigationItem.settings],
    );
  });

  test('malformed order or visibility resets the entire layout', () async {
    for (final stored in [
      ['queue', 'unknown', 'queue', 'search'],
      ['queue:true', 'library:false', 'search:no', 'settings:true'],
      ['queue:true', 'library:false', 'search:true'],
    ]) {
      SharedPreferences.setMockInitialValues({key: stored});
      final layout = await PlayerNavigationLayout.load();
      expect(layout.order, PlayerNavigationItem.values);
      expect(layout.visibleItems, PlayerNavigationItem.values);
    }
  });
}
