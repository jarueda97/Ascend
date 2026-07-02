# Ascend — Audio (drop-in guide)

All sound is wired through `AudioManager` (`Ascend/Game/AudioManager.swift`) and is a
**graceful no-op until the files exist** — the app runs fine with none of them. Just
drop files with the right names into the folders below and rerun `xcodegen generate`
(so they get bundled), then build. Lookup tries `wav → m4a → mp3 → caf → aif → aiff`.

## Sound effects — `Ascend/Audio/sfx/`
| File | Plays when | Notes |
|---|---|---|
| `rep.*`    | every counted rep (a stone lands) | keep it SHORT (<200ms), punchy — a thunk/clank |
| `impact.*` | fallback for `rep` if `rep` is missing | optional |
| `clear.*`  | level cleared screen appears | short jingle / fanfare |
| `cue.*`    | reserved for form/coach blips | optional, not wired yet |

Format: mono, 44.1kHz, `.wav` (or `.m4a`). Short files pool 4 players so fast reps overlap cleanly.

## Music — `Ascend/Audio/music/` (your Suno tracks)
| File | Plays on |
|---|---|
| `workout.*` | the live workout screen (loops) |
| `map.*`     | the sector map / menu (loops) |

Make them **seamless loops** in Suno (the player loops with `numberOfLoops = -1`).
`.m4a` or `.mp3`, stereo is fine. Default music volume is 0.55; SFX play at full.

## Notes
- Session category is `.playback` with `.mixWithOthers`, so audio plays even with the
  ring/silent switch on (like a music/game app) and mixes politely with other apps.
- Toggles exist: `AudioManager.shared.soundEnabled` / `.musicEnabled` (wire a Settings
  switch to these later).
- The `README.txt` placeholders in each folder are excluded from the app bundle.
