<p align="left">
  <img src="Resources/AppIcon/FretBox.png" alt="FretBox App Icon" width="96" height="96">
</p>

# FretBox

**English** | [日本語](README.ja.md)

A native macOS guitar & bass improvisation training studio built with SwiftUI and `AVAudioEngine`.
Designed so you can start practicing within 10 seconds, keep playing hands-free while holding your instrument, and immediately see both the notes you can play now and the target notes to aim for next.

<p align="center">
  <img src="docs/images/main-workspace.png" alt="FretBox Main Workspace" width="920">
</p>

---

## Key Features

### Interactive Fretboard & Music Theory
- **22-Fret Guitar (6-string) & Bass (4-string)** with open-string markers, inlays, Dark/Light themes, and scalable typography.
- **17 Scales + Dual-Scale Overlay** with curated overlay recommendations and sound character guides for every scale.
- **Chord Tones & Upper-Structure Superimposition** (triads & 7th chords) with accurate enharmonic spelling and chord-quality-safe degrees (`m7`, `m7♭5`, `dim7`, `6th`, etc.).
- **Position Practice Boxes (up to 6)** with numbered badges (`①`, `②`, …), automatic key-change transposition, zoom-to-box view, and **auto-repositioned TAB fingerings** constrained inside the selected box or union of boxes.

### Chord Progression Timeline, Voice Leading & Target Notes
- **Session-Ready Progressions**: Single Chord, Major/Minor 12-Bar Blues, Major/Minor 1-6-2-5, Major/Minor II-V-I, Neo-Soul / R&B, and Funk 2-Chord — with arbitrary bar-range looping (`1 / 2 / 4` bars or custom range) and V7 bar scale switching.
- **Target Note Preview & Voice Leading**: Anticipate the next chord's Root, 3rd, 5th, 7th, 3rd+7th, Common Tone, Nearest Chord Tone, or Guide Tone (`Route A / B`) with configurable lookahead timing, Approach Notes (5 types), and clickable user reference notes.

### Built-in Rhythm Box & Studio Backing Engine
- **Single Shared Audio Clock (`AVAudioEngine`)** at **40–300 BPM** with zero extra UI timers.
- **Original Rhythm Box (8 Genres × 3 Variations = 24 Patterns & 48 Unique Fills)**:
  - Genres: `8 Beat`, `16 Beat`, `Rock`, `Blues / R&B`, `Funk`, `Jazz`, `Latin`, `Shuffle`.
  - Atomic next-bar pattern switching (last selection wins, cancelable) and **Fill 1 / Fill 2** triggering (current pattern finishes its fill before switching to the queued pattern).
  - **Auto Fill** (7 modes), **Count In** (`OFF / 1 bar / 2 bars` with full band silence & progression hold), **Swing** (`Straight / Light / Shuffle / Strong` + continuous slider, triplet-native safe), **Tap Tempo** (monotonic clock with outlier rejection), and **6 Accompaniment Mix Presets**.
  - **Compact Mode** inline in the transport bar plus a draggable, always-on-top **Performance Panel** (`⌘R`).
- **Backing Band**: Chord-quality-aware walking bass, voice-led keyboard comping (`Organ` / `Electric Piano` / `Piano`), and Click patterns (`All Beats`, `2 & 4 Backbeat`, `Gap Click: 3 Play / 1 Mute`).

<p align="center">
  <img src="docs/images/rhythm-box-panel.png" alt="FretBox Rhythm Box Performance Panel" width="520">
</p>

### Phrase Library & Vector TAB Notation
- **1,730+ Guitar & Bass Phrases** across 1, 2, 4, and 6+ bars, automatically transposed across all 12 keys with strict in-scale filtering and cross-scale search.
- **TuxGuitar / Guitar Pro-Style Vector TAB**: Clean fret numbers separated from vector bends, slides, hammer-on/pull-off slurs, vibrato, rests, slap lanes (`T` / `P` / `T↓` / `T↑`), and root/chord-tone/overlay color coding.
- **Synchronized Preview Player**: Real-time TAB & fretboard note highlight, loop playback, count-in, and automatic `+5 BPM` tempo ramping.

### Structured Practice Modes, Focus Mode & Practice History
- **6 Practice Modes** (`Free Improvisation`, `Chord Tones`, `Phrase Training`, `Position Training`, `Chord Changes`, `Memory Training Lv.1–5`) + **6 Quick Start Presets**.
- **Call & Response** (5 types), **Rhythm Training** (8 exercises), **13 Improv Constraints**, **12-Key Cycle**, **Auto Difficulty**, and **5 / 15 / 30-Minute Practice Routines**.
- **Focus Mode (`F`)**: Distraction-free layouts (`Fretboard`, `Chord`, `Phrase`) readable from 1 meter away while holding your instrument.
- **Crash-Safe Local Practice History**: Per-segment tracking (mode, key, scale, BPM, Rhythm Box pattern) synchronized to audio-applied timestamps, generational backups, self-ratings, memos, and JSON/CSV export.

<p align="center">
  <img src="docs/images/focus-mode.png" alt="FretBox Focus Mode" width="920">
</p>

---

## Keyboard Shortcuts

| Shortcut | Action |
|---|---|
| `Space` | Play / Stop backing track |
| `Shift + Space` | Play / Stop TAB phrase preview |
| `F` / `Esc` | Toggle / Exit Focus Mode |
| `⌘ + R` | Open / Close Rhythm Box Performance Panel |
| `⌘ + ,` | Open / Close Settings Inspector |
| `⌘ + /` | Show Keyboard Shortcut Guide |
| `↑` / `↓` | Tempo `±5 BPM` (`⌘ + ↑/↓` for `±1 BPM`) |
| `[` / `]` | Transpose Key `-1` / `+1` semitone (`Shift + ]` for `+5` / 4ths cycle) |
| `←` / `→` | Previous / Next item or phrase (`Shift + ←/→` to shift Position Box) |
| `H` / `L` | Cycle Memory Hint Level / Toggle Preview Loop |
| `⌘ + +` / `⌘ + -` / `⌘ + 0` | Increase / Decrease / Reset UI text size |

---

## Requirements

- **macOS 15.0+** (Apple Silicon `arm64` native)
- **Swift 6.0+ / Xcode 16+** (for building from source)

## Build, Test & Package

```bash
# Run full Swift test suite (including 504-case Rhythm Box audio matrix)
swift test

# Run in debug mode
swift run FretBox

# Build, sign, and install Release app to /Applications/FretBox.app
./scripts/build-app.sh
```
