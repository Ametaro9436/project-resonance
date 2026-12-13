# Research

Tonexa does not jump straight to implementing future features. We start by studying what we want to achieve, what is already known, and what is still uncertain. This page introduces each research topic: its goal, confirmed facts, hypotheses, open questions, and current status.

Research topics are not confirmed features. Adoption and timing are decided only after checking safety, privacy, licensing, and feasibility. Day-to-day progress is recorded in the [Development Log](../development-log/README.md).

## Playback foundation and Bluetooth stability

- **Goal:** a foundation that plays reliably and accurately in any environment.
- **Confirmed facts:** playback is currently handled by an existing playback engine, and the app has no layer that processes the audio itself (PCM). A rare, momentary audio glitch over Bluetooth has been reported.
- **Hypothesis and experiment:** redundant play/pause requests may be disturbing playback, so Dev Preview 2026.12.14 includes a small experiment that ignores them. The effect is still under observation; we do not consider the cause resolved.
- **Status:** investigation ongoing.

## Google Cast

- **Goal:** more output choices, such as sending music to a TV.
- **Confirmed facts:** a minimal setup (the standard receiver plus streaming from the device) appears possible at no extra cost. Streaming local files requires a careful safety design that limits what is served, and not every audio format can play as-is.
- **Status:** desk research done. Implementation is not approved and timing is undecided.

## Audio processing in Rust (future vision)

- **Goal:** Flutter for the UI and Rust for audio processing, growing an accurate and extensible playback core.
- **Approach:** study the current playback foundation first, then consider small, isolated experiments such as audio analysis. A full replacement is not assumed.
- **Status:** vision stage. No trial has been approved yet.

## Plugin foundation

- **Goal:** not only the freedom to use plugins, but the freedom for anyone to create them — with a shared API, developer guides, samples, and AI guidance in the future.
- **Confirmed facts:** a safe first step looks like data-providing extensions (such as lyrics search) running as separate apps. Running arbitrary code inside the app needs careful safety and audit evaluation.
- **Status:** design points organized. The API is not finalized and implementation is not approved.

## USB DAC and audio output

- **Goal:** output options that bring out the best in your equipment, with transparent information about audio quality.
- **Caution:** claims such as "bit-perfect" will not be made until the conditions and verification methods are in place. New permissions and dependencies are evaluated carefully.
- **Status:** concept and research stage.

## Tonexa Workshop / Developer Kit

- **Goal:** a foundation where anyone, beginner to professional, can join development. The first step is already public: fork the repository and run GitHub Actions to build a development APK, no local Flutter setup needed.
- **Approach:** further kit pieces wait until we can verify their contents ourselves. We expand only within a range we can check safely.
- **Status:** step 1 (development APK) published; the rest is on hold.

## MEK (improving the AI development environment)

- **Goal:** strengthen human-AI team development at no extra cost. The idea: "grow strengths, cover weaknesses — not breaking AI limits, but drawing out AI possibilities."
- **Work so far:** small operational improvements such as an approval queue, work classification, state-recovery steps, and standard instruction formats.
- **Status:** in operation; effects are being confirmed through real use.

---

Detailed findings will also be recorded in the Development Log where they can be shared. Questions and ideas are welcome in [Discussions](https://github.com/Ametaro9436/project-resonance/discussions).
