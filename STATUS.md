# Tonexa — Status

English · [日本語](STATUS.ja.md)

Last updated: January 2, 2027

This page summarizes where Tonexa is now. For the vision, see [VISION](VISION.md); for the phased plan, [ROADMAP](ROADMAP.md); for day-to-day records, the [Development Log](docs/development-log/README.md); for research topics, [Research](docs/research/README.md). Phases are directions, not delivery dates or guarantees.

## Releases

- **Stable: v1.5.1** (recommended). See [Download in the README](README.md#download) for downloads and signing verification information.
- **Dev Preview: 2026.12.14** (for testing and learning, published as a pre-release). Installs alongside the stable app as a separate app (Tonexa Dev); settings, playlists and lyrics are not shared. Debug-signed and not quality-assured like the stable release.
- All versions are listed on the [Releases](https://github.com/Ametaro9436/project-resonance/releases) page, which serves as the fixed link to the latest release.
- Not yet distributed on Google Play; this remains a future consideration.

## Progress by phase

- **Phase 1 — Foundation: in progress.** Playback stability, license/security verification, community setup.
- **Phase 2 — Personalization: partly released.** Accent color, Quick Tools, UI modes, bottom-navigation customization; more to come.
- **Phase 3 — Ecosystem: research stage.** Plugin foundation design, cast, USB DAC, and similar topics. Not a promise of implementation.
- **Phase 4 — Expansion: not started.** Google Play and broader languages remain future considerations.

Phases overlap in practice. Research topics and their status are introduced in [Research](docs/research/README.md).

## Implemented features

In Stable v1.5.1:

- Local music playback, library and search
- Playback queue and playlists
- Local lyrics with synchronized display and editing
- Backup and restore for lyrics, settings and playlists, with selectable items, a user-chosen save location, and clear file names by selection
- Hierarchical settings screens (per-category screens)
- Appearance settings (Liquid Glass, pure black, album-art backgrounds); six accent colors
- Quick Tools (up to four of eleven buttons); UI modes (Original / Simple / Advanced, Custom)
- Bottom-navigation reordering and show/hide; lyrics search button; adjustable feedback message display time

Also included since v1.5.0:

- Ignoring redundant external PLAY/PAUSE requests (small stability experiment, still under observation)
- Fix for clipped audio info on the lyrics screen

Tonexa plays music stored on your device. It does not provide music downloading or an online lyrics service.

## Known limitations and near-term direction

- The Dev Preview is debug-signed, so updating to a future Dev build may require reinstalling.
- Some checks, such as TalkBack announcements and enlarged-font layout, are not yet verified. We do not claim support for what has not been verified on a real device.
- For now, playback quality and stability come before new features. Future ideas are not withdrawn; timing is decided separately.

## Join the project

Report bugs and suggest features via Issues; talk with us in Discussions. Code contributions (Pull Requests) are not accepted for now. See [Join the project in the README](README.md#join-the-project) for details.
