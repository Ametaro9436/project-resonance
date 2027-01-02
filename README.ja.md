<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/branding/logos/tonexa_logo_dark.png">
  <source media="(prefers-color-scheme: light)" srcset="assets/branding/logos/tonexa_logo_light.png">
  <img alt="Tonexa — Project Resonance" src="assets/branding/logos/tonexa_logo_light.png">
</picture>

### Born on Pixel. Built by the Community. Made for Music.

**From beginners to professionals. One community. One project.**

[English](README.md) · 日本語

</div>

---

> **現在の状況**（詳細は[現在地（STATUS）](STATUS.ja.md)へ）
> - 正式版 Stable: v1.5.1（おすすめ）／ Dev Preview: 2026.12.14（試験・学習用）
> - Phase 1（基盤）を進めながら、Phase 2（個性）の一部を公開済み。Google Playでの配布はまだ行っていません。

### Tonexaとは？

**Tonexa（トネクサ）** は、Flutterで開発されたAndroid向け音楽プレーヤーです。名前は **Tone（音色）** と **Nexus（つながり）** に由来し、Pixel以前のNexusシリーズへのオマージュも込めています。**Pixel専用アプリではありません**。

ただし Tonexa は、開発者が完成品を配布するだけのアプリではありません。**Project Resonance** は、初心者からプロまで、プログラミングができる人もできない人も、世界中の人が参加して一緒に作り上げていくオープンソースプロジェクトです。

### なぜTonexaを作るのか

- **Make it yours（あなたのものに）。** 音楽の聴き方は人それぞれです。見た目、操作方法、追加機能は、開発者が一方的に決めるのではなく、ユーザー自身が選べるべきだと考えます。
- **誰もが参加できる。** コードを書くことだけが貢献ではありません。動作確認、翻訳、デザイン、ドキュメント、アイデア、感想もプロジェクトを前に進めます。経験や肩書で貢献の価値を決めず、共通の品質基準を大切にします。
- **使う自由だけでなく、作る自由も。** Tonexaは、プラグインを使うだけでなく、誰もが自分のプラグインを作れることも目指します。共通のプラグインAPI、開発ガイド、サンプルコード、AI向け指導書を将来的に整備し、プログラミング経験の有無にかかわらず、AIやコミュニティの力を借りながら自分のアイデアを拡張機能として形にできる環境を作ります。これは将来構想であり、現在のリリースの機能ではありません。
- **Pure Music。** 公式版は無料・広告なしを目標にします。
- **信頼を第一に。** 再生の信頼性、安全性、プライバシー、ライセンス遵守を、開発速度より優先します。プロジェクトが権利を有するコードには、AOSP のようなオープンプラットフォームの考え方を参考に Apache License 2.0 を採用します。

理念の全文は [VISION.md](VISION.ja.md)、段階的な計画は [ROADMAP.md](ROADMAP.ja.md) を参照してください（Phase 1〜4を最初から公開します。構想であり、実装の確約ではありません）。

完成品だけでなく、完成までの道のりも共有します。見つけた問題と学んだことは[開発記録（Development Log）](docs/development-log/README.ja.md)に、何を目指して研究しているかは[研究紹介（Research）](docs/research/README.ja.md)にまとめています。

### ダウンロード

Tonexaには2つの配布形態があります。ほとんどの方は正式版（Stable）から始めてください。

**正式版 Stable（おすすめ）**

