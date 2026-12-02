import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'artwork_image_cache.dart';
import 'lyrics_panel.dart';

class NowPlayingPanel extends StatelessWidget {
  const NowPlayingPanel({
    super.key, required this.song, required this.showLyrics,
    required this.lyricsRevision, required this.positions,
    required this.currentPosition, required this.onLyricsDiagnostic,
    required this.onShowLyrics, required this.swipeRegion,
    required this.utilityButton, required this.onFullLyrics,
    required this.sleepTimerActive, required this.onSleepTimer,
    required this.shuffleEnabled, required this.onShuffle,
    required this.repeatMode, required this.onRepeat,
    required this.seekBar, required this.queueEmpty,
    required this.onPrevious, required this.onNext,
    required this.onPointer, required this.loadingTrack,
    required this.onTogglePlayback, required this.playerStates,
    required this.audioInfo, required this.error,
  });
  final SongModel? song;
  final bool showLyrics, sleepTimerActive, shuffleEnabled, queueEmpty, loadingTrack;
  final int lyricsRevision;
  final Stream<Duration> positions;
  final Duration Function() currentPosition;
  final void Function(Map<String, Object?>) onLyricsDiagnostic;
  final ValueChanged<bool> onShowLyrics;
  final Widget Function(Widget) swipeRegion;
  final Widget Function({required IconData icon, required String label, required bool active, required VoidCallback onPressed}) utilityButton;
  final VoidCallback onFullLyrics, onSleepTimer, onShuffle, onRepeat, onPrevious, onNext, onTogglePlayback;
  final AudioServiceRepeatMode repeatMode;
  final Widget Function() seekBar;
  final void Function(String, String, PointerEvent) onPointer;
  final Stream<PlayerState> playerStates;
  final String audioInfo;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final song = this.song;

    if (song == null) {
      return const Center(child: Text('曲を選択してください'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final availableHeight = constraints.maxHeight;

        final widthBasedSize = (width - 48).clamp(160.0, 500.0).toDouble();
        final heightBasedSize =
            (availableHeight - 414).clamp(160.0, 500.0).toDouble();

        final coverSize = min(widthBasedSize, heightBasedSize);

        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
          child: Column(
            children: [
              const SizedBox(height: 4),

              showLyrics
                  ? SizedBox(
                      width: coverSize,
                      height: coverSize,
                      child: LyricsPanel(
                        key: ValueKey(song.data),
                        path: song.data,
                        reloadToken: lyricsRevision,
                        positions: positions,
                        currentPosition: currentPosition,
                        onDiagnostic: (fields) => onLyricsDiagnostic({...fields, 'songId': song.id}),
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
                    borderRadius: BorderRadius.circular(2),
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

              const SizedBox(height: 10),

              Row(
                children: [
                  utilityButton(icon: Icons.lyrics_outlined, label: '全画面歌詞', active: showLyrics, onPressed: onFullLyrics),
                  utilityButton(icon: Icons.timer_outlined, label: 'スリープタイマー', active: sleepTimerActive, onPressed: onSleepTimer),
                  const Spacer(),
                  utilityButton(icon: Icons.shuffle, label: 'シャッフル', active: shuffleEnabled, onPressed: onShuffle),
                  utilityButton(icon: repeatMode == AudioServiceRepeatMode.one ? Icons.repeat_one : Icons.repeat, label: repeatMode == AudioServiceRepeatMode.one ? '1曲リピート' : repeatMode == AudioServiceRepeatMode.all ? '全曲リピート' : 'リピートOFF', active: repeatMode != AudioServiceRepeatMode.none, onPressed: onRepeat),
                ],
              ),

              const SizedBox(height: 4),

              swipeRegion(SizedBox(
                width: double.infinity,
                child: Text(
                song.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 23,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ))),

              const SizedBox(height: 4),

              swipeRegion(SizedBox(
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
                      fontSize: 17,
                    ),
                  ),
                  if (song.album != null && song.album!.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      song.album!,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade300,
                        fontSize: 14,
                      ),
                    ),
                  ],
                 ],
              ))),

              const SizedBox(height: 10),
              seekBar(),
              const SizedBox(height: 14),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: '前の曲',
                    onPressed: queueEmpty ? null : onPrevious,
                    icon: const Icon(Icons.skip_previous_rounded),
                    iconSize: 38,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 28),
                  SizedBox(
                    width: 76,
                    height: 76,
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (event) =>
                          onPointer(
                        'nowPlaying',
                        'down',
                        event,
                      ),
                      onPointerUp: (event) => onPointer(
                        'nowPlaying',
                        'up',
                        event,
                      ),
                      onPointerCancel: (event) =>
                          onPointer(
                        'nowPlaying',
                        'cancel',
                        event,
                      ),
                      child: FilledButton(
                        onPressed: loadingTrack
                            ? null
                            : onTogglePlayback,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFCBB8FF),
                          foregroundColor: const Color(0xFF21172F),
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
                    iconSize: 38,
                    color: Colors.white,
                  ),
                ],
              ),

              Expanded(child: swipeRegion(const SizedBox.expand())),
              swipeRegion(SizedBox(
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
              ))),

              Expanded(child: swipeRegion(const SizedBox.expand())),
              const SizedBox(height: 14),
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
        );
      },
    );
  }

}
