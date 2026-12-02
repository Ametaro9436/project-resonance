# Android license reconciliation / Androidライセンス照合
Status: OPEN; not a compliance determination.
Evidence: workflow run 46225330549, artifact 15295766767, SHA-256 8b3a30cc34f405cca2b9bedba907942a600101e6d875f8b0bd61a5cafb642c40 (verified locally), PR head ccb488911e32911083a61b432bf07d69c2492d68, reported checkout 3f6616fd8095413890e4c6ca0fdf6b2979010dc3.
Flutter 3.47.8, Dart 3.13.7, Gradle 9.3.1. Compared releaseRuntimeClasspath text against existing v0.3 audit ZIP and 93-coordinate review matrix. Text parser selects resolved versions after arrows, excludes constraint-only lines and project nodes, deduplicates coordinates. This is not a resolved artifact inventory.
Results: 111 graph coordinates; all 93 matrix coordinates present; 18 graph-only coordinates; zero matrix-only coordinates.
## Graph-only candidates / 追加確認対象
- androidx.annotation:annotation:1.11.0
- androidx.collection:collection:1.4.2
- androidx.datastore:datastore-core-okio:1.2.1
- androidx.datastore:datastore-core:1.2.1
- androidx.datastore:datastore-preferences-core:1.2.1
- androidx.datastore:datastore-preferences:1.2.1
- androidx.datastore:datastore:1.2.1
- androidx.lifecycle:lifecycle-common:2.10.0
- androidx.lifecycle:lifecycle-runtime-ktx:2.10.0
- androidx.lifecycle:lifecycle-runtime:2.10.0
- androidx.lifecycle:lifecycle-viewmodel-savedstate:2.10.0
- androidx.savedstate:savedstate:1.4.0
- com.squareup.okio:okio:3.9.1
- org.jetbrains.kotlinx:kotlinx-coroutines-bom:1.11.0
- org.jetbrains.kotlinx:kotlinx-coroutines-core:1.11.0
- org.jetbrains.kotlinx:kotlinx-serialization-bom:1.7.3
- org.jetbrains.kotlinx:kotlinx-serialization-core:1.7.3
- org.jetbrains.kotlinx:kotlinx-serialization-json:1.7.3
These may be platforms, metadata or variant selectors; verify using resolved component/variant/artifact records before deciding attribution. No license gate closed. Next: compare exact artifact hashes with v0.3, verify upstream license/NOTICE provenance and Flutter SDK evidence, then inspect release APK. / 実ファイルのハッシュ・上流証拠・最終APKの照合は未完了。

## Verified artifact reconciliation / 実ファイル照合結果
Workflow run 46227668640 and normal CI 46227668646 both succeeded for PR head 2d56c2d21f8ddca051e77fbde81c66d471c7263d. Artifact 15296478241 ZIP was downloaded and its SHA-256 verified against GitHub: 3fae228038b103be70f161b1514fb49eb1f115f9ae0de4a18583cbc584380961. ZIP integrity passed. Checkout recorded in artifact: 2e2b3a77f89f301a2112b8a64366fee6df7e4da2. Flutter 3.47.8 / Dart 3.13.7; engine revision cf636b1dfb.
The actual v0.3 ZIP report.json and CSV matrix were opened and compared with resolved-artifacts.json. All 96 artifact records match as a multiset of coordinate, filename and SHA-256; zero differences. All 93 unique artifact coordinates match the 93 CSV coordinates. The 111 resolved module components include the 18 listed above without an artifact in this view. This does not prove they have no licensing obligations.
New inventory reports 29 artifact records with matching top-level archive entry names; old report records 77 with notices. Collection methods differ; do not infer missing notices or equivalence from counts. Review nested archives, POMs and actual license text next. Prior numerical claims are now independently checked for this run; no compliance gate closed.

