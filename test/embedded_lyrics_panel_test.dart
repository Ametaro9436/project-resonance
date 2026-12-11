import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/lyrics_panel.dart';

Future<void> _pumpMissingLyrics(
  WidgetTester tester, {
  required VoidCallback onClose,
  VoidCallback? onGoogleSearch,
  VoidCallback? onSearch,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            height: 280,
            child: LyricsPanel(
              path: '/missing-embedded-song.mp3',
              positions: const Stream.empty(),
              onClose: onClose,
              onGoogleSearch: onGoogleSearch,
              onSearch: onSearch,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 12));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('embedded search buttons are ordered and do not close lyrics', (
    tester,
  ) async {
    var closed = 0;
    var searches = 0;
    await _pumpMissingLyrics(
      tester,
      onClose: () => closed++,
      onGoogleSearch: () => searches++,
      onSearch: () {},
    );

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
    expect(searches, 1);
    expect(closed, 0);
    await tester.tap(find.text(labels[2]));
    expect(closed, 0);

    final panel = tester.getRect(find.byType(LyricsPanel));
    await tester.tapAt(panel.topLeft + const Offset(6, 6));
    expect(closed, 1);
  });

  testWidgets(
    'embedded lyrics without search callbacks show only the message',
    (tester) async {
      await _pumpMissingLyrics(tester, onClose: () {});
      expect(find.text('歌詞が見つかりません'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(TextButton), findsNothing);
      expect(find.text('お好みの方法で歌詞を探せます。'), findsNothing);
    },
  );
}
