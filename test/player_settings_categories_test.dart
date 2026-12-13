import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/operation_message.dart';
import 'package:my_music_player/player_appearance.dart';
import 'package:my_music_player/player_navigation_layout.dart';
import 'package:my_music_player/player_settings_page.dart';
import 'package:my_music_player/player_utility_layout.dart';

void main() {
  testWidgets(
    'settings categories remain reachable on a narrow, large-text screen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final semantics = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: PlayerSettingsPage(
            appearance: const PlayerAppearance(glass: true),
            utilityLayout: const PlayerUtilityLayout(),
            navigationLayout: const PlayerNavigationLayout(),
            messageDuration: OperationMessageDuration.long,
            onMessageDurationChanged: (_) async {},
            onNavigationLayoutChanged: (_) async {},
            onUtilityLayoutChanged: (_) async {},
            onUiLayoutsChanged: (_, _) async {},
            songs: const [],
            onPlay: (_) async {},
            onAppearanceChanged: (_) async {},
          ),
        ),
      );

      const sections = {
        'かんたん設定': ['UIモード'],
        '表示・外観': [
          'アクセントカラー',
          'Liquid Glass',
          '再生画面の背景',
          'ぼかしの強さ  28',
          '明るさ  100%',
        ],
        '操作・配置': [
          '再生画面のボタン',
          'ボタンを追加',
          '初期配置に戻す',
          '下部ナビの並び替え',
          '常時表示',
          '下部ナビを初期配置に戻す',
          '操作メッセージの表示時間',
        ],
        '歌詞・データ': ['自動検索設定', '歌詞をバックアップ', '歌詞を復元'],
        'その他・アプリ情報': ['プラグイン', 'UIカスタマイズ', 'オープンソースライセンス'],
      };

      Future<void> show(Finder finder) async {
        await tester.scrollUntilVisible(finder, 120);
        await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
        await tester.pumpAndSettle();
        expect(finder.hitTestable(), findsOneWidget);
      }

      for (final section in sections.entries) {
        final heading = find.text(section.key);
        await show(heading);
        final inTopPage = section.key == 'その他・アプリ情報';
        if (!inTopPage) {
          await tester.tap(heading);
          await tester.pumpAndSettle();
        }
        final node = tester.getSemantics(heading);
        expect(node.getSemanticsData().flagsCollection.isHeader, isTrue);
        for (final label in section.value) {
          await show(find.text(label));
        }
        if (!inTopPage) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.text('設定'), findsOneWidget);
        }
      }
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}
