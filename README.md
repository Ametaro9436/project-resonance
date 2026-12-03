<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/branding/logos/tonexa_logo_dark.png">
  <source media="(prefers-color-scheme: light)" srcset="assets/branding/logos/tonexa_logo_light.png">
  <img alt="Tonexa — Project Resonance" src="assets/branding/logos/tonexa_logo_light.png">
</picture>

### Born on Pixel. Built by the Community. Made for Music.

**From beginners to professionals. One community. One project.**

[English](https://github.com/Ametaro9436/project-resonance/blob/main/README.md#english) · [日本語](https://github.com/Ametaro9436/project-resonance/blob/main/README.md#japanese)

</div>

---

<a id="english"></a>

## English

### What is Tonexa?

**Tonexa** is a music player for Android, built with Flutter. Its name combines **Tone** (the character of sound) with **Nexus** (connection), with a nod to the Android devices that preceded Google Pixel. Tonexa is **not limited to Pixel devices**.

But Tonexa is not just an app distributed by a developer. **Project Resonance** is an open-source project to build this player *together* — with beginners and professionals, programmers and non-programmers, from all over the world.

### Why we are building Tonexa

- **Make it yours.** Everyone listens differently. Appearance, controls and optional features should be choices the user makes, not decisions imposed by the developer.
- **Everyone can contribute.** Writing code is only one way to help. Testing, translation, design, documentation, ideas and feedback all move the project forward. Experience and titles do not decide the value of a contribution; shared quality standards do.
- **The freedom to create, not just to use.** Tonexa also aims to let anyone build their own plugins, not only use them. A shared plugin API, developer guides, sample code and AI guidance are planned, so people can turn their own ideas into extensions with help from AI and the community, whatever their programming experience. This is a future vision, not a feature of the current release.
- **Pure music.** The official app aims to stay free, without ads or unnecessary distractions.
- **Trust first.** Reliable playback, security, privacy and license compliance come before speed. Tonexa's project-owned code is under the Apache License 2.0, in the spirit of open platforms such as AOSP.

See [VISION.md](VISION.md) for the full vision and [ROADMAP.md](ROADMAP.md) for the phased plan (Phases 1–4, shared openly from the start; directions, not promises).

### Download

Get the latest APK from the [Releases](https://github.com/Ametaro9436/project-resonance/releases) page.

- Version 1.0.0 (first GitHub release)
- Package: `com.tonexa.music`
- Signed with the project's release key. The signing certificate SHA-256 is `CA:D3:4E:B8:23:98:41:EA:CB:2C:2D:82:1A:AE:59:1A:A5:2A:8B:CA:FF:05:7F:14:5D:2A:3D:80:79:F5:85:9C`, so you can verify that an APK really comes from this project.

To install, download the APK on your Android device and open it. Android may ask you to allow installs from your browser or file manager.

### Features

- Local music playback, library and search
- Playback queue and playlists
- Local lyrics with synchronized display and editing
- Lyrics backup and export
- Album-art backgrounds

Tonexa plays music stored on your device. It does not provide music downloading or an online lyrics service.

Planned directions include selectable UI modes (Original / Simple / Advanced) on a shared playback core, customizable Quick Tools and gestures, and a future plugin ecosystem — see the [roadmap](ROADMAP.md).

### Join the project

You do not have to be a programmer to take part.

- **Report a bug or suggest a feature:** open an [Issue](https://github.com/Ametaro9436/project-resonance/issues).
- **Talk with us:** join the [Discussions](https://github.com/Ametaro9436/project-resonance/discussions) — ideas, questions and listening impressions are welcome.
- **Test and share feedback:** try the release on your device and tell us what worked and what did not.
- **Develop with your AI assistant:** hand [AGENTS.md](AGENTS.md) to your AI (ChatGPT, Codex, Gemini, Copilot, …). It explains Tonexa's principles and rules, and includes a starter prompt for beginners.

The source code of this release is published in this repository. Development continues in a separate workspace, and the verified source of each release will be published here. Issues, discussions and feedback are open ways to shape Tonexa — and they genuinely count as contributions. A pull-request workflow for code contributions is being prepared.

### Status

Phase 1 (Foundation): early release v1.0.0 is out. Features and stability will improve step by step. Google Play distribution is not available yet and may be considered in a later phase.

### Licensing

Project-owned source code is licensed under the [Apache License 2.0](LICENSE). Third-party software notices are available inside the app (Settings → Open source licenses) and in [NOTICE](NOTICE). The separate license terms for the Tonexa brand and logo are **not yet finalized**; please do not assume that the brand assets are automatically licensed under Apache 2.0.

Tonexa is an **independent community project**, not an official Google or Pixel product, and is not affiliated with or endorsed by Google.

---

<a id="japanese"></a>

## 日本語

### Tonexaとは？

**Tonexa（トネクサ）** は、Flutterで開発されたAndroid向け音楽プレーヤーです。名前は **Tone（音色）** と **Nexus（つながり）** に由来し、Pixel以前のNexusシリーズへのオマージュも込めています。**Pixel専用アプリではありません**。

ただし Tonexa は、開発者が完成品を配布するだけのアプリではありません。**Project Resonance** は、初心者からプロまで、プログラミングができる人もできない人も、世界中の人が参加して一緒に作り上げていくオープンソースプロジェクトです。

### なぜTonexaを作るのか

- **Make it yours（あなたのものに）。** 音楽の聴き方は人それぞれです。見た目、操作方法、追加機能は、開発者が一方的に決めるのではなく、ユーザー自身が選べるべきだと考えます。
- **誰もが参加できる。** コードを書くことだけが貢献ではありません。動作確認、翻訳、デザイン、ドキュメント、アイデア、感想もプロジェクトを前に進めます。経験や肩書で貢献の価値を決めず、共通の品質基準を大切にします。
- **使う自由だけでなく、作る自由も。** Tonexaは、プラグインを使うだけでなく、誰もが自分のプラグインを作れることも目指します。共通のプラグインAPI、開発ガイド、サンプルコード、AI向け指導書を将来的に整備し、プログラミング経験の有無にかかわらず、AIやコミュニティの力を借りながら自分のアイデアを拡張機能として形にできる環境を作ります。これは将来構想であり、現在のリリースの機能ではありません。
- **Pure Music。** 公式版は無料・広告なしを目標にします。
- **信頼を第一に。** 再生の信頼性、安全性、プライバシー、ライセンス遵守を、開発速度より優先します。プロジェクトが権利を有するコードには、AOSP のようなオープンプラットフォームの考え方を参考に Apache License 2.0 を採用します。

理念の全文は [VISION.md](VISION.md)、段階的な計画は [ROADMAP.md](ROADMAP.md) を参照してください（Phase 1〜4を最初から公開します。構想であり、実装の確約ではありません）。

### ダウンロード

最新版の APK は [Releases](https://github.com/Ametaro9436/project-resonance/releases) ページから取得できます。

- バージョン 1.0.0（GitHub 初回リリース）
- パッケージ名: `com.tonexa.music`
- プロジェクトの公開用署名鍵で署名されています。署名者証明書の SHA-256 は `CA:D3:4E:B8:23:98:41:EA:CB:2C:2D:82:1A:AE:59:1A:A5:2A:8B:CA:FF:05:7F:14:5D:2A:3D:80:79:F5:85:9C` で、正規の配布物かどうかを確認できます。

インストールは、Android 端末で APK をダウンロードして開いてください。ブラウザやファイル管理アプリからのインストール許可を求められる場合があります。

### 機能

- ローカル音楽の再生、ライブラリ、検索
- 再生キューとプレイリスト
- ローカル歌詞の同期表示と編集
- 歌詞のバックアップとエクスポート
- アルバムアート背景

端末に保存された楽曲を再生するアプリです。楽曲ダウンロード機能やオンライン歌詞検索サービスはありません。

今後の構想として、共通の再生基盤のうえで選べる UI モード（Original / Simple / Advanced）、カスタマイズできる Quick Tools やジェスチャー、将来のプラグイン機構などがあります。詳細は[ロードマップ](ROADMAP.md)へ。

### プロジェクトへの参加

プログラミングができなくても参加できます。

- **不具合報告・機能提案:** [Issues](https://github.com/Ametaro9436/project-resonance/issues) からどうぞ。
- **意見交換:** [Discussions](https://github.com/Ametaro9436/project-resonance/discussions) で、アイデア、質問、聴いてみた感想などを歓迎します。
- **動作確認と感想:** リリースを端末で試して、動いたこと・困ったことを教えてください。
- **AIと一緒に開発する:** [AGENTS.md](AGENTS.md) をお使いのAI（ChatGPT、Codex、Gemini、Copilot など）に読み込ませてください。Tonexaの理念とルール、初心者向けのスタータープロンプトが書かれています。

このリリースのソースコードは、このリポジトリで公開しています。開発は別の場所で続け、各リリースの検証済みソースをここに公開していきます。Issue、Discussions、感想が Tonexa を作る力になります。それも正真正銘の貢献です。コードでの貢献（Pull Request）の受け付け方法は準備中です。

### 現在の状況

Phase 1（基盤）の段階で、早期リリース v1.0.0 を公開済みです。機能と安定性は少しずつ改善していきます。Google Play での配布はまだ行っておらず、将来の Phase で検討します。

### ライセンス

プロジェクトが権利を有するソースコードには [Apache License 2.0](LICENSE) を適用します。第三者ソフトウェアの帰属表示は、アプリ内の「設定 → オープンソースライセンス」と [NOTICE](NOTICE) で確認できます。**ロゴ・ブランド素材のライセンスは別途確認中**です。ブランド素材が自動的に Apache 2.0 の対象になるとは考えないでください。

Tonexa は Google とは無関係の独立したコミュニティプロジェクトであり、Google による公式提供・承認を受けた製品ではありません。

---

<div align="center">

**Born on Pixel. Built by the Community. Made for Music.**

**Learn. Create. Share. Grow.**

**Make it yours.**

</div>
