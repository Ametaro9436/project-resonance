# Vendored notes (Tonexa-local)

This is a vendored copy of the upstream pub.dev package
`on_audio_query_plus_android` version 1.3.0, with one Tonexa-local
modification. It is not the unmodified upstream package.

- Upstream package: https://pub.dev/packages/on_audio_query_plus_android/versions/1.3.0
- Upstream archive: https://pub.dev/api/archives/on_audio_query_plus_android-1.3.0.tar.gz
- Archive SHA-256: af4d8115c2e9b083da9d9a0b454397a88b9f0bf57b1eaebb0ae3e4b501c5599b
- Homepage: https://github.com/TalebRafiepour/on_audio_query/tree/main/packages/on_audio_query_plus_android
- License: LICENSE (BSD 3-Clause)
- Copyright (c) 2022, Lucas Josino

## Modification

Modified file:
`android/src/main/kotlin/com/lucasjosino/on_audio_query/controllers/PermissionController.kt`

- On Android 13 (TIRAMISU) and above,
  `Manifest.permission.READ_MEDIA_IMAGES` was removed from the
  permission array; only `READ_MEDIA_AUDIO` is requested.
- The `shouldShowRequestPermissionRationale` check was generalized
  from `permissions[0] || permissions[1]` to
  `permissions.any { ... }`.
- No change to the license text or copyright notice.

Muse's phase-4 comparison reported that all other shared files were byte-identical to the upstream archive above, before this note was added.
A `pubspec.lock` (6,381 bytes) exists only in this local copy; it is
not part of the published pub.dev archive.

## Verification

The upstream archive SHA-256 above matches the pub.dev API
`archive_sha256` value. Path dependencies have no sha256 recorded in
the app's `pubspec.lock`, so this note and the audit evidence
(`comparison-manifest.json`) are the local record of the vendored
copy's identity. The introducing commit has not been identified.

## Tonexa library read permission (2026-12-02)

`PermissionController.kt` requests only `READ_MEDIA_AUDIO` on API 33+
and only `READ_EXTERNAL_STORAGE` on older supported versions. The existing
activity, retry and result handling is retained. Tonexa saves playlists in app
storage and exports lyrics through the system document picker.

`OnAudioQueryPlugin.kt` omits the scan path from Logcat.
`PlaylistController.kt` omits the user-supplied playlist name.
