# Ascend — P0 Pose Spike

Calisthenics campaign-map fitness game. This is the **P0 spike**: a bare app that
proves on-device squat rep-detection is reliable before any game/map UI is built.
See `PLAN.md` for the full product plan.

## What's here

A single screen (`RepCounterView`) that:
- Runs the front camera + `VNDetectHumanBodyPoseRequest` (via `PoseDetector`).
- Counts squats with a **form-gated** state machine (`SquatCounter`): a rep only
  counts on a full standing → deep → standing cycle, so shallow squats don't score.
- Shows a big rep counter, live coaching cue, a skeleton overlay, and a **debug
  badge with the live knee angle** for calibrating thresholds.

```
Ascend/
  Vision/PoseDetector.swift    body-pose → PoseSnapshot + angle helper
  Vision/SquatCounter.swift    form-gated rep state machine (tunables at top)
  Vision/PosePresenter.swift   publishes pose for the overlay
  Camera/CameraCoordinator.swift  capture session, throttled to 15 FPS
  Camera/CameraView.swift      preview layer (mirrored portrait)
  UI/RepCounterView.swift      the spike screen
  UI/PoseOverlay.swift         skeleton drawing
```

## Build & run

XcodeGen wasn't installed on the scaffolding machine, so the `.xcodeproj` isn't
generated yet. To open in Xcode:

```bash
brew install xcodegen        # if needed
cd ~/Documents/JR/Dev/Ascend
xcodegen generate
open Ascend.xcodeproj
```

Then set your Development Team in signing and run on a **physical device** (the
camera + Vision won't work in the Simulator). Prop the phone up so your whole
body is in frame and do squats.

Sanity check without generating the project (type-checks against the iOS SDK):

```bash
xcrun --sdk iphoneos swiftc -typecheck -target arm64-apple-ios17.0 \
  -sdk "$(xcrun --sdk iphoneos --show-sdk-path)" $(find Ascend -name "*.swift")
```

## Calibration (the point of this spike)

Watch the **live angle** in the top-right badge while squatting and tell me:
- Standing angle (should read ~165–180°).
- Your comfortable bottom angle.
- Whether reps count fairly at different distances / camera heights / lighting.

Then I tune these in `Vision/SquatCounter.swift`:
- `depthThreshold` (110°) — must dip below to count a rep.
- `standThreshold` (155°) — must rise above to complete the rep.
- `minRepInterval` (0.4s) — debounce between reps.
- `smoothingWeight` (0.6) — angle smoothing vs. responsiveness.

Front-on framing under-reads depth vs. side-on; expect to nudge `depthThreshold`.
