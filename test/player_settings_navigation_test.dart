import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/player_appearance.dart';
import 'package:my_music_player/player_glass_surface.dart';
import 'package:my_music_player/player_navigation.dart';
import 'package:my_music_player/player_settings_page.dart';

void main() {
  testWidgets('settings nav selects settings and returns the requested tab', (
    tester,
  ) async {
    int? destination;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              destination = await Navigator.of(context).push<int>(
                MaterialPageRoute(
                  builder: (_) => PlayerSettingsPage(
                    appearance: const PlayerAppearance(glass: true),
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
        false,
        false,
        true,
        false,
      ]);

      await tester.tap(find.byTooltip('設定'));
      await tester.pumpAndSettle();
      expect(nav, findsOneWidget);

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