## Published Maven POM verification / 公開POM原本照合
Audit run 46232228929 and normal CI 46232228927 succeeded at head 89e7cd195e7b2dbb147c6d452784876012d8f00a. Artifact 15298127823 downloaded; ZIP integrity and SHA-256 verified: 668dbc1f4819e732af6c21e1d297a9785ef786ccbc9e5952bce5a0ffd57654e5. Recorded checkout f11112294f2094201762427e3e457835f1f73cad.
All four POM file hashes independently recomputed and matched the artifact manifest:
- failureaccess:1.0.2: 19ebc6f4bdb4edbb3d07b6ee994f846b54ef295582a9b5634719ffa9f31d03b2
- guava:33.0.0-android: d11ef66b08c8012ff7682e0b0bcb72932932470a509d7252803fc621e2c965f6
- guava-parent:26.0-android: f8698ab46ca996ce889c1afc8ca4f25eb8ac6b034dc898d4583742360016cc04
- listenablefuture:9999.0-empty-to-avoid-conflict-with-guava: 18d4b1db26153d4e55079ce1f76bb1fe05cdb862ef9954a88cbcc4ff38b8679b
Published metadata records Apache License 2.0 directly in parent 26.0-android; failureaccess and listenablefuture reference that parent and have no direct license entries. Guava itself references parent 33.0.0-android, which still needs retrieval. Upstream root LICENSE blobs for Guava v33.0.0 and Media3 1.4.1 were independently fetched and matched the tracked LICENSE blobs d645695673349e3947e8e5ae42332d0ac3164cd7. These findings support license identification, not complete attribution or binary provenance. Preserve original POM evidence before artifact expiration; review source notices and final APK separately. No compliance gate closed.

## Guava parent 33 verification
Run 46233213376 and normal CI 46233213385 succeeded. Artifact 15299286272 ZIP integrity and SHA-256 independently verified: ca3d26f5ce791f60937324f2f5f91268cadb73b32576133cfb7bd4f0ca9bee1d. All five POM hashes match the manifest. guava-parent-33.0.0-android.pom SHA-256 5af483b78c49de78c49faedd2a58752784a44c8363f5e25e52e297814c09177a; summary records Apache License 2.0 and guava references this parent. Parent 26 also records Apache 2.0. Original POM preservation and attribution remain open; no release gate closed.

## Muse independent audit / 独立監査証拠
2026-12-01 JST. Muse phase 1–5 evidence is archived in the private repository Ametaro9436/tonexa-audit-evidence, evidence/2026-11-30-run-46269402224/, snapshot 4cd73c0f. ChatGPT retrieved verification-report.md and the phase5/tonexa-required-fixes.md report; the results below are attributed to Muse, not a fresh ChatGPT binary recomputation.
- Run 46269402224, head bc05fb26f947f57b6be05e4da4ea028609840dc2, merge cea4d64b04af5bac91e2f91a2554aacb487c492a. Artifact 15313797324: SHA-256 407f69f469f52c2359c44f197414e054f35b5b46d27cf915c7b1155d2fbdc30b. Baseline 15313213319: d411e79dc007d8db64014832f71787a5641c57236f3083b9e59632b5308af4fc. Both reported preserved and reverified.
- Independent counts: 96 records, 93 unique coordinates/files, 111 graph coordinates, 18 graph-only. 82 original POMs matched upstream; 31 additional POMs retrieved, 113 total including two Guava parents. 93/93 binary SHA-256 matches. 95 nested archives inspected. Graph-only does not establish absence of licensing obligations.
- POM declarations: 103 direct Apache-2.0, 3 inherited Apache-2.0, 1 BSD-3-Clause, 4 io.flutter without declaration. GPG: 97 good, 25 valid signatures with expired keys, 84 unavailable; two non-Google publisher keys remain unconfirmed. No signature failure reported; authenticity not fully established.
- Dart: 113 hosted hash matches, 2 path and 5 SDK dependencies; dbus MPL-2.0 (weak copyleft), unmodified, Android inclusion pending APK evidence. Two local plugin modifications identified. Flutter engine third-party originals obtained including dawn/libjxl; generated-list attribution discrepancies unresolved.
- Required follow-up: supplement distributed DataStore protobuf BSD attribution, Android native license/notice coverage, Dart secondary licenses, local plugin license retention; record changes. Use phase5/tonexa-required-fixes.md and release-apk-license-checklist.md (53 checks). Check upstream NOTICE obligations rather than infer absence from archive entries alone. v0.3 CSV reproduction remains unavailable to Muse. Final CI, security, APK, independent review and device verification remain open. No compliance or release gate closed.

