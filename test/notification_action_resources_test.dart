import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'the release shrinker keeps the current playback notification icons',
    () {
      final keepXml = File('android/app/src/main/res/raw/keep.xml')
          .readAsStringSync();
      final directive = RegExp(r'tools:keep="([^"]+)"').firstMatch(keepXml);
      expect(directive, isNotNull);
      final keptResources = directive!
          .group(1)!
          .split(',')
          .map((s) => s.trim());
      expect(
        keptResources,
        containsAll([
          '@drawable/ic_stat_tonexa',
          for (final control in [
            MediaControl.play,
            MediaControl.pause,
            MediaControl.skipToNext,
            MediaControl.skipToPrevious,
          ])
            '@${control.androidIcon}',
        ]),
      );
    },
  );
}
