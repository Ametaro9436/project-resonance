import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/player_appearance.dart';
import 'package:my_music_player/operation_message.dart';
import 'package:my_music_player/player_glass_surface.dart';
import 'package:my_music_player/player_navigation.dart';
import 'package:my_music_player/player_navigation_layout.dart';
import 'package:my_music_player/player_settings_page.dart';
import 'package:my_music_player/player_utility_layout.dart';

void main() {
  testWidgets('settings nav selects settings and returns the requested tab', (
    tester,
  ) async {
    int? destination;
    PlayerNavigationLayout? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              destination = await Navigator.of(context).push<int>(
                MaterialPageRoute(
                  builder: (_) => PlayerSettingsPage(
                    messageDuration: OperationMessageDuration.standard,
                    onMessageDurationChanged: (_) async {},
                    appearance: const PlayerAppearance(glass: true),
                    navigationLayout: const PlayerNavigationLayout().move(2, 0),
                    onNavigationLayoutChanged: (layout) async => saved = layout,
                    utilityLayout: const PlayerUtilityLayout(),
                    onUiLayoutsChanged: (_, _) async {},
                    onUtilityLayoutChanged: (_) async {},
                    returnsToPlayer: true,
                    songs: const [],
                    onPlay: (_) async {},
                    onAppearanceChanged: (_) async {},
                  ),
                ),
              );
            },
            child: const Text('Open settings'),
          ),
        ),
      ),
    );

    const destinations = {0: 'ライブラリ', 1: '検索', 3: '再生キュー'};
    for (final entry in destinations.entries) {
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();

      final nav = find.byType(PlayerNavigation);
      final surfaces = tester.widgetList<PlayerGlassSurface>(
        find.descendant(of: nav, matching: find.byType(PlayerGlassSurface)),
      );
      expect(surfaces.map((surface) => surface.enabled), [
        true,
        false,
        false,
        false,
      ]);

      await tester.tap(find.byTooltip('設定'));
      await tester.pumpAndSettle();
      expect(nav, findsOneWidget);

      if (entry.key == 0) {
        await tester.tap(find.text('操作・配置'));
        await tester.pumpAndSettle();
        final moveRight = find.byTooltip('設定を右へ移動');
        await tester.scrollUntilVisible(moveRight, 160);
        await tester.pumpAndSettle();
        await tester.tap(moveRight);
        await tester.pumpAndSettle();
        expect(saved?.order.first, PlayerNavigationItem.library);
        expect(
          tester.getCenter(find.byTooltip('設定')).dx,
          greaterThan(tester.getCenter(find.byTooltip('ライブラリ')).dx),
        );

        final toggle = find.byTooltip('再生キューを表示');
        await tester.scrollUntilVisible(toggle, 160);
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: nav, matching: find.byTooltip('再生キュー')),
          findsNothing,
        );
        expect(saved?.isVisible(PlayerNavigationItem.queue), isFalse);
      }

      await tester.tap(find.byTooltip(entry.value));
      await tester.pumpAndSettle();
      expect(nav, findsNothing);
      expect(destination, entry.key);
    }

    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('再生画面に戻る'));
    await tester.pumpAndSettle();
    expect(destination, isNull);
  });
}
