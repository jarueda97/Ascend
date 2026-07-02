# Ascend — Product & Technical Plan

> Working codename: **Ascend**. A calisthenics fitness game where each day is a level on a
> campaign map. You clear a level by physically doing the workout — an on-device AI counts
> your reps through the camera and only unlocks the next node when you actually hit the target.

Chidori Labs · iOS · SwiftUI + Vision · Plan v0.1 · 2026-07-02

---

## 1. The pitch (one line)

**"A bodyweight-training video game. Beat the island, one day at a time — the camera is the referee."**

Think *Super Mario World* / *Crash Bandicoot* world map, but every circle you walk to is a
real workout day. You can't skip ahead by tapping "Done" — you have to prop up your phone,
do the reps, and the AI verifies them. Finishing the map = getting in shape.

## 2. Why this combo works

- **Calisthenics** needs zero equipment → the whole world can play, and the camera can
  actually *see* the movement (unlike weights).
- **AI rep-verification** is the moat + the fun. Honor-system fitness apps are a dime a
  dozen; "the phone watches you and won't lie for you" is a hook and a retention mechanic.
- **Fixed campaign island** gives a beginning, middle, and *end* — a finishable game. That's
  a story you can market ("I beat the island in 45 days") and it removes the paralysis of
  open-ended fitness apps.
- You already shipped **Senbon** (SwiftUI + Vision pose) — the hardest technical piece is
  de-risked. This is Senbon's engine pointed at a game structure.

## 3. Core loop

```
Open app → Map screen → tap the next unlocked node
   → Level briefing (today's challenge: e.g. "40 squats + 20 push-ups")
   → Set up: prop phone, step into frame, AI finds your body
   → Countdown → DO THE REPS (live rep counter + form feedback)
   → Target hit → level clears, node lights up, path animates to next node
   → Rewards: XP, streak +1, stars (based on form/speed), maybe a short saved clip
   → Back to map, next node unlocked
```

One node = one day. The next node unlocks the following calendar day (with grace rules), so
the *pacing* is a day at a time even though the *map* is finite.

## 4. The campaign map (structure)

- **Islands = Worlds.** e.g. World 1 "Beginner Shore", World 2 "Push Peninsula",
  World 3 "Core Canyon", World 4 "Endurance Summit"… each themed around a movement family.
- **Nodes = Days/Levels.** ~10–15 nodes per island. MVP target: **~30 levels total** (one
  month of a beginner program) with a designed difficulty ramp.
- **Boss nodes** at the end of each island: a harder combined challenge (a "test day").
- **Branching (optional, later):** occasional forks — a "rest/mobility" path vs a "grind"
  path — for replay and choice. Ship linear first.
- Progress is a path drawn between nodes; cleared nodes are colored/animated, the current one
  pulses, future ones are locked/grayscale.

### Difficulty model
Each level has a target spec that scales:
```
Level = { movements: [ {exercise, targetReps, restSeconds} ], starThresholds }
```
Difficulty ramps by: more reps → more sets → new movement → tighter form/tempo → boss combos.
Stars (1–3) reward clean form + not stopping, giving reasons to replay.

## 5. AI rep-verification (the technical heart)

**On-device, no server, private.** Uses Vision body-pose detection (same family as Senbon).

- `VNDetectHumanBodyPoseRequest` on the live camera buffer → 17-joint skeleton per frame.
- Per exercise, a small **rep state-machine** watches specific joint angles:
  - **Squat:** hip–knee–ankle angle crosses down-threshold then back up = 1 rep.
  - **Push-up:** shoulder–elbow–wrist angle + torso height oscillation = 1 rep.
  - **Jumping jack / burpee / plank-hold:** each gets its own detector (plank = *hold time*
    with hip-alignment check, not reps).
- **Form gating:** rep only counts if depth/alignment thresholds are met → this is what makes
  it un-cheatable and coaches the user ("go lower").
- **Anti-cheat & UX guardrails:** "no body detected", "get fully in frame", "too fast to be
  real" nudges. Never punish false negatives harshly — offer a manual override with a note so
  a bad-lighting session doesn't rage-quit the user.

**Build order:** ship 3 rock-solid detectors first (squat, push-up, jumping jack). Add more
per island. Each new movement = one new state-machine, not a new system.

## 6. Screens (MVP)

1. **Onboarding** — fitness level, goal, quick calibration (do 5 squats so we tune your range).
2. **Map / Campaign** — the hero screen. Scrollable island with nodes + path.
3. **Level briefing** — today's spec, tips, "Start".
4. **Live workout** — camera + skeleton overlay + big rep counter + form cue + timer.
5. **Level complete** — stars, XP, streak, optional share clip.
6. **Profile / progress** — streak, total reps, islands cleared, badges.
7. **Paywall** — after the first free island.

