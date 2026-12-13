# Fixing clipped audio info on the lyrics screen

December 14, 2026 / Development build (planned for the next stable release) / Status: Fixed, verified on device

## What we were trying to achieve

On Tonexa's now-playing screen, lyrics can replace the cover art. Below them sit the controls, track title, seek bar, and audio info (for example, FLAC 24bit/96kHz ~3187 kbps). The goal was for everything to stay visible at any screen size and any font size.

## What went wrong

With lyrics shown, the audio info line at the very bottom could be half-hidden near the bottom navigation. The owner noticed it during everyday use and reported it with a screenshot.

![Before and after illustration](2026-12-14-lyrics-clipping-illustration.svg)

(The image is an illustration explaining the issue, not a screenshot.)

## What we investigated

Starting from the owner's guess that the two-part layout was involved, we read the layout code. The screen was a scrolling column of the lyrics area plus the controls, and with lyrics shown, the lyrics area was sized assuming the controls took a fixed height (414).

We then reproduced it in widget tests at 320x620. Even at standard font size, with an album name and four Quick Tools buttons, the audio info overflowed the visible area by 10 logical pixels. At 2x font size, it overflowed in all four combinations of album name and button count.

## The confirmed cause

The real height of the controls changes with the album name, font size, and number of buttons. The lyrics area was sized against a fixed assumption, so when the controls grew taller than assumed, the lyrics area did not give way and the audio info was pushed off-screen.

Simply shifting everything up would have hidden the symptom, but it could return on other screen sizes and font sizes, so we did not take that shortcut.

## The fix and why

Only for the lyrics view, the layout now reserves the controls' actual height first and gives the remaining height to the lyrics area, which stretches or shrinks with the screen. On extremely short screens, the page can still scroll to the end. The cover-art view keeps its previous layout and behavior.

## Results

- Widget tests across 8 conditions (font size 1x/2x, album name present/absent, 0/4 Quick Tools buttons) confirm no clipping. All existing tests pass.
- Static analysis reported no new issues.
- Verified on a Pixel device: the audio info is fully visible with lyrics shown.
- Not yet verified: enlarged-font appearance on device, and item-by-item checks of synced lyrics and swipe gestures.

## What we learned

- Layouts based on fixed-height assumptions break as conditions multiply. Reserving space for what must stay visible, and letting the rest flex, is stronger.
- Display issues like clipping can be reproduced in tests with narrow screens and large fonts, before they are found by chance on a device.
- Discovery came from everyday use; the cause came from tests. That combination worked best.

## Remaining work

- On-device check with enlarged fonts.
- Checking other screens for the same fixed-height assumption pattern.
