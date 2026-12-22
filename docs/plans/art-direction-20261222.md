From: game review 2026-12-22 (Human: "sprites are dated, we need pixelated art ... more modern"); folds in `docs/backlog/boss-bar-centre-20261222.md`. Look picked from `docs/research/art-direction-mock-20261222.png`.

# Art direction: the "Ash" look, a proper HUD, enemies in the knight's style

Status: approved by the Human 2026-12-22 (look A "Ash"; scope "Grade + HUD + enemies"; HUD layout "Corner frame").

## Motivation
The dark painted knight clashes with the bright third-party enemies and tiles, he is hard to see,
there is no lighting or fog, and the HUD reads like debug text.

## Goal
One coherent dark-fantasy look: cold washed-out greys with ground fog, enemies drawn like the knight,
and a HUD that reads at a glance. Measured by the acceptance criteria below plus the Human's eye.

## Usability
Played on keyboard/pad and on phones (web). The HUD must stay readable at 480 x 270 and stay in
place on wide or resized screens. The grade must not hide enemies, attacks or pits.

## Decisions and assumptions
- **Grade + fog**: one full-screen shader (`scenes/fx/atmosphere.tscn`), added by every `Level` under the
  HUD. Its numbers (desaturation, tints, fog, vignette) are shader parameters the Human can tune in that one scene.
- **Knight readability**: a faint light outline shader on the knight's sprite.
- **Tiles and backgrounds stay** (third-party); the grade recolours them.
- **Enemies**: the six mobs and the Hellcat are redrawn by Nano Banana *from their current sheets*: same
  frames, same poses, same sizes, new look. So no gameplay, hitbox or timing change. Tools:
  `tools/enemy_sheets.gd` (builds the grids, cuts the results), `tools/nb_restyle.py` (the request).
  Budget US$3 to 6 approved; expected about US$1 to 2.
- Not redrawn: death puff, fireball, orb (effects), villagers, the Old Wanderer.
- **HUD "Corner frame"**: framed bars top-left; potions and a weapon slot (picture + name) bottom-left;
  money as icon + number top-right; boss bar centred at the bottom, anchored so it stays centred.
- Out of scope (to backlog): new enemy animations (skeleton attack, boss moves), real skill
  animations, the spear on the knight's back, better weapon pictures.

## Sections
1. **Atmosphere** — shader, scene, `Level` adds it; knight outline.
2. **HUD** — new layout in `scenes/ui/hud.gd` / `.tscn`; boss bar anchoring.
3. **Enemies** — tools, 17 sheets, swap the frames in the 7 scenes.

## Acceptance criteria
1. Every level shows the grade layer, drawn under the HUD (the HUD keeps its true colours).
2. Money is shown top-right as numbers next to icons, one per kind (ashes, shards, rare shards, red and
   blue sapphires); the old "Ashes ... Shards ..." text line is gone.
3. The weapon in hand is shown bottom-left as its picture plus "Name +level", and changes when you switch.
   Potions sit bottom-left too.
4. The boss bar is centred, and still centred after the screen changes size.
5. Skeleton, Ghost, Hell Hound, Hell Beast, Fire Skull, Dark Ghost and the Hellcat use our redrawn art
   for every animation of theirs listed in the plan, with the same frame counts and frame sizes as before.

Hand-checked (captures): the scene reads as one style; the knight and enemies stand out from the
background; the HUD is readable; nothing important is hidden by fog.

## Deviations
(none yet)