## 7. Data model (sketch)

```
Campaign  { islands: [Island] }              // shipped as bundled JSON, editable without a build
Island    { id, name, theme, nodes: [Level] }
Level      { id, index, movements: [Movement], starThresholds, bossFlag }
Movement   { exercise: ExerciseType, targetReps | holdSeconds, restSeconds }

UserProgress { currentNodeId, clearedNodeIds: Set, streak, lastPlayedDate, xp }
LevelResult  { levelId, date, repsCounted, stars, formScore, clipURL? }
```
- Content (the campaign) = JSON so you can tune the whole program without shipping a build —
  same pattern as Antes' gospel JSON.
- Local persistence: **SwiftData** (like Panini) or plain Codable + files. Lean SwiftData.
- **No account required to play.** Optional iCloud/CloudKit sync later (you've done CloudKit
  in Panini) so progress survives a new phone.

## 8. Tech stack

| Layer | Choice | Why |
|---|---|---|
| UI | SwiftUI | your default |
| Pose | Vision (`VNDetectHumanBodyPoseRequest`) | reuse Senbon knowledge, on-device, free |
| Camera | AVFoundation capture session | feeds Vision + preview |
| Persistence | SwiftData | local-first, simple |
| Content | Bundled JSON campaign | tune program without a build |
| Sync (later) | CloudKit | cross-device progress |
| Monetization | StoreKit 2 subscription | first island free → subscribe |
| Project | XcodeGen `project.yml` | matches Senbon |

## 9. Monetization

- **First island free** (prove the loop, get the win). Then subscription unlocks the full
  campaign + future islands. Weekly + annual, annual with trial.
- Later: seasonal challenge maps, cosmetic themes for your character/island, streak insurance.
- This is a *habit* product → subscription fits better than one-time.

## 10. MVP scope (what "v1 on the App Store" means)

**In:**
- One free island of ~10 levels + one paid island (~10 levels) = a real ~20-day arc.
- 3 verified exercises (squat, push-up, jumping jack) + plank hold.
- Map screen, live workout with rep counting + form gate, level-complete rewards, streak.
- Local progress (SwiftData). Basic paywall (StoreKit 2).

**Explicitly out (later):** branching paths, social feed, CloudKit sync, avatar cosmetics,
Apple Watch, Android.

## 11. Build phases

- **P0 — Pose spike (1 unit):** bare app, camera + squat counter working reliably in varied
  lighting/angles. *This is the make-or-break; do it before anything pretty.*
- **P1 — Game shell:** map screen, node states, level briefing, JSON campaign loader.
- **P2 — Loop complete:** wire pose → level clear → rewards → streak → persistence.
- **P3 — Content + polish:** 20 designed levels, animations, sound, onboarding/calibration.
- **P4 — Monetization + ship:** paywall, App Store assets, TestFlight, submit.

## 12. Key risks & how we kill them

1. **Pose accuracy across body types / camera angles / lighting** → the #1 risk. Mitigate with
   the P0 spike, a per-user calibration step, generous form thresholds, and a graceful manual
   override. If a rep detector isn't reliable, that exercise doesn't ship.
2. **"Prop the phone" friction** → design the setup screen hard: distance guide, auto-detect
   "you're in frame", 3-2-1 countdown. Support landscape phone-on-floor for push-ups.
3. **Injury / liability** → PAR-Q style screening in onboarding, form cues, rest days, a clear
   "consult a physician" disclaimer. Beginner-safe programming.
4. **Difficulty tuning** → JSON-driven content means you tune without builds; playtest the ramp.
5. **Motivation cliff after the free island** → the paywall lands right after the first
   "I beat a world" dopamine hit, not before value is felt.

## 13. Open decisions (for you)

- **Name & branding.** Ascend is a codename. English-global or Spanish-first (your Antes/
  Preparao audience is LATAM)? A mascot/avatar that levels up with you?
- **Tone/aesthetic.** Bright cartoon-island (Mario/Crash) vs sleek modern-game vs your saved
  "chunky-minimalism" aesthetic applied to a game map.
- **Program design.** Who authors the 20-level curriculum — you, a template, or a trainer?
- **Rest days.** Are they nodes on the map (a "campfire" node) or gaps between play days?

---

### Immediate next step
Green-light **P0 (the pose spike)**. Everything else is standard SwiftUI game-UI work; the only
thing that can kill this concept is unreliable rep detection, so we prove that first. Say the
word and I'll scaffold the XcodeGen project + a working squat counter.
