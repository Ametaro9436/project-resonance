# The day our Bluetooth glitch hypotheses kept falling apart

December 16, 2026 / Status: investigating, cause not yet identified

From today, we will keep this Development Log including days with no finished result, recording what we did, what we learned, and what we still do not know. On rest days, or days when nothing was done, we will simply write nothing.

## What we did

We investigated a Bluetooth audio glitch (RS-004). We created a 48 kHz test copy of a 96 kHz album (all 16 tracks), transferred it to a real device, and compared playback while varying shuffle, seek position, app version (official vs. dev build), and playlist conditions.

## What we learned

None of "96 kHz required", "shuffle required", "dev build only", or "FLAC required" held: the glitch also occurred at 48 kHz, without shuffle, with M4A (44.1 kHz), and in the official build. It reproduced twice at the same position (2:17) in the same track, but seeking to 2:00 and playing from there was fine both times, so position alone does not explain it either. Finally, the same glitch occurred in another player (Poweramp), so it is unlikely to be Tonexa-specific.

## What we still do not know

The cause remains unidentified. Candidates are Android, the Pixel Buds Pro 2, the Bluetooth path, or their interaction. We will not judge players' processing efficiency or load from time-to-glitch differences alone.

## Next

We will observe during everyday listening rather than forcing reproduction tests, and check similar reports in public information.

[日本語版](2026-12-16-bluetooth-audio-glitch.ja.md)
