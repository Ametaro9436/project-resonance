import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/operation_message.dart';
import 'package:my_music_player/player_appearance.dart';
import 'package:my_music_player/player_navigation_layout.dart';
import 'package:my_music_player/player_settings_page.dart';
import 'package:my_music_player/player_ui_mode.dart';
import 'package:my_music_player/player_utility_layout.dart';

void main() {
  testWidgets('cancel leaves layouts unchanged and apply writes both', (
    tester,
  ) async {
    final applied = <PlayerUiMode?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerSettingsPage(
          appearance: const PlayerAppearance(),
          utilityLayout: const PlayerUtilityLayout(),
          navigationLayout: const PlayerNavigationLayout(),
          messageDuration: OperationMessageDuration.standard,
          onMessageDurationChanged: (_) async {},
          onNavigationLayoutChanged: (_) async {},
          onUtilityLayoutChanged: (_) async {},
          onUiLayoutsChanged: (utility, navigation) async {
            applied.add(PlayerUiMode.match(utility, navigation));
          },
          songs: const [],
          onPlay: (_) async {},
          onAppearanceChanged: (_) async {},
        ),
      ),
    );

    await tester.tap(find.text('かんたん設定'));
    await tester.pumpAndSettle();
    final dropdown = find.byType(DropdownButton<PlayerUiMode>);
    await tester.scrollUntilVisible(dropdown, 160);
    await Scrollable.ensureVisible(tester.element(dropdown), alignment: 0.5);
    await tester.pumpAndSettle();
    Future<void> chooseSimple() async {
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simple').last);
      await tester.pumpAndSettle();
    }

    await chooseSimple();
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(applied, isEmpty);
    expect(
      tester.widget<DropdownButton<PlayerUiMode>>(dropdown).value,
      PlayerUiMode.original,
    );
    expect(find.byTooltip('再生キュー'), findsOneWidget);

    await chooseSimple();
    await tester.tap(find.text('適用'));
    await tester.pumpAndSettle();
    expect(applied, [PlayerUiMode.simple]);
    expect(
      tester.widget<DropdownButton<PlayerUiMode>>(dropdown).value,
      PlayerUiMode.simple,
    );
    expect(find.byTooltip('再生キュー'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(dropdown, findsNothing);
    expect(find.byTooltip('再生キュー'), findsNothing);
    await tester.tap(find.text('かんたん設定'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<DropdownButton<PlayerUiMode>>(dropdown).value,
      PlayerUiMode.simple,
    );
  });
}
