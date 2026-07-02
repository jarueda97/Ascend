# Ascend — Story & Classes design (v0.1)

> World theme: **post-apocalyptic rebuild**. Every rep physically rebuilds a dead
> city. The campaign map = reclaiming sectors; each node = one day's work on the
> reconstruction. Aesthetic: arcade-brutalist / retro-CRT, neon green on ink.
> All narrative is **bundled JSON** — tune the whole story without shipping a build
> (same pattern as Antes' gospel JSON).

---

## 1. The core insight (non-negotiable)

The phone can only detect **real exercises** via Vision pose (a squat, a push-up, a
plank). We do **not** fake new movements. Instead we **reskin the rep**: you do a real
push-up, and your pixel avatar drives a beam / hammers a joint / raises a wall *in sync
with each detected rep*. The physical motion is honest; the fiction is the paint.

**Form gating = story stakes.** A shallow squat doesn't count — narrated as "la
barricada resbala." A clean, deep rep lands with a spark + *CLANG* and advances the
build meter. The thing that makes the counter un-cheatable is the thing that makes the
story tense.

---

## 2. The world — "El Rebrote"

15 years after **el Colapso**, the wasteland is winning. You are an **Ascendente**: one
of the few who can still do the physical work of rebuilding. Your home settlement,
**Refugio**, is dying — walls breached, grid dark, water dry. You reclaim the dead city
**sector by sector**, and every beacon you relight calls more survivors home. Beat the
map = the city breathes again.

Tension comes from two forces the wasteland throws back at you:
- **Los Saqueadores** — raiders who hit at boss nodes ("Incursiones").
- **El óxido / la Tormenta** — decay & storms; hold-time trials are you holding the
  line against them.

### Map = sectors (worlds)
| Sector | Theme | Movement family focus |
|---|---|---|
| **1 · El Muro** | the perimeter wall | squats / lower-body (bracing, barricades) |
| **2 · La Red** | the power grid | cardio (running the lines, relighting) |
| **3 · El Núcleo** | reactor & water | core / holds (stabilizing) |
| **4 · La Cima** | the signal tower | mixed + bosses (the final climb) |

Each sector ends in a **boss node** (a big repair under a raider incursion — a combined
challenge / "test day").

---

## 3. Reps → story actions (the reskin table)

Detection is unchanged; only the fiction + avatar animation + meter change.

| You physically do | Default post-apo action | Build meter reads |
|---|---|---|
| **Squat** (deep) | Baja la barricada / afianza los pilares | `AFIANZA EL MURO 12/40` |
| **Push-up** | Clava las vigas / levanta el muro (hammer beams) | `LEVANTA ▓▓▓▓░░ 12/20` |
| **Plank** (hold) | Estabiliza el reactor / aguanta el portón | `AGUANTA 0:22` |
| **Jumping jack** | Restaura la red / enciende las señales | `RESTAURA 6/15` |
| **Burpee** | Embiste los escombros / despeja el paso | `DESPEJA 4/10` |

Clean rep → spark + *CLANG* + meter tick. Shallow/fast rep → "resbala," no tick.

---

## 4. The 4 classes

A clean quadrant that is **also a balanced training split** (class = real fitness
variety, not just cosmetics). Everyone plays the same campaign; your class **reskins the
avatar + rewrites narration + grants one perk**. Class-specific *branch levels* come
later. Class shows as a **crest + color accent** on the HUD and map.

### 1. BASTIÓN — *el muro que no cae*  ·  Fuerza / tren inferior
- **Signature:** sentadillas, wall-sits, zancadas.
- **Reskin:** bracing gates, afianzando barricadas, holding the line.
- **Perk — Aguante:** slightly more forgiving form window + bonus for depth.
- **For:** players who want to feel strong and unbreakable.

### 2. DEMOLEDOR — *rompe concreto a mano limpia*  ·  Potencia / empuje superior
- **Signature:** flexiones, burpees, fondos.
- **Reskin:** driving beams, ground-slams, smashing rubble.
- **Perk — Combo:** clean reps at steady tempo build a multiplier (sparks + rising pitch).
- **For:** the explosive, aggressive player.

### 3. MENSAJERO — *nunca deja de correr*  ·  Cardio / resistencia
- **Signature:** jumping jacks, high knees, mountain climbers.
- **Reskin:** supply sprints, relighting the grid, outrunning the storm.
- **Perk — Racha:** streak & XP bonus, faster stamina recovery.
- **For:** the endurance / sweat crowd.

### 4. INGENIERO — *mantiene las luces encendidas*  ·  Core / control
- **Signature:** planks, hollow holds, movilidad.
- **Reskin:** stabilizing the reactor, holding the circuit, defusing.
- **Perk — Precisión:** clean form/alignment grants bonus stars ("carga").
- **For:** the control / mobility player.

### Character creator (flow)
Pick class → pick a pixel avatar (skin/visor/crest in the green-on-ink palette) →
one-line origin ("Sobreviviente del Sector 7"). Stored in `UserProfile`. Purely
cosmetic + one perk at MVP — no stat min-maxing to gate content.

---

## 5. Story delivery — the CRT textbox

Retro RPG textbox cards **before** (mission) and **after** (payoff) each node. 2–3 lines,
typed-in scanline style — peak arcade aesthetic, and free content-wise (JSON).

```
┌────────────────────────────────────────┐
│  ▓ SECTOR 1 · EL MURO ▓                  │
│                                          │
│  La brecha norte se abre otra vez.       │
│  Afianza el muro: 40 sentadillas         │
│  antes de que caiga la noche. ▏          │
│                          [ A ] continuar │
└────────────────────────────────────────┘
```

Boss nodes get a named enemy + an incursion beat. Finishing a sector = a chapter card
("Sector 1 asegurado. 12 supervivientes vuelven a casa.").

---

## 6. Data model (additions to the existing plan)

The `Level` already has `movements`. We add a `story` layer + a per-class reskin table.
Content stays JSON so the whole narrative is tunable without a build.

```
Campaign   { sectors: [Sector] }
Sector     { id, name, theme, nodes: [Level] }
Level      { id, index, story, movements: [Movement], starThresholds, bossFlag }

Story      { intro: [String], outro: [String], bossName?: String }
Movement   { exercise, targetReps | holdSeconds, restSeconds,
             reskin: Reskin }                       // default (class-agnostic) fiction
Reskin     { verb: "AFIANZA EL MURO", meterStyle: "wall"|"forge"|"hold"|"grid"|"clear",
             sfx: "clang"|"clank"|"hum" }

// Optional per-class overrides, resolved at runtime by the player's class:
ClassReskin[classID][exercise] = { animation, verb, narration }

UserProfile { classID, avatar, name, streak, xp, clearedNodeIds }
```

Resolution order for a rep's fiction: `ClassReskin[class][exercise]` → else
`Movement.reskin` → else a hard-coded default. So authoring a level needs zero class
knowledge; classes layer on top.

---

## 7. Build order (keeps the P0 discipline)

1. **Content model + loader** — Codable structs above, load `sector1.json` from the
   bundle. (No new detectors — reuse the squat counter.)
2. **CRT textbox UI** (`StoryCard`) — intro/outro cards in the arcade style.
3. **Story meter** — swap the raw rep number for the reskinned build meter on the
   workout HUD (drop-in over the current `ArcadeScore`).
4. **Character creator + class perks** — select screen, `UserProfile` persistence
   (SwiftData), wire the one perk each.
5. **Class reskin overrides** — the `ClassReskin` layer + per-class avatar animations.

Ship 1–3 first: that alone turns the squat spike into "Sector 1, Node 1" of a real game.
```
