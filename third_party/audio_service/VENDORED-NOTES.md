# Vendored notes (Tonexa-local)

This is a vendored copy of the upstream pub.dev package `audio_service`
version 0.18.19, with Tonexa-local modifications. It is not the
unmodified upstream package.

- Upstream package: https://pub.dev/packages/audio_service/versions/0.18.19
- Upstream archive: https://pub.dev/api/archives/audio_service-0.18.19.tar.gz
- Archive SHA-256: 95f3267f3449eb5cf71c8fcf1d556f57af1e898e2dc5815fb168d1843653edb7
- Repository: https://github.com/ryanheise/audio_service/tree/minor/audio_service
- License: LICENSE (MIT)
- Copyright (c) 2018-2021 Ryan Heise and the project contributors.

## Existing playback modification

Modified file: `android/src/main/java/com/ryanheise/audioservice/AudioService.java`

- Diagnostic logging (`Log.d "MusicMediaDiag"`) added in `onPlay`,
  `onPause`, `onSkipToNext`, `onSkipToPrevious` and `onMediaButtonEvent`.
- Media-button handling change: within 100 ms after
  `KEYCODE_MEDIA_NEXT` or `KEYCODE_MEDIA_PREVIOUS`, `KEYCODE_MEDIA_PLAY`
  is suppressed (logged as `SUPPRESSED_PLAY_AFTER_SKIP`);
  `KEYCODE_MEDIA_PAUSE` calls `onPause()` directly.
- No change to the license text or copyright notice.

Muse's earlier phase-4 comparison reported that the other shared files were byte-identical to the upstream archive at that time.
The `example/` directory (152 files) from the upstream archive was
omitted from this vendored copy.

## Verification

The upstream archive SHA-256 above matches the pub.dev API
`archive_sha256` value. Path dependencies have no sha256 recorded in
the app's `pubspec.lock`, so this note and the audit evidence
(`comparison-manifest.json`) are the local record of the vendored
copy's identity. The introducing commit has not been identified.

## Android media access control

- `AudioService.java` retains session discovery with empty browser results and
  preserves standard transport controls and queue publication. Browser requests,
  queue mutation, and caller-supplied media IDs, searches, or URIs are no longer
  forwarded to the Dart handler. Public custom actions are limited to the
  existing stop, fast-forward, and rewind transport actions.
- `AudioServicePlugin.java` removes the corresponding Android-to-Dart generic
  custom action callback. The app still invokes internal actions directly on
  its Dart handler.
- `MediaButtonReceiver.java` now delegates only to AndroidX media-button
  handling. The new `NotificationDeleteReceiver.java` receives the notification
  delete callback via an explicit immutable pending intent on API 23 and above.
  The Tonexa app manifest declares it with `android:exported="false"`.
- The existing Bluetooth skip/play handling and diagnostic logging are retained.
  The MIT license and copyright notice are unchanged.

## Generic media-button multi-click (track-ab)

`AudioService.java` and `MediaButtonClickCounter.java` group HEADSETHOOK and
MEDIA_PLAY_PAUSE down events with a 300 ms interval after each distinct press.
One press toggles playback, two skip forward, and three skip back immediately
on the third press. Repeats and key-up events do not count. The service cancels
pending confirmation on destruction. Dedicated transport keys retain their
existing paths, including notification bypass keys and PLAY suppression.

## Android notification artwork (track-ae)

`AudioServicePlugin.java` processes incoming MediaItem updates in order on a
shared background executor. This prevents artwork decode for an older item
from overtaking the metadata update for a newer item.
