import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/google_lyrics_search.dart';
import 'package:my_music_player/lyrics_panel.dart';

void main() {
  testWidgets(
    'missing lyrics actions are ordered and Google requires consent',
    (tester) async {
      final openedUrls = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => LyricsPanel(
                path: '/missing-test-song.mp3',
                positions: const Stream.empty(),
                fullScreen: true,
                onClose: () {},
                onSearch: () {},
                onGoogleSearch: () => searchLyricsOnGoogle(
                  context,
                  title: '曲名 & 記号',
                  artist: '演奏者',
                  onLaunchFailed: () => fail('Unexpected launch failure'),
                  openBrowser: (uri) async {
                    openedUrls.add(uri);
                    return true;
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 12));
      await tester.pumpAndSettle();

      const labels = [
        '歌詞が見つかりません',
        'Googleで歌詞を検索',
        'アプリ内歌詞検索（テスト）',
        '端末内の歌詞を再確認',
        'お好みの方法で歌詞を探せます。',
      ];
      final positions = [
        for (final label in labels) tester.getCenter(find.text(label)).dy,
      ];
      expect(positions, orderedEquals([...positions]..sort()));

      await tester.tap(find.text(labels[1]));
      await tester.pumpAndSettle();
      expect(openedUrls, isEmpty);
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();
      expect(openedUrls, isEmpty);

      await tester.tap(find.text(labels[1]));
      await tester.pumpAndSettle();
      expect(openedUrls, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, '検索'));
      await tester.pumpAndSettle();
      expect(openedUrls, [
        Uri.https('www.google.com', '/search', {'q': '曲名 & 記号 演奏者 歌詞'}),
      ]);
    },
  );
}
