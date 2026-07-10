# Kling asset generation plan — Ascend: The Regrowth

Style base (append to every in-app prompt): retro-arcade pixel art, near-black
#0B0B0E background, neon green #2EE66D accents, chunky 16-bit pixel clusters,
CRT scanline mood, high contrast, no text/letters/watermark.

Pipeline: style anchor (EL CENTINELA) approved first → remaining images via
image_to_image with the anchor URL as `image_1` reference for style lock.
Model: gemini-3-pro-image · 2k. Portraits 1:1 · scenes 16:9 · icons 1:1.

## Batch 1 — Boss portraits (7 · 1:1)

| # | Boss | Sector/theme | Subject |
|---|------|-------------|---------|
| 1 | EL CENTINELA (ANCHOR) | S2 LA RED | rogue surveillance machine tower, one huge red eye-lens, antenna spikes |
| 2 | SAQUEADORES DEL YERMO | S1 EL MURO | wasteland raider warlord bust, scrap-metal armor, red goggles, jagged silhouette crew behind |
| 3 | LA PLAGA | S3 LOS CAMPOS | living swarm-cloud devouring green crops, thousands of red-eyed specks forming a maw |
| 4 | EL ARIETE | proc: wall | colossal siege battering-ram machine, reinforced steel head shaped like a fist |
| 5 | EL APAGÓN | proc: grid | darkness entity strangling a power grid, dead bulbs, one live green wire resisting |
| 6 | LA SEQUÍA | proc: fields | skeletal drought spirit, cracked-earth skin, withered stalks, dust halo |
| 7 | LA CRECIDA | proc: water | towering flood wave with debris teeth swallowing an aqueduct arch |

## Batch 2 — La Horda (2 · 16:9)

| # | Asset | Subject |
|---|-------|---------|
| 8 | horda_intro | endless horde of red-eyed silhouettes cresting a ruined hill toward the viewer, lone green-lit survivor foreground bottom-center, oppressive scale |
| 9 | horda_over | aftermath: field of fallen red silhouettes fading, survivor standing atop rubble, green dawn glow |

## Batch 3 — Sector story scenes (4 · 16:9)

| # | Theme | Subject |
|---|-------|---------|
| 10 | wall | half-rebuilt city rampart at night, scaffolding, green work-lights, ruins beyond |
| 11 | grid | dead power grid awakening — one substation lit green, cables running into dark city |
| 12 | fields | first green sprouts in cracked wasteland soil, irrigation lines, greenhouse skeleton |
| 13 | water | ruined roman-style aqueduct partially restored, water flowing again, green moss |

## Batch 4 — Alt app icons (4 · 1:1, OPAQUE, no rounded corners)

Prompts verbatim from asset-prompts.html (already written):
| # | Icon | Emblem | Accent |
|---|------|--------|--------|
| 14 | AppIcon-Bastion | fortified wall / bastion shield | green #2EE66D |
| 15 | AppIcon-Demolisher | crossed sledgehammers / demolition fist | amber #FFC24B |
| 16 | AppIcon-Messenger | winged boot / speed-bolt | cyan #57e0ff |
| 17 | AppIcon-Engineer | interlocking gear + wrench | violet #B98CFF |

## Wiring after generation

- Boss portraits → Assets.xcassets `boss_*.imageset` (downscale 1024, sips) →
  show on StoryCardView boss variant + LevelBriefingView boss days.
  Procedural bosses map by theme pack name.
- Horda art → `horda_intro`/`horda_over` imagesets → EndlessIntroView /
  EndlessCompleteView backdrop (dimmed, behind content).
- Scenes → `scene_<theme>.imageset` → StoryCardView intro variant per sector theme.
- Icons → AppIcon-*.appiconset alternates + CFBundleAlternateIcons in
  project.yml info properties + setAlternateIconName picker in ProfileView
  (unlock idea: icon = your class, unlocks at sector clear).

Costs: ~20 credits/image at 2k → full set ≈ 350-400 credits (balance 2,356).
URLs expire 24h — download immediately to marketing/kling/ then import.
