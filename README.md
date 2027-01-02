<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/branding/logos/tonexa_logo_dark.png">
  <source media="(prefers-color-scheme: light)" srcset="assets/branding/logos/tonexa_logo_light.png">
  <img alt="Tonexa — Project Resonance" src="assets/branding/logos/tonexa_logo_light.png">
</picture>

### Born on Pixel. Built by the Community. Made for Music.

**From beginners to professionals. One community. One project.**

[English](https://github.com/Ametaro9436/project-resonance/blob/main/README.md#english) · [日本語](README.ja.md)

</div>

---

<a id="english"></a>

## English

> **Current status** (see [STATUS](STATUS.md) for details)
> - Stable: v1.5.1 (recommended) / Dev Preview: 2026.12.14 (for testing and learning)
> - Phase 1 (Foundation) is in progress, with part of Phase 2 (Personalization) already released. Not yet distributed on Google Play.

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

We also share the path, not just the results: see the [Development Log](docs/development-log/README.md) for problems we found and what we learned, and [Research](docs/research/README.md) for what we are exploring and why.

### Download

Tonexa is available in two forms. Most people should start with the Stable release.

**Stable release (recommended)**

- [Tonexa v1.5.1](https://github.com/Ametaro9436/project-resonance/releases/tag/v1.5.1) — the latest stable GitHub release
- Package: `com.tonexa.music`
- Signed with the project's release key. The signing certificate SHA-256 is `CA:D3:4E:B8:23:98:41:EA:CB:2C:2D:82:1A:AE:59:1A:A5:2A:8B:CA:FF:05:7F:14:5D:2A:3D:80:79:F5:85:9C`, so you can verify that an APK really comes from this project.

**Dev Preview (for testing and learning)**

- [Tonexa Dev Preview 2026.12.14](https://github.com/Ametaro9436/project-resonance/releases/tag/dev-preview-2026.12.14) — a development build showing work in progress, published as a pre-release
- Installs alongside the stable app as a separate app (Tonexa Dev, package `com.tonexa.music.dev`). Settings, playlists and lyrics are not shared.
- Debug-signed and not quality-assured like the stable release. See the release notes for known limitations.

All versions are listed on the [Releases](https://github.com/Ametaro9436/project-resonance/releases) page. To install, download the APK on your Android device and open it. Android may ask you to allow installs from your browser or file manager.

### Features

Highlights only. See [STATUS](STATUS.md#implemented-features) for the full list and which features are in Stable versus the Dev Preview.

- Local music playback, library and search; playback queue and playlists
- Local lyrics with synchronized display and editing; backup and restore for lyrics, settings and playlists
- Appearance settings (Liquid Glass, pure black, album-art backgrounds) and six accent colors
- Quick Tools (up to four of eleven buttons) and UI modes (Original / Simple / Advanced, Custom)
- Bottom-navigation reordering and show/hide

Tonexa plays music stored on your device. It does not provide music downloading or an online lyrics service.

Planned directions include selectable UI modes (Original / Simple / Advanced) on a shared playback core, customizable Quick Tools and gestures, and a future plugin ecosystem — see the [roadmap](ROADMAP.md).

### Join the project

You do not have to be a programmer to take part.

- **Report a bug or suggest a feature:** open an [Issue](https://github.com/Ametaro9436/project-resonance/issues).
- **Talk with us:** join the [Discussions](https://github.com/Ametaro9436/project-resonance/discussions) — ideas, questions and listening impressions are welcome.
- **Test and share feedback:** try the release on your device and tell us what worked and what did not.
- **Try the code yourself:** fork this repository and build a development APK with GitHub Actions — no local Flutter setup needed. See the [development APK guide](docs/dev-apk.md). The development build installs as a separate app (Tonexa Dev) alongside the official release.
- **Develop with your AI assistant:** hand [AGENTS.md](AGENTS.md) to your AI (ChatGPT, Codex, Gemini, Copilot, …). It explains Tonexa's principles and rules, and includes a starter prompt for beginners.

The source code of this release is published in this repository. Development continues in a separate workspace, and the verified source of each release will be published here. Issues, discussions and feedback are open ways to shape Tonexa — and they genuinely count as contributions. Code contributions are not accepted as pull requests for now: development continues in a separate workspace, and good proposals from Issues and Discussions are implemented by the project and credited. This may open up as the project grows.

### Status

Current progress is summarized in [STATUS](STATUS.md).

### Licensing

Project-owned source code is licensed under the [Apache License 2.0](LICENSE). Third-party software notices are available inside the app (Settings → Open source licenses) and in [NOTICE](NOTICE). The Tonexa brand and logo are held by the project owner and are **not** covered by the Apache License 2.0; please do not assume that the brand assets are automatically licensed under Apache 2.0.

Tonexa is an **independent community project**, not an official Google or Pixel product, and is not affiliated with or endorsed by Google.

---

<div align="center">

**Born on Pixel. Built by the Community. Made for Music.**

**Learn. Create. Share. Grow.**

**Make it yours.**

</div>
