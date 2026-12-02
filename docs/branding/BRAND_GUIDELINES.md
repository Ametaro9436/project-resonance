# Tonexa — Project Resonance
## Brand proposal v1.0 / 運営会議提出版

- App: Tonexa (Tone + Nexus)
- Project: Project Resonance
- Project license: Apache License 2.0 (logo licensing to be confirmed separately)
- Slogan: Born on Pixel. Built by the Community. Made for Music.

## Design
A4 — Signature. Five symmetric rounded bars, height ratio 16:42:72:42:16. Center of each bar #5825D5, top and bottom #B99AF9. Background #F5F2FC. No shadows or 3D effects.

## Assets
- icons/app_icon.png: legacy launcher, 1024×1024 RGBA.
- icons/app_icon_foreground.png: adaptive foreground, transparent, 1024×1024.
- icons/app_icon_monochrome.png: white alpha mask, 1024×1024.
- logos/: SVG symbol and light/dark README lockups (transparent), PNG alternatives.

## Integration / 引き継ぎ
既存アイコンは削除・上書きせず、別名または別フォルダで保存する。新素材は assets/branding/tonexa/ などに配置する案。Adaptive background は #F5F2FC。foreground は余白込みのため生成ツールの追加 inset を確認すること。monochrome 対応は利用する flutter_launcher_icons のバージョンを確認するか Android XML で設定する。README のライト・ダーク画像は対応する背景で使用する。

未検証: Pixel 実機、生成後のマスクと縮小表示、既存ブランドとの類似性、ロゴのライセンス。GitHub 未反映。
