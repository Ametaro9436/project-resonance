import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:my_music_player/music_audio_handler.dart';

void main() {
  test('PLAY is redundant while playing in a nonterminal state', () {
    for (final state in [
      ProcessingState.loading,
      ProcessingState.buffering,
      ProcessingState.ready,
    ]) {
      expect(
        shouldIgnoreExternalPlay(playing: true, processingState: state),
        isTrue,
        reason: state.name,
      );
    }
  });

  test('PLAY still dispatches when paused, idle, or completed', () {
    for (final state in ProcessingState.values) {
      expect(
        shouldIgnoreExternalPlay(playing: false, processingState: state),
        isFalse,
        reason: state.name,
      );
    }
    for (final state in [ProcessingState.idle, ProcessingState.completed]) {
      expect(
        shouldIgnoreExternalPlay(playing: true, processingState: state),
        isFalse,
        reason: state.name,
      );
    }
  });

  test('PAUSE is redundant only when not playing and not loading', () {
    expect(
      shouldIgnoreExternalPause(playing: false, loadingTrack: false),
      isTrue,
    );
    expect(
      shouldIgnoreExternalPause(playing: false, loadingTrack: true),
      isFalse,
    );
    for (final loading in [false, true]) {
      expect(
        shouldIgnoreExternalPause(playing: true, loadingTrack: loading),
        isFalse,
      );
    }
  });
}
