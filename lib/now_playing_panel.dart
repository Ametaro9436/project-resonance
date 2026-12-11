import 'dart:math';

import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';

import 'artwork_image_cache.dart';
import 'lyrics_panel.dart';
import 'player_visual_style.dart';
import 'player_utility_layout.dart';

class NowPlayingPanel extends StatelessWidget {
  const NowPlayingPanel({
    super.key,
    required this.song,
    required this.showLyrics,
    required this.lyricsRevision,
    required this.positions,
    required this.currentPosition,
    required this.onLyricsDiagnostic,
    required this.onShowLyrics,
    required this.swipeRegion,
    required this.utilityButton,
    this.utilityLayout = const PlayerUtilityLayout(),
    required this.onFullLyrics,
    this.onGoogleLyricsSearch,
    this.onInAppLyricsSearch,
    required this.sleepTimerActive,
    required this.onSleepTimer,
    required this.shuffleEnabled,
    required this.onShuffle,
    required this.repeatMode,
    required this.onRepeat,
    this.onEditLyrics,
    this.onAppearance,
    this.onQueue,
    this.onSearch,
    this.onSettings,
    required this.seekBar,
    required this.queueEmpty,
    required this.onPrevious,
    required this.onNext,
    required this.onPointer,
    required this.loadingTrack,
    required this.onTogglePlayback,
    required this.playerStates,
    required this.audioInfo,
    required this.error,
  });
  final SongModel? song;
  final bool showLyrics,
      sleepTimerActive,
      shuffleEnabled,
      queueEmpty,
      loadingTrack;
  final int lyricsRevision;
  final ValueChanged<SongModel>? onEditLyrics;
  final VoidCallback? onAppearance, onQueue, onSearch, onSettings;
  final ValueChanged<SongModel>? onGoogleLyricsSearch;
  final ValueChanged<SongModel>? onInAppLyricsSearch;
  final Stream<Duration> positions;
  final Duration Function() currentPosition;
  final void Function(Map<String, Object?>) onLyricsDiagnostic;
  final ValueChanged<bool> onShowLyrics;
  final Widget Function(Widget) swipeRegion;
  final Widget Function({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback? onPressed,
  })
  utilityButton;
  final PlayerUtilityLayout utilityLayout;
  final VoidCallback onFullLyrics,
      onSleepTimer,
      onShuffle,
      onRepeat,
      onPrevious,
      onNext,
      onTogglePlayback;
  final AudioServiceRepeatMode repeatMode;
  final Widget Function() seekBar;
  final void Function(String, String, PointerEvent) onPointer;
  final Stream<PlayerState> playerStates;
  final String audioInfo;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final song = this.song;

    if (song == null) {
      return const Center(child: Text('曲を選択してください'));
    }

