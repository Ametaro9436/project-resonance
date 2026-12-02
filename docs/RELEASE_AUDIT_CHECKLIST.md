# Release audit / 公開前監査

Status: pre-alpha; public distribution not approved. / プレアルファ・公開未承認。

Baseline: `b865cf9b15f5ea08488b2f8eee98e9b6d8722a5a`. Previous CI success covers development checks, not release certification.

## Release gates / 公開条件

- [ ] Reconcile exact resolved Flutter and Android dependencies with upstream licenses and attribution; record evidence and unresolved items. / 解決済み依存関係の権利・帰属表示を照合する。
- [ ] Review brand rights and confidential conduct reporting procedure. / ブランド権利と非公開相談手順を確認する。
- [ ] Review vulnerabilities, secrets (including history), permissions, privacy and build configuration. / 脆弱性・秘密情報・権限・プライバシー・ビルド設定を確認する。
- [ ] Fix bilingual navigation and review wordmark readability. / 日英切替リンクと文字ロゴの視認性を確認する。
- [ ] Validate migration to proposed application ID `com.tonexa.music`, including data and manifest implications. / ID変更の影響を確認する。
- [ ] Verify release signing, APK contents, notices, installation and tests against exact release commit. / 正式署名・APK内容・帰属表示・実機動作を確認する。
- [ ] Obtain Lead Maintainer approval before public distribution. / 公開前に発起人の承認を得る。

Distribution target: GitHub, not Google Play. / GitHub配布を予定し、Google Play配信は予定しない。

## Known playback limitations / 既知の再生不具合

These are founder-reported observations, not independently reproduced results. Causes are unknown. / 以下は発起人による報告であり、独立した再現確認は未実施。原因は未特定。

| English | 日本語 |
| --- | --- |
| Intermittent audio distortion. | 時々音が歪む。 |
| Reported AC-4 Atmos content in an MP4 container progresses silently and is labeled 24-bit FLAC. | MP4コンテナのAC-4 Atmos音源で再生が進むが無音となり、24bit FLACと誤表示される。 |
| Reported E-AC-3 (Dolby Digital Plus) content is audible but labeled 16-bit FLAC. | E-AC-3（Dolby Digital Plus）は音声が出るが16bit FLACと誤表示される。 |

Displayed codec and bit depth do not establish actual decoding or output format. No Dolby compatibility claim is made. / 表示は実際のデコード・出力形式を証明しない。Dolby対応を保証しない。

## Evidence policy / 証拠管理

Record exact commit, evidence source, test outcome and remaining limitations. Never commit private logs, credentials, signing keys or copyrighted test media. Missing evidence is not a pass. / コミット・証拠・結果・未確認事項を記録し、秘密情報や権利のない音源は登録しない。証拠不足は合格としない。
