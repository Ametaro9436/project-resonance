# dbus MPL-2.0 evidence — Android and future Linux

Lockfile evidence: `pubspec.lock` blob 97f96cf63741d886c0a6a643b897ff38b8d02a6b

```yaml
  dbus:
    dependency: transitive
    description:
      name: dbus
      sha256: f7db8504e715b835f5ebe5fe74604ccd961d504c73389a5d8e81bafc2e2f3612
      url: "https://pub.dev"
    source: hosted
    version: "0.8.0"
```

Candidate version-pinned source archive: https://pub.dev/api/archives/dbus-0.8.0.tar.gz
Package page: https://pub.dev/packages/dbus/versions/0.8.0
Expected SHA-256 from lockfile: f7db8504e715b835f5ebe5fe74604ccd961d504c73389a5d8e81bafc2e2f3612. Archive retrieval and digest validation pending; package page retrieval failed. Preserve archive and its original LICENSE and source notices after verification. Official MPL text: https://www.mozilla.org/en-US/MPL/2.0/ . Sections 3.1–3.4 require preserving applicable source notices and making corresponding covered source available to executable recipients, including modifications, with clear retrieval instructions. Apache-2.0 project licensing can remain separate. For Android and future Linux, independently assess actual shipped code; for any shipped covered code provide exact corresponding source and notices, preferably alongside releases. Private audit storage alone is not recipient source access. No release gate closed. No CI rebuild requested.


## Release source delivery policy — approved 2026-11-29
For every Android or Linux release, resolve the actual covered source from the exact build lock and any local patches. Conservatively include dbus while target inclusion is uncertain. Verify upstream archive SHA-256 against the build lock; preserve original LICENSE and notices. For modified packages include the actual modified source, not just the pristine archive. Produce mpl-corresponding-source.zip, SOURCE_MANIFEST.json (release commit, platform, package version, upstream URL, archive digest, modification status and corresponding source digest), and SHA256SUMS.txt. Publish these beside the binary, with Japanese and English retrieval instructions in release notes and distributed notices. Keep matching source accessible for as long as the binary is offered; do not replace older source with newer versions. Check guest access and hashes before approving distribution. Missing source, unknown modifications, missing notices or inaccessible downloads block release. No automatic publication. This policy is not implemented automation; package acquisition, packaging script, tests and release integration remain pending.


## Supplied source archive verification — 2026-11-30
User supplied dbus-0.8.0.tar.gz from the version-pinned pub.dev URL. Actual archive SHA-256 matches the lockfile: f7db8504e715b835f5ebe5fe74604ccd961d504c73389a5d8e81bafc2e2f3612. Size 98538 bytes; Git blob SHA-1 1d7fce38923ef9c1d4e576494a7eb345f67bbba3. Gzip read succeeded; 114 tar entries, 108 regular files, no special entries. Internal pubspec confirms dbus 0.8.0, homepage https://github.com/canonical/dbus.dart, declared Linux and Windows platforms. LICENSE is MPL-2.0, 16725 bytes, SHA-256 1f256ecad192880510e84ad60474eab7589218784b9a50bc7ceee34c2b91f1d5. A text scan of Dart files found no copyright/SPDX/MPL header lines; this does not establish absence of all attribution obligations. Preserve entire original archive without modification. Permanent repository archive upload, source packaging implementation, actual target inclusion and build-source equivalence remain pending. No release approval.