## Phase 6 and implementation follow-up (2026-12-01 JST)
ChatGPT retrieved Muse's final TONEXA-006 report (evidence repo commit c558123b, blob 757eb1c57f7296acf9690f0f6899c7fedb9d2970), fixed project head b0651003ba03703ca952d88b27e25a5ea07ad18b. Muse reports 240 evidence files saved, 40/40 binary blob matches, and re-fetch checks for seven reports plus manifest and AGENTS. This is report verification, not independent recomputation of all files by ChatGPT.
- D-1a: Muse independently confirmed exact 1732-byte protobuf license string, SHA-256 6e5e117324afd944dcf67f36cf329843bc1a92229a8cd9bb573d7a83130fea7d, Android-only. CI/UI/APK pending.
- Android attribution pack: phase6/android-attribution-pack.md and .tsv, 111 graph coordinates reused from phase 1; current graph and shipped artifacts must be reconciled. Apache text identical across 27 copies per Muse. Original NOTICE obligations remain subject to review.
- Assets: 14 files, brand terms undetermined; five non-Android platform trees 104 files, 95 standard templates, 2 modified templates, 7 tool-generated, 0 custom additions per Muse. Default icons/identifiers and resolved iOS Pods remain open.
- dawn/libjxl: generated list header provenance identified; libjxl skia package source and attribution selection remain open. Engine revision belongs to flutter/flutter per Muse.
- Local plugin documentation implemented: f207f9961edc17b7a30eada65fc675e9356bde1c, b18b444af4d0e9477825f95bd2305be823b2e994, 3cffceb8e28f21304751245d51f80f3d0e531969. Both VENDORED-NOTES.md files and THIRD_PARTY_NOTICES.txt re-fetched and matched; original license headers checked. APK notice inclusion remains open.
No release gate closed. Next: implement Android attribution and Dart secondary notices, then security and final verification.

## Supplemental license implementation (2026-12-01 JST)
- Android Apache registration: ddb8be74f28710615233062a3889cdd0cfe346bf, 106 POM-declared coordinates (103 direct, 3 inherited), exact saved 10175-byte embedded license text, Android only. Graph-only entries included provisionally; individual notices and final distribution scope remain open.
- Dart supplemental registration: 8a45790b511baa78153756464d6cba45685801d2, archive 4.7.1 (6176 bytes, evidence blob 929ba3bdcdb11f21311d26b7f83a14450492de54), image 4.13.1 (8488 bytes, de6cadd06bcd59a234f8be7c5e8fa99188192492), mime 2.1.0 (25479 bytes, 9c59479d6554b399806d96fb5e328a45777df6c8). Re-fetched source matched saved evidence texts exactly. Independent upstream SHA-256 recomputation remains open.
- Retrieved remaining evidence originals at c558123b: characters Wikipedia CC BY-SA 3.0 (21130 bytes, d6e56c1e23ec78d3c626dc677591b181c5eddbde), crypto Wycheproof Apache (11357 bytes, 7a4a3ea2424c09fbe48d455aed1eaa94d9124835), just_audio combined LICENSE (12644 bytes, 6948574d772224b8a5146227410bd8525f28d79b). Scope of first two and actual NOTICES.Z coverage remain open; no blanket package relicensing inferred.
- CI runs 46543098164 and 46543098294 observed in progress for 8a45790b. No APK inspection or release gate closure.