    final visibleButtons = utilityLayout.order;
    return LayoutBuilder(
      builder: (context, constraints) {
        final topInset = MediaQuery.viewPaddingOf(context).top;
        final topPadding = topInset + (showLyrics ? 48 : 0);
        final coverGutters = showLyrics ? 48 : 16;
        // Reserve room for the controls below the cover. On a short screen
        // the minimum cover size takes priority and the controls can scroll.
        final reservedHeight = showLyrics ? 414.0 : topInset + 342;
        final widthBasedSize = (constraints.maxWidth - coverGutters)
            .clamp(160.0, 500.0)
            .toDouble();
        final heightBasedSize = (constraints.maxHeight - reservedHeight)
            .clamp(160.0, 500.0)
            .toDouble();
        final coverSize = min(widthBasedSize, heightBasedSize);
        // Share surplus height across the player sections. Keep a compact
        // minimum layout so the controls can scroll on short screens.
        final extraGap = showLyrics
            ? 0.0
            : ((constraints.maxHeight - topPadding - coverSize - 354) / 5)
                  .clamp(0.0, 20.0)
                  .toDouble();

        return SingleChildScrollView(
          padding: EdgeInsets.only(top: topPadding, bottom: 12),
          child: Column(
            children: [
              showLyrics
                  ? SizedBox(
                      width: coverSize,
                      height: coverSize,
                      child: LyricsPanel(
                        key: ValueKey(song.data),
                        path: song.data,
                        reloadToken: lyricsRevision,
                        onGoogleSearch: onGoogleLyricsSearch == null
                            ? null
                            : () => onGoogleLyricsSearch!(song),
                        onSearch: onInAppLyricsSearch == null
                            ? null
                            : () => onInAppLyricsSearch!(song),
                        positions: positions,
                        currentPosition: currentPosition,
                        onDiagnostic: (fields) =>
                            onLyricsDiagnostic({...fields, 'songId': song.id}),
                        onClose: () => onShowLyrics(false),
                      ),
                    )
                  : swipeRegion(
                      GestureDetector(
                        onTap: () => onShowLyrics(true),
                        child: Container(
                          width: coverSize,
                          height: coverSize,
                          decoration: BoxDecoration(
                            color: const Color(0xFF211D2A),
                            borderRadius: playerArtworkRadius,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: CachedArtworkWidget(
                            id: song.albumId ?? song.id,
                            type: song.albumId == null
                                ? ArtworkType.AUDIO
                                : ArtworkType.ALBUM,
                            size: 500,
                            quality: 100,
                            artworkWidth: coverSize,
                            artworkHeight: coverSize,
                            artworkQuality: FilterQuality.high,
                            artworkFit: BoxFit.cover,
                            artworkBorder: BorderRadius.zero,
                            nullArtworkWidget: const Center(
                              child: Icon(
                                Icons.album_rounded,
                                size: 100,
                                color: Colors.deepPurpleAccent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    if (visibleButtons.isNotEmpty) ...[
                      SizedBox(height: 6 + extraGap),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          for (final button in visibleButtons)
                            switch (button) {
                              PlayerUtility.lyrics => utilityButton(
                                icon: Icons.lyrics_outlined,
                                label: '全画面歌詞',
                                active: showLyrics,
                                onPressed: onFullLyrics,
                              ),
                              PlayerUtility.sleepTimer => utilityButton(
                                icon: Icons.timer_outlined,
                                label: 'スリープタイマー',
                                active: sleepTimerActive,
                                onPressed: onSleepTimer,
                              ),
                              PlayerUtility.shuffle => utilityButton(
                                icon: Icons.shuffle,
                                label: 'シャッフル',
                                active: shuffleEnabled,
                                onPressed: onShuffle,
                              ),
                              PlayerUtility.repeat => utilityButton(
                                icon: repeatMode == AudioServiceRepeatMode.one
                                    ? Icons.repeat_one
                                    : Icons.repeat,
                                label: repeatMode == AudioServiceRepeatMode.one
                                    ? '1曲リピート'
                                    : repeatMode == AudioServiceRepeatMode.all
                                    ? '全曲リピート'
                                    : 'リピートOFF',
                                active:
                                    repeatMode != AudioServiceRepeatMode.none,
                                onPressed: onRepeat,
                              ),
                              PlayerUtility.editLyrics => utilityButton(
                                icon: Icons.edit_note,
                                label: button.label,
                                active: false,
                                onPressed: onEditLyrics == null
                                    ? null
                                    : () => onEditLyrics!(song),
                              ),
                              PlayerUtility.googleLyrics => utilityButton(
                                icon: Icons.open_in_new,
                                label: button.label,
                                active: false,
                                onPressed: onGoogleLyricsSearch == null
                                    ? null
                                    : () => onGoogleLyricsSearch!(song),
                              ),
                              PlayerUtility.inAppLyrics => utilityButton(
                                icon: Icons.manage_search,
                                label: button.label,
                                active: false,
                                onPressed: onInAppLyricsSearch == null
                                    ? null
                                    : () => onInAppLyricsSearch!(song),
                              ),
                              PlayerUtility.appearance => utilityButton(
                                icon: Icons.palette_outlined,
                                label: button.label,
                                active: false,
                                onPressed: onAppearance,
                              ),
                              PlayerUtility.queue => utilityButton(
                                icon: Icons.queue_music_rounded,
                                label: button.label,
                                active: false,
                                onPressed: onQueue,
                              ),
                              PlayerUtility.search => utilityButton(
                                icon: Icons.search,
                                label: button.label,
                                active: false,
                                onPressed: onSearch,
                              ),
                              PlayerUtility.settings => utilityButton(
                                icon: Icons.settings_outlined,
                                label: button.label,
                                active: false,
                                onPressed: onSettings,
                              ),
                            },
                        ],
                      ),
                    ],
                    SizedBox(height: 8 + extraGap),

                    swipeRegion(
                      SizedBox(
                        width: double.infinity,
                        child: Text(
                          song.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 4),

                    swipeRegion(
                      SizedBox(
                        width: double.infinity,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              song.artist ?? 'アーティスト不明',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.grey.shade300,
                                fontSize: 16,
                              ),
                            ),
                            if (song.album != null &&
                                song.album!.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(
                                song.album!,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: const Color(0xFFBDB3CB),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: 6 + extraGap),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: '前の曲',
                          onPressed: queueEmpty ? null : onPrevious,
                          icon: const Icon(Icons.skip_previous_rounded),
                          iconSize: 40,
                          style: IconButton.styleFrom(
                            fixedSize: const Size(52, 48),
                            padding: EdgeInsets.zero,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                          ),
                        ),
                        const SizedBox(width: 28),
                        SizedBox(
                          width: 88,
                          height: 88,
                          child: Listener(
                            behavior: HitTestBehavior.translucent,
                            onPointerDown: (event) =>
                                onPointer('nowPlaying', 'down', event),
                            onPointerUp: (event) =>
                                onPointer('nowPlaying', 'up', event),
                            onPointerCancel: (event) =>
                                onPointer('nowPlaying', 'cancel', event),
                            child: FilledButton(
                              onPressed: loadingTrack ? null : onTogglePlayback,
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: Colors.white,
                                shape: const CircleBorder(),
                                padding: EdgeInsets.zero,
                              ),
                              child: loadingTrack
                                  ? const SizedBox(
                                      width: 26,
                                      height: 26,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : StreamBuilder<PlayerState>(
                                      stream: playerStates,
                                      builder: (context, snapshot) {
                                        final playing =
                                            snapshot.data?.playing ?? false;
                                        return Icon(
                                          playing
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          size: 42,
                                        );
                                      },
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 28),
                        IconButton(
                          tooltip: '次の曲',
                          onPressed: queueEmpty ? null : onNext,
                          icon: const Icon(Icons.skip_next_rounded),
                          iconSize: 40,
                          style: IconButton.styleFrom(
                            fixedSize: const Size(52, 48),
                            padding: EdgeInsets.zero,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 8 + extraGap),
                    seekBar(),
                    SizedBox(height: 8 + extraGap),
                    swipeRegion(
                      SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          child: Text(
                            audioInfo,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFBDBDBD),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ),
                    ),

                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
