import 'dart:ui' show CheckedState;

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
        '歌詞・データ': ['自動検索設定'],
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
      await tester.scrollUntilVisible(find.text('バックアップ'), -120);
      await show(find.text('バックアップ'));
      await tester.tap(find.text('バックアップ'));
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'バックアップを保存');
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      for (final label in ['歌詞', 'プレイリスト']) {
        final tile = find.widgetWithText(CheckboxListTile, label);
        await show(tile);
        await tester.tap(tile);
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(tile).value, isTrue);
        expect(
          tester
              .getSemantics(tile)
              .getSemanticsData()
              .flagsCollection
              .isChecked,
          CheckedState.isTrue,
        );
      }
      expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
      final all = find.widgetWithText(CheckboxListTile, 'すべて');
      await show(all);
      expect(tester.widget<CheckboxListTile>(all).value, isNull);
      await tester.tap(all);
      await tester.pumpAndSettle();
      expect(tester.widget<CheckboxListTile>(all).value, isTrue);
      expect(
        tester.getSemantics(all).getSemanticsData().flagsCollection.isChecked,
        CheckedState.isTrue,
      );
      for (final label in ['歌詞', '設定', 'プレイリスト']) {
        final tile = find.widgetWithText(CheckboxListTile, label);
        await show(tile);
        expect(tester.widget<CheckboxListTile>(tile).value, isTrue);
      }
      await tester.scrollUntilVisible(all, -120);
      await show(all);
      await tester.tap(all);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(save).onPressed, isNull);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await show(find.text('復元'));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}