- [Tonexa v1.5.1](https://github.com/Ametaro9436/project-resonance/releases/tag/v1.5.1) — 最新の正式リリース
- パッケージ名: `com.tonexa.music`
- プロジェクトの公開用署名鍵で署名されています。署名者証明書の SHA-256 は `CA:D3:4E:B8:23:98:41:EA:CB:2C:2D:82:1A:AE:59:1A:A5:2A:8B:CA:FF:05:7F:14:5D:2A:3D:80:79:F5:85:9C` で、正規の配布物かどうかを確認できます。

**Dev Preview（試験・学習用）**

- [Tonexa Dev Preview 2026.12.14](https://github.com/Ametaro9436/project-resonance/releases/tag/dev-preview-2026.12.14) — 開発過程を体験できる開発版。Pre-releaseとして公開しています
- 正式版とは別のアプリ（Tonexa Dev、パッケージ名 `com.tonexa.music.dev`）として共存します。設定・プレイリスト・歌詞は共有されません
- デバッグ署名で、正式版と同じ品質保証はありません。既知の制約はリリースノートをご覧ください

全バージョンは [Releases](https://github.com/Ametaro9436/project-resonance/releases) ページにあります。インストールは、Android 端末で APK をダウンロードして開いてください。ブラウザやファイル管理アプリからのインストール許可を求められる場合があります。

### 機能

代表的な機能です。全量と、正式版／Dev Previewの区別は[現在地（STATUS）](STATUS.ja.md#実装済み機能)をご覧ください。

- ローカル音楽の再生、ライブラリ、検索、再生キューとプレイリスト
- ローカル歌詞の同期表示と編集、歌詞・設定・プレイリストのバックアップと復元
- 外観設定（Liquid Glass、ピュアブラック、アルバムアート背景）とアクセントカラー6色
- Quick Tools（候補11個から最大4個）とUIモード（Original / Simple / Advanced、カスタム）
- 下部ナビゲーションの並び替えと表示・非表示

端末に保存された楽曲を再生するアプリです。楽曲ダウンロード機能やオンライン歌詞検索サービスはありません。

今後の構想として、共通の再生基盤のうえで選べる UI モード（Original / Simple / Advanced）、カスタマイズできる Quick Tools やジェスチャー、将来のプラグイン機構などがあります。詳細は[ロードマップ](ROADMAP.ja.md)へ。

### プロジェクトへの参加

プログラミングができなくても参加できます。

- **不具合報告・機能提案:** [Issues](https://github.com/Ametaro9436/project-resonance/issues) からどうぞ。
- **意見交換:** [Discussions](https://github.com/Ametaro9436/project-resonance/discussions) で、アイデア、質問、聴いてみた感想などを歓迎します。
- **動作確認と感想:** リリースを端末で試して、動いたこと・困ったことを教えてください。
- **自分でコードを試す:** このリポジトリをフォークすると、GitHub Actions で開発用 APK を作れます。PC に Flutter 環境は要りません。[開発用 APK の案内](docs/dev-apk.md) を参照してください。開発版は公式版とは別のアプリ（Tonexa Dev）として共存します。
- **AIと一緒に開発する:** [AGENTS.md](AGENTS.ja.md) をお使いのAI（ChatGPT、Codex、Gemini、Copilot など）に読み込ませてください。Tonexaの理念とルール、初心者向けのスタータープロンプトが書かれています。

このリリースのソースコードは、このリポジトリで公開しています。開発は別の場所で続け、各リリースの検証済みソースをここに公開していきます。Issue、Discussions、感想が Tonexa を作る力になります。それも正真正銘の貢献です。コードでの貢献（Pull Request）は当面受け付けていません。開発は別の場所で続け、Issue や Discussions でいただいた良い提案はプロジェクト側で実装し、クレジットを掲載します。今後、受け付け方法を広げる可能性があります。

### 現在の状況

現在の進捗は[現在地（STATUS）](STATUS.ja.md)にまとめています。

### ライセンス

プロジェクトが権利を有するソースコードには [Apache License 2.0](LICENSE) を適用します。第三者ソフトウェアの帰属表示は、アプリ内の「設定 → オープンソースライセンス」と [NOTICE](NOTICE) で確認できます。**ロゴ・ブランド素材の権利はプロジェクトのオーナーが保持しており、Apache License 2.0 の対象ではありません**。ブランド素材が自動的に Apache 2.0 の対象になるとは考えないでください。

Tonexa は Google とは無関係の独立したコミュニティプロジェクトであり、Google による公式提供・承認を受けた製品ではありません。

---

<div align="center">

**Born on Pixel. Built by the Community. Made for Music.**

**Learn. Create. Share. Grow.**

**Make it yours.**

</div>
