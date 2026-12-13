import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/artwork_image_cache.dart';
import 'package:my_music_player/lyrics_panel.dart';
import 'package:my_music_player/now_playing_panel.dart';
import 'package:my_music_player/player_utility_layout.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';

void main() {
  _testLyricsLayout();
  testWidgets('audio format starts visible when the player has room', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const audioInfo = 'FLAC · 24-bit · 96 kHz';
    final height = ValueNotifier(680.0);
    addTearDown(height.dispose);
    Widget player(PlayerUtilityLayout layout) => MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(viewPadding: EdgeInsets.only(top: 24)),
        child: Align(
          alignment: Alignment.topCenter,
          child: ValueListenableBuilder<double>(
            valueListenable: height,
            builder: (_, viewportHeight, child) =>
                SizedBox(width: 393, height: viewportHeight, child: child),
            child: Material(
              child: NowPlayingPanel(
                song: SongModel({
                  '_id': 42,
                  '_data': '/example.flac',
                  'title': 'Example',
                  'artist': 'Artist',
                  'album': 'Album',
                }),
                showLyrics: false,
                utilityLayout: layout,
                lyricsRevision: 0,
                positions: const Stream.empty(),
                currentPosition: () => Duration.zero,
                onLyricsDiagnostic: (_) {},
                onShowLyrics: (_) {},
                swipeRegion: (child) => child,
                utilityButton: ({
                  required icon,
                  required label,
                  required active,
                  required onPressed,
                }) => SizedBox(width: 60, height: 48, child: Icon(icon)),
                onFullLyrics: () {},
                sleepTimerActive: false,
                onSleepTimer: () {},
                shuffleEnabled: false,
                onShuffle: () {},
                repeatMode: AudioServiceRepeatMode.none,
                onRepeat: () {},
                seekBar: () =>
                    const SizedBox(key: ValueKey('seek-and-times'), height: 64),
                queueEmpty: false,
                onPrevious: () {},
                onNext: () {},
                onPointer: (_, _, _) {},
                loadingTrack: false,
                onTogglePlayback: () {},
                playerStates: const Stream.empty(),
                audioInfo: audioInfo,
                error: null,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(player(const PlayerUtilityLayout()));

    final scrollView = find.byType(SingleChildScrollView);
    final audioFormat = find.text(audioInfo);
    final cover = find.byType(CachedArtworkWidget);
    expect(tester.getSize(cover), const Size.square(314));
    expect(tester.getTopLeft(cover).dy, 24);
    final play = find.byType(FilledButton);
    final seek = find.byKey(const ValueKey('seek-and-times'));
    expect(tester.getSize(play), const Size.square(88));
    for (final label in ['前の曲', '次の曲']) {
      final button = find.byTooltip(label);
      expect(tester.getSize(button), const Size(52, 48));
      final iconButton = tester.widget<IconButton>(
        find.ancestor(of: button, matching: find.byType(IconButton)),
      );
      expect(iconButton.iconSize, 40);
    }
    expect(tester.getBottomLeft(play).dy, lessThan(tester.getTopLeft(seek).dy));
    expect(
      tester.getBottomLeft(seek).dy,
      lessThan(tester.getTopLeft(audioFormat).dy),
    );
    expect(680 - tester.getBottomLeft(audioFormat).dy, inInclusiveRange(0, 36));

    height.value = 780;
    await tester.pump();
    expect(tester.getSize(cover), const Size.square(377));
    expect(780 - tester.getBottomLeft(audioFormat).dy, inInclusiveRange(0, 36));

    final reordered = const PlayerUtilityLayout()
        .move(3, 0)
        .remove(PlayerUtility.shuffle);
    await tester.pumpWidget(player(reordered));
    expect(find.byIcon(Icons.shuffle), findsNothing);
    expect(
      tester.getCenter(find.byIcon(Icons.repeat)).dx,
      lessThan(tester.getCenter(find.byIcon(Icons.lyrics_outlined)).dx),
    );

    var hidden = reordered;
    for (final button in PlayerUtility.values) {
      hidden = hidden.remove(button);
    }
    await tester.pumpWidget(player(hidden));
    expect(find.byIcon(Icons.repeat), findsNothing);
    expect(find.byIcon(Icons.lyrics_outlined), findsNothing);
    expect(find.byIcon(Icons.timer_outlined), findsNothing);
    expect(
      tester.getTopLeft(find.text('Example')).dy -
          tester.getBottomLeft(cover).dy,
      lessThan(32),
    );
    await tester.pumpWidget(player(const PlayerUtilityLayout()));

    height.value = 450;
    await tester.pump();
    expect(tester.getSize(cover), const Size.square(160));
    expect(tester.getBottomLeft(audioFormat).dy, greaterThan(450));
    await tester.drag(scrollView, const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(audioFormat).dy, lessThanOrEqualTo(450));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(artworkImageCache.requestTimeout);
  });
}

void _testLyricsLayout() {
  for (final scale in [1.0, 2.0]) {
    for (final album in [null, 'アルバム名']) {
      for (final toolCount in [0, 4]) {
        testWidgets(
          'lyrics controls fit at scale $scale, album $album, $toolCount tools',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(800, 900);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetPhysicalSize);
            const viewportHeight = 620.0;
            const info = 'FLAC 24bit/96kHz ~3187 kbps';
            await tester.pumpWidget(
              MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(
                    textScaler: TextScaler.linear(scale),
                    viewPadding: const EdgeInsets.only(top: 24),
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: 320,
                      height: viewportHeight,
                      child: Material(
                        child: NowPlayingPanel(
                          song: SongModel({
                            '_id': 42,
                            '_data': '/missing-layout-test.flac',
                            'title': 'Example',
                            'artist': 'Artist',
                            'album': album,
                          }),
                          showLyrics: true,
                          utilityLayout: toolCount == 4
                              ? const PlayerUtilityLayout()
                              : PlayerUtilityLayout.fromTools([]),
                          lyricsRevision: 0,
                          positions: const Stream.empty(),
                          currentPosition: () => Duration.zero,
                          onLyricsDiagnostic: (_) {},
                          onShowLyrics: (_) {},
                          swipeRegion: (child) => child,
                          utilityButton: ({
                            required icon,
                            required label,
                            required active,
                            required onPressed,
                          }) => SizedBox(width: 60, height: 48, child: Icon(icon)),
                          onFullLyrics: () {},
                          sleepTimerActive: false,
                          onSleepTimer: () {},
                          shuffleEnabled: false,
                          onShuffle: () {},
                          repeatMode: AudioServiceRepeatMode.none,
                          onRepeat: () {},
                          seekBar: () => const SizedBox(
                            key: ValueKey('lyrics-seek'),
                            height: 64,
                          ),
                          queueEmpty: false,
                          onPrevious: () {},
                          onNext: () {},
                          onPointer: (_, _, _) {},
                          loadingTrack: false,
                          onTogglePlayback: () {},
                          playerStates: const Stream.empty(),
                          audioInfo: info,
                          error: null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pump(const Duration(seconds: 12));
            await tester.pumpAndSettle();

            expect(find.byType(LyricsPanel), findsOneWidget);
            expect(
              tester.getBottomLeft(find.text(info)).dy,
              lessThanOrEqualTo(viewportHeight),
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
