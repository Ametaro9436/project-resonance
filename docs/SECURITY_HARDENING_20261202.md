# Security hardening — 2026-12-02 JST

- PR #22 was open and its head matched `docs/release-audit-continuation` at `e7d55082eebdff5283a0d8edd0ed0320228290ca`.
- Reviewed the project and evidence-repository working rules and the audit ledger. Evidence snapshot `4642d29319de14b6b5e76b7ec6cc9b1c65ed1f8e` includes the handover and latest TONEXA-007 request and report. License and APK audits remain separate.
- Retained the existing local media-session commit `a1327126b58d06e91c02c17f728ee9ac5d181896`. Reviewed the diff and retained logs showing 42 tests, successful Java compile and debug manifest merge, and 15 findings in the non-fatal analysis.

| Local commit | Reason and scope | Evidence |
| --- | --- | --- |
| `a9cb8c4` | Pin first-party workflow references at the commit behind each previously used upstream tag. Remove the obsolete Guava POM commit/push job while retaining read-only evidence checks and uploads. | YAML parses, every direct reference uses a full SHA, jobs inherit read-only contents, five saved POM hashes match. Inspected the pinned Flutter composite. Its optional nested cache action uses a tag and both cache steps are disabled with current inputs. GitHub Actions execution pending. |
| `b37da49`, `7a521eb` | Check the local music folder boundary, bound lyrics reads, and constrain exports to the canonical app-cache staging file and the picker-returned content URI. | Tests cover path components, UTF-8 and input limits, and restore path matching. Android compiles. Canonical validation here covers the export staging path. MediaStore path checks are lexical and do not resolve every filesystem alias or link. A file picker may stage the input before Dart's size limit applies. |
| `51ef5b7`, `7a521eb` | Keep typed diagnostic metrics, remove free text and identifiers, and place new shareable logs in a separate cache location. Suppress the local plugin's scan path and playlist name in Logcat. | Redaction test passes. Existing on-device logs are excluded from new shares and remain on disk. OS-level diagnostic capture and the Android share sheet remain unverified. |
| `9ac34c9` | Exclude app data from Android automatic backup and transfer, and explain that the existing manual lyrics backup contains lyrics and paths. | Read and checked both backup XML files and the merged debug manifest. User-selected manual destinations can still be synced by their provider. OEM transfer behavior and save/restore need device checks. |
| `ad96094` | Request the applicable read permission and remove obsolete generic write permission. | Merged manifest declares READ_EXTERNAL_STORAGE through API 32 and READ_MEDIA_AUDIO, with no WRITE_EXTERNAL_STORAGE. Vendored Kotlin and application Kotlin compiled. Permission dialogs and behavior require a device test. |
| `aa67783` | Ask before sending title and artist to Google, and omit the album name. | Static analysis passes. Browser cancellation and actual request query need device verification. |

Flutter 3.47.8 resolved the unchanged lockfile. The full test suite passed 46 tests, including four new tests. CI-style analysis passed with one existing warning and 14 informational findings. Android tasks `:audio_service:compileDebugJavaWithJavac`, `:app:processDebugResources`, and `:app:compileDebugKotlin` passed with the workspace JDK 17. The merged debug manifest reports minimum API 24 and the private notification deletion receiver. No APK was built for this pass.

## Device checks pending

1. On Pixel and a representative pre-API 33 device, check Bluetooth play/pause and rapid previous/next, notification and lock-screen controls, background playback through screen-off and app return, and system media resumption. Empty browser results can affect OEM resume/discovery.
2. Dismiss a notification through system UI in an eligible playback state and confirm the previous stop behavior. Confirm that the app's queue still adds, removes, reorders, seeks, and resumes.
3. Test read permission allow/deny/revoke on API 24–32 and 33+, and foreground playback on API 34+. Check lyrics sidecars, valid and oversized imports, document-picker save/cancel, legacy JSON restore, and diagnostic share.
4. Check cloud backup and device transfer separately on supported versions, including OEM behavior. Confirm Google search cancellation and the expected query after consent.

Secure media transport and queue publication remain intentional. Source and compilation tests do not establish the behavior of a real Android controller. Release and license gates remain open.
