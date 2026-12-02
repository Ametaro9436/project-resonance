# Independent research cross-check / 独立調査照合

2026-11-29. Input: founder-shared Gemini report No.001. Research leads only; external URLs have not been independently verified in this pass.

Checked repository main THIRD_PARTY_NOTICES.txt and pubspec.lock. The inventory records 93 resolved external artifacts and 121 Dart package sections; original audit ZIP not inspected in this pass.

- Flutter/Dart: lock constraints Dart >=3.13.7 <4.0.0, Flutter >=3.44.0 are not exact build versions. Obtain exact framework/engine/Dart revisions and bundled notices; verify SDK packages missing standalone licenses.
- Guava: existing inventory records guava 33.0.0-android, failureaccess 1.0.2 and listenablefuture 9999.0-empty-to-avoid-conflict-with-guava. Reuse existing evidence. Gemini's AOSP Guava tag is not proof of exact Maven artifact provenance.
- Media3: reuse existing version-specific evidence; verify resolved archives and final distribution. Third-party Maven index is not primary evidence.
- MPL: pubspec.lock records hosted transitive dbus 0.8.0, SHA256 f7db8504e715b835f5ebe5fe74604ccd961d504c73389a5d8e81bafc2e2f3612. Determine Android target inclusion, modifications and applicable source availability under MPL 2.0 section 3.2. Lock presence alone does not prove inclusion.
- APK: Flutter license viewer and debug NOTICES.Z do not prove complete release attribution. Inspect exact release artifact and distribution documents.

Research leads: https://www.mozilla.org/MPL/2.0/ ; https://www.apache.org/licenses/LICENSE-2.0 ; https://github.com/dart-lang/sdk/blob/main/LICENSE ; https://api.flutter.dev/flutter/material/showLicensePage.html . Pin exact revisions where applicable.

No release gate closed by this cross-check. Next: recover original artifact evidence or reproduce exact resolved artifact inventory; reconcile missing notices and target-specific dependencies before security and release APK review.
