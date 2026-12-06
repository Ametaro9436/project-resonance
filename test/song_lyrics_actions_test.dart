import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/lyrics_editor_page.dart';

void main() {
  for (final result in [true, false, null]) {
    testWidgets('lyrics menu returns changed only on save ($result)', (
      tester,
    ) async {
      bool? changed;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  changed = await showSongLyricsActions(
                    context,
                    path: '/missing-test-song.mp3',
                    title: 'Selected track',
                  );
                },
                child: const Text('Open menu'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open menu'));
      await tester.pumpAndSettle();
      expect(find.byType(LyricsEditorPage), findsNothing);
      if (result == null) {
        Navigator.of(tester.element(find.text('歌詞を編集'))).pop();
      } else {
        await tester.tap(find.text('歌詞を編集'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final editor = tester.widget<LyricsEditorPage>(
          find.byType(LyricsEditorPage),
        );
        expect(editor.path, '/missing-test-song.mp3');
        expect(editor.title, 'Selected track');
        Navigator.of(tester.element(find.byType(LyricsEditorPage))).pop(result);
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(changed, result == true);
      // Let the editor's database load timeout expire after closing the route.
      await tester.pump(const Duration(seconds: 12));
    });
  }
}
