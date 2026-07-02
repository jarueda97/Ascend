# Ascend — Character Identity plan (v0.1)

> Goal: turn the 4 classes from bare glyphs (▦ ▲ » ◈) into **characters** — each with a
> real emblem/logo, a full pixel avatar, an accent color, a personality, and an **animated
> workout avatar that acts out the story reskin synced to your reps**.
>
> Decisions locked (2026-07-02): **deepen the 4** (not expand roster) · **SwiftUI-drawn**
> (pixel/vector, zero external assets, CRT green-on-ink) · depth = **logos + avatars +
> animated workout avatar**. Ties into [[project_ascend]] and the story design in
> `docs/STORY_AND_CLASSES.md`.

---

## 1. The 4 characters

Each class gets: an **emblem** (logo mark), an **accent** (secondary color — green stays the
app primary; the accent tints the emblem detail, avatar visor, class chip glow, and the
creator selection), a **silhouette** (avatar build + prop), a **personality/voice**, and a
**workout action** (what the avatar does per rep, mapped to `SquatCounter.Feedback`).

### BASTIÓN — *el muro que no cae* · Fuerza / piernas
- **Accent:** verde núcleo `#2EE66D` (the anchor class).
- **Emblem:** a battlement/shield — chunky brick square with a crenellated top.
- **Silhouette:** broad, heavy, riot-slab/barricade on one arm, horizontal-visor helmet.
- **Voice:** grave, inmovible. "el muro no cae."
- **Workout action:** braces a slab — pushes a portcullis DOWN as you descend, holds at bottom.

### DEMOLEDOR — *rompe concreto a mano limpia* · Potencia / empuje
- **Accent:** ámbar `#FFC53B` (heat, sparks).
- **Emblem:** a sledgehammer head / triangular wedge with a crack.
- **Silhouette:** lean-muscular, sledgehammer, bandana + goggles, exposed forearms.
- **Voice:** explosivo, retador. "a mano limpia."
- **Workout action:** hammer-slam — winds up on descent, STRIKES at bottom (spark + impact).

### MENSAJERO — *nunca deja de correr* · Cardio
- **Accent:** cian `#4CD9FF` (speed, electric).
- **Emblem:** stacked chevrons / winged-boot / speed-lines.
- **Silhouette:** slim, light, messenger satchel, running goggles, wind-swept.
- **Voice:** inquieto, veloz. "no me alcanzas."
- **Workout action:** stride — pumps/relights a beacon each rep; motion trails.

### INGENIERO — *mantiene las luces encendidas* · Core / holds
- **Accent:** violeta `#B98CFF` (**new** palette token; keeps 4 distinct accents. Red stays
  reserved for danger/incursión).
- **Emblem:** a reactor-core diamond / gear.
- **Silhouette:** goggles up, tool belt, wrench/multitool, steady stance.
- **Voice:** preciso, metódico. "todo bajo control."
- **Workout action:** charges a core — the diamond fills/glows as you rep, locks at bottom.

> Accents are a *proposal*: green stays primary everywhere; accents are used sparingly so the
> app still reads as one green arcade system. Fully reversible to "all green" if it dilutes the
> identity — decide after seeing Unit 1.

---

## 2. Technical architecture (all SwiftUI-drawn)

### 2.1 `ClassIdentity` (data)
Extend `AscendClass` (in `AscendDesign.swift`) with computed identity:
```
extension AscendClass {
  var accent: Color        // per-class secondary tint
  var tagline: String      // personality line
  var silhouette: AvatarSpec   // sprite grids + prop
}
```
Keeps one source of truth; `name/role/phrase/perk/crest` already live here.

### 2.2 Emblem — `ClassEmblem(klass:size:)`
A reusable View drawn with `Shape`/`Canvas` (chunky, hard-edged, 2–3px "pixel" cells). One
per class. **Replaces the glyph crest everywhere**: `CrestChip`, creator card, map chip,
paywall header, HUD chip, complete screen.

### 2.3 Pixel-avatar engine — `PixelSprite(grid:palette:)`
A tiny in-code pixel-art system: an avatar is a small grid (`[[Int]]`, ~16×24) of palette
indices, rendered by a `Canvas` that fills cells as squares. Gives real pixel-art character
with **no image assets**, fully tweakable, and animatable by swapping grids per pose.
- `ClassAvatar(klass:pose:size:)` picks the right grid for a `Pose`.
- `Pose`: `idle`, `ready`, `descend`, `bottom`, `victory`.
- Palette per class = ink outline + skin + accent (visor/prop) + green highlight.

### 2.4 Animated workout avatar — `WorkoutAvatar(klass:feedback:repTick:)`
Maps `SquatCounter.Feedback` → pose and animates between them:
`standing→ready`, `descending→descend`, `bottom→bottom`, plus a **rep-landed flourish**
(driven by `counter.lastRepAt`) that fires the class action (hammer spark, beacon light,
core lock, slab slam). Small, cornered/semi-transparent so it doesn't fight the camera feed.
Purely a function of already-published counter state — no new engine work.

---

## 3. Where each asset appears

| Surface | Emblem | Avatar |
|---|---|---|
| Character creator | ✓ (card + big) | ✓ full, `idle`, rotates pose on select |
| Sector map (`CrestChip`) | ✓ | small `idle` (optional) |
| Workout HUD | ✓ chip | ✓ **animated**, synced to reps |
| Paywall header | ✓ (selected class) | ✓ `ready` |
| Level complete | ✓ | ✓ `victory` |
| Story / share card | — | ✓ (later) |

---

## 4. Build order (units)

- **Unit 1 — Emblems + accents.** `ClassIdentity` (accent, tagline) + `ClassEmblem` (4
  logos) + violet palette token. Swap glyph crests everywhere. *Low risk, immediate payoff.*
- **Unit 2 — Static avatars.** `PixelSprite` engine + 4 `idle`/`ready` avatars. Wire into
  creator, paywall, complete. *This is where they become "characters."*
- **Unit 3 — Animated workout avatar.** `descend`/`bottom`/`victory` poses + `WorkoutAvatar`
  synced to `SquatCounter` + per-class rep flourish on the workout screen. *The design hook.*
- **Unit 4 — Personality + polish.** Taglines in creator/paywall; accent wired into selection
  states + emblem glow; optional AVSpeech class cue on level start.
- **Unit 5 (optional) — Character share card.** Story-format 1080×1920 with avatar + emblem
  for social (mirrors Senbon's ShareCard).

Ship 1→2→3 in order; each is independently shippable and screenshot-able.

---

## 5. Risks & open questions

- **Pixel-art authoring effort.** Hand-coding grids for 4 classes × ~5 poses is the bulk of
  the work. Mitigate: a compact sprite DSL + start with strong *silhouettes* (readable at
  small size) before detailing. Reuse a shared body grid, vary prop/visor/stance per class.
- **Accent vs green identity.** Per-class accents could dilute the green brand. Kept secondary;
  reversible after Unit 1.
- **HUD clutter.** Animated avatar over the live camera could distract. Keep it small,
  cornered, low-opacity; A/B against "emblem-only."
- **Open:** (a) accents per class or all-green? (b) avatar placement on the workout HUD —
  corner companion vs behind the build-meter? (c) personality = text only, or add voice?
```
