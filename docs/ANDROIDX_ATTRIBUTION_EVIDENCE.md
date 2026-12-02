# AndroidX attribution evidence

Audit run 46235612486 and normal CI 46235612489 succeeded. Artifact 15299469410 SHA-256 4dedf24be18690201e5387f750430b21d672c1c7a3f5f493046c76ac2c38fc4b verified; ZIP integrity passed. Checkout fdb6be08ff50b1c1b45da24c4a24973359b47f6b.

28 AndroidX text entries across 28 coordinates were collected; 27 begin with Apache 2.0 text and one with BSD-style redistribution terms. This is preliminary text classification, not complete attribution review. Check copyright holders, nested archives, missing entries, upstream provenance and final notices before closing the gate.

All five published Guava POM originals exist at commit b6e161189af2cc521a2552bde0d1b5de835fb6fd under licenses/android/guava-published-poms. Git blob hashes computed from the downloaded ZIP match the five repository blob hashes. Preservation complete for these five files. The queried PR audit run skipped its write job; the branch nevertheless contains the originals. Do not infer write-job success from this PR run alone.

Next: review AndroidX attribution gaps and exact BSD terms, then SDK and MPL obligations. No release gate closed.

## Published POM verification
Audit run 46236772428 succeeded. Artifact 15300112568 SHA-256 c59224025f8cc0691ec3988910557b8c8ec3ac19d4d4fc83932fc9bbbba5b9b3 independently matched; ZIP integrity passed. All 77 POM files match their recorded SHA-256; 76 declare Apache 2.0 and one BSD-3-Clause. No retrieval errors or missing license declarations. BSD coordinate androidx.datastore:datastore-preferences-external-protobuf:1.2.1; POM SHA-256 7f788df98bec73611b216fb4bea625d91330054222b789e7626a146f86fb2327. Extracted JAR license starts with redistribution terms referring to an above copyright notice; that notice is absent at the beginning. Exact upstream provenance and complete attribution remain open. POM collection complete, permanent preservation of these 77 originals pending; temporary artifact expires 2026-12-06. No compliance gate closed.


## Source evidence preservation — 2026-11-29

User retrieved Gitiles source at commit `03aea68c431abd3fa436e9f8fa9b9cda12f18334`. Both decoded files were independently compared byte-for-byte with the supplied Base64 responses. Saved originals under `licenses/android/androidx-source/03aea68c431abd3fa436e9f8fa9b9cda12f18334/` have matching Git blob IDs.

- build.gradle: SHA-256 `5f762b632103a6019f5e65034e2775e04eec248dde2ee619dad3306e2a7c61f3`; blob `a431d8477a7fb7c1b360e325e5c27ad32a18c68b`.
- libs.versions.toml: SHA-256 `ef4997a5230607211252c85496e45240fbe2323772d6f0450b8507ebfbae6c94`; blob `6e1c61f801a0a069c6d64f8847617ca1caff334c`.
- Local attribution ZIP: 139 entries, ZIP CRC test passed, SHA-256 `65df128b0caba992330dd200a86496f7f78c929fe0dab97efc5276fdeb2c60dd`. Permanent GitHub storage of the ZIP remains pending.

The build source declares repackage(libs.protobufLite), relocation from com.google.protobuf to androidx.datastore.preferences.protobuf, and BSD-3-Clause. The catalog identifies protobuf-javalite 4.28.2. Upstream LICENSE and preliminary attribution are already stored. Direct independent Gitiles retrieval, exact release-commit association, actual Maven JAR inspection, and final APK verification remain open. No release gate is closed by this record.


## Official release history cross-check — 2026-11-29

Independently accessed https://developer.android.com/jetpack/androidx/releases/datastore#1.2.1 and followed its official commit-history link to https://android.googlesource.com/platform/frameworks/support/%2Blog/9c556fd714d249b153cbe3ddce61e9eb43f77ffc..03aea68c431abd3fa436e9f8fa9b9cda12f18334 . The release notes identify DataStore 1.2.1 (March 11, 2026); the linked history ends at the exact commit used for the preserved source files. This establishes the documented release-source association, superseding the earlier open release-history question. It does not establish byte-for-byte binary provenance or reproducibility. Actual Maven JAR inspection, final APK checks, and permanent archive storage remain open.


## Permanent archive preservation — 2026-11-29

User uploaded `licenses/android/tonexa-attribution-evidence.zip` to the audit branch. GitHub returned blob `54dd104c2fafe4ea6b257234b4e9e2d56d385912`, matching the independently calculated local Git blob SHA-1. Local archive size 224081 bytes, 139 entries, CRC test passed, SHA-256 `65df128b0caba992330dd200a86496f7f78c929fe0dab97efc5276fdeb2c60dd`. Archive preservation is complete; Maven JAR inspection and final APK verification remain open. This is not release approval.


## Independent Maven JAR inspection — 2026-11-29

Inspected the user-supplied JAR downloaded from Google Maven without executing it. Size 1050687 bytes; SHA-256 `4f09ba7fca2a073a5c5527a9b637582b93e262c2b6a89977c584d28cea838ebc` matches the prior recorded CI digest. ZIP CRC test passed; 535 entries, 523 class entries, all in `androidx/datastore/preferences/protobuf`. Embedded `META-INF/androidx/datastore/datastore-preferences-external-protobuf/LICENSE.txt` SHA-256 `a01b712fbb30f80b86851468b6fa58e80eab68f69f325e88bbc7ddf47cf1b063` matches the prior extracted license digest. Its opening redistribution conditions refer to an above copyright notice which is absent. Source relocation configuration is consistent with the observed class paths. This verifies the supplied binary against recorded evidence, not a reproducible build or independent server authentication. Preserve the complete upstream BSD license and copyright in distributed notices. Final APK inclusion and exact upstream bytecode equivalence remain unverified. No release approval.
