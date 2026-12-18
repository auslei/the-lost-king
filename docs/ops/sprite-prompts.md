# Making our own sprites with AI — prompts and workflow

## Nano Banana 3 via OpenRouter (trying 2026-12-18)
Best match to `reference.png` so far. About 4 US cents a picture.
- **Key:** `OPENROUTER_API_KEY` in `.env` (gitignored, never committed).
- **Generate:** `python3 tools/nb_gen.py <name> <try>` reads `tools/nb_prompts/<name>.txt`, attaches
  `reference.png`, saves `assets/sprites/knight/nb_raw/<name>_<try>.jpg` (it sends JPEG).
- **Into the game:** add a row to `STRIPS` in `tools/nb_strips.gd`, then
  `Godot --headless --path . -s res://tools/nb_strips.gd`. It keys out the magenta background,
  shrinks so the sheet's tallest pose is the height in `STRIPS` (set by eye: idle 48 px; a leaning
  run's tallest pose is lower, 43), snaps to the knight palette and lines
  frames up on the hero anchor (100 x 80 cells, feet row 58, legs on x = 52).
- **Known habits:** asked for 8 frames in a 4 x 2 grid, it draws 4 poses and repeats them;
  sometimes draws a sword instead of the lance or adds grid lines (say "NOT a sword", "no grid lines").
  The tool can list a frame twice to fill the slots the scene expects.
- **Weapon animations** (attacks, block, parry): the prompt says no weapon anywhere and an empty
  gripping fist; the game draws the weapon. Then set `Player.HAND`: read the fist on the full-size
  sheet, convert with the offset/scale `nb_strips.gd` prints
  (strip = (sheet point - cell corner - 6) * scale + offset). Light attack frame 1 = arm out and heavy
  frames 4-5 = the slam (`STRIKE` in attack.gd), so keep that order.
- **Shield (decided 2026-12-18):** the knight has a shield only in `block` and `parry` (parry = shield
  bash), drawn into the art on the front arm; the weapon trails behind in the back hand (HAND angle 150).
  Other animations have no shield.
- **Keep one build:** sheets differ in angle (flat profile vs turned slightly to the viewer), which
  reads as a different size in game. To match, attach an existing sheet as an extra picture:
  `python3 tools/nb_gen.py idle 2 assets/sprites/knight/nb_raw/hurt_1.jpg` (the idle prompt says how).

## PixelLab (preferred, tried 2026-12-16)
PixelLab is connected to Claude Code (MCP `pixellab`), so Claude makes and wires sprites directly.
- **Knight character id:** `baee0d37-9d80-4451-af37-032158742d39` (64 px, side view, 4 directions,
  built from the front + side views of `assets/sprites/knight/reference.png`, each converted with
  `image_to_pixelart` faithful 64 × 64).
- **What worked:** `animate_character` with a **template clip** (`template_animation_id`, skeleton mode),
  `directions=["east"]` only: ~3 generations each, stable frames. Free-form `v3` text animations (1 gen)
  drifted between frames — use them only for moves no template covers, and retry.
- **Into the game:** `tools/knight_strips.gd` lines frames up on the old hero anchor (cell 100 × 80, feet on
  row 58, legs/hips centred on x = 52, one shift per animation) into `assets/sprites/knight/knight_<anim>.png`;
  add a row to its `STRIPS` table for each new animation, then swap it into `Body/Sprite`'s SpriteFrames.
- Tried and rejected: `fight-stance-idle-8-frames` (a boxer's fists-up guard; odd for a knight with empty hands).
- Trial raw downloads and GIFs: `assets/sprites/knight/pixellab_test/` (ignored by Godot).

The ChatGPT route below still works for drafts; PixelLab replaces its cleanup steps.

# ChatGPT / Gemini route

Goal: replace the placeholder art (`docs/ops/sprites.md`) with our own, in the style
rules of `docs/ops/art-spec.md`. This file holds the prompts. Start: **the hero**.
Mobs come later (same workflow, own section each).

## What AI is good and bad at here

| Good | Weak |
|---|---|
| Designing the character: look, colours, silhouette | Many frames of the **same** character at the **same** size |
| Single key poses (attack, block, death) | Keeping armour details, size and feet position identical frame to frame |
| A palette | True pixel art: it often blurs, adds soft shading, or uses 200 colours |

So: **AI designs and drafts; you clean up** in a pixel editor —
[Aseprite](https://www.aseprite.org/) (paid, the standard) or LibreSprite (free).
Expect 10–30 minutes of cleanup per animation. Other tools made for pixel-art
animation exist (e.g. PixelLab, Retro Diffusion); worth trying — check their current features and terms.

**About Elden Ring:** we aim for its *mood* (worn armour, tattered cloth, muted gold,
melancholy, ember light), with **our own knight**. Don't name the game or its characters in
prompts: it pushes the AI toward copies of their designs, which we can't use (and the art spec says: our own designs).

## The workflow (per character)

1. **Character sheet** (prompt A below). You have this for the hero. It is the reference:
   attach it to **every** animation prompt.
2. **One animation per request.** (Read "Weapons" below first: the lance is in every picture.) Copy a prompt from "Hero animation prompts" below as it is;
   nothing to fill in. A new chat now and then helps if the knight starts drifting.
3. **Clean up** (checklist below): shrink to real size, snap colours to the palette, line the frames up,
   move the weapon to its own layer.
4. Save the PNGs in `assets/sprites/knight/` and tell Claude "new knight sprites are in".
   Claude slices them and wires them into the game.

Why no palette in the prompts: the attached sheet already shows the colours. AI still sneaks in
extra shades, so the palette is used in cleanup (step 2 of the checklist) to snap them back.

Tips when frames drift:
- Say "keep the design **identical** to the attached sheet" (the prompts already do) and re-attach it.
- Ask for **fewer frames** (just the key poses) and draw the in-betweens yourself.
- If one frame is bad, ask to redo only that frame, then paste it in during cleanup.

## Weapons: a separate layer, split off in cleanup (decided 2026-12-16)

The weapon is its own sprite on top of the knight (see `docs/research/weapon-sprites-20261216.md`).
AI can't draw a separate weapon that lines up with the hand, so:

1. **Generate every animation with the lance in the picture.** The prompts below already say where:
   - **In hand:** attacks, skill, block / block_hit / parry.
   - **On the back** (strapped diagonally): everything else (idle, run, jump, roll, hurt, death, drink, climb).
2. **In cleanup, move the lance pixels to their own layer** and export two strips with the same frames:
   `knight_run.png` (knight only) and `lance_run.png` (lance only).
   They line up exactly because they came from one picture.
3. **Other weapons of the same type** (thrust: lance; swing: greatsword, scythe; quick: daggers):
   redraw only the weapon layer. For "on the back" animations that is one small picture, pasted
   on every frame and nudged 1 px with the body.
4. **Attacks per type:** the thrust set (lance) is below. Swing and quick attack sets come later,
   when those weapons get art; until then they reuse the lance poses.

---

## The hero: "the Knight"

### Who he is (for the design)
A knight who woke at a shrine in the End World with no memory. Searching for the lost King.
Weary, quiet, persistent. Not shiny: everything he wears is old, dented, and ash-stained.
Read at 48 px tall, he needs a **strong silhouette**: closed helm with a glowing slit, ragged
cape, long lance.

### Palette (for cleanup, not for prompts)
18 colours. Save them once as `knight.gpl` in Aseprite / LibreSprite.
- Outline / deepest shadow: `#0e0c12`
- Steel (blackened): `#1d1c24`, `#2e2d38`, `#4a4957`, `#6d6c7a`, `#9a99a6` (highlight only)
- Cloak (ash grey-olive): `#1f2219`, `#353a2a`, `#545a43`, `#7a7f63`
- Tarnished gold trim: `#4d3b1c`, `#8a6a2e`, `#c39a4a`
- Leather: `#2b1b14`, `#4e3324`
- Ember glow (visor slit, rare accents): `#e0662a`, `#ffb04a`

### A. Character sheet (done for the hero)
```
Character design sheet for an original dark-fantasy knight, pixel art style.
Show the same character three times side by side: front view, side view facing right, back view.
Full body, standing, neutral pose. Plain flat light-grey background.

The knight: tall and lean, slightly hunched, weary posture. Closed rounded great helm with a single
narrow horizontal visor slit; a faint ember-orange glow inside the slit. Blackened, dented steel
plate armour over dark chainmail, thin tarnished-gold trim on the helm rim and pauldrons. A long
tattered cape in ash grey with an olive tint, draped over the left shoulder, ragged torn hem down to
the calves. Leather belts crossing the waist with a small hanging flask. Holds a long plain iron lance,
point up, in the right hand. Nothing shiny: worn, ash-stained, melancholy. Gothic, solemn mood.
Crisp hard pixel edges, no anti-aliasing, no blur, no soft gradients, muted limited colours.
```

### Hero animation prompts

Attach the character sheet, then paste one block. 12 requests in all (some animations share a
sheet). FPS = how fast the game plays it; you need it when previewing in cleanup.

| # | Sheet | Becomes | Frames | FPS |
|---|---|---|---|---|
| 1 | idle | `knight_idle.png` | 6 | 6 |
| 2 | run | `knight_run.png` | 8 | 12 |
| 3 | jump / fall / land | `knight_jump.png, knight_fall.png, knight_land.png` | 2 + 2 + 2 | 8 / 8 / 12 |
| 4 | attack_light | `knight_attack_light.png` | 5 | 14 |
| 5 | attack_heavy | `knight_attack_heavy.png` | 7 | 10 |
| 6 | roll | `knight_roll.png` | 6 | 16 |
| 7 | block / block_hit / parry | `knight_block.png, knight_block_hit.png, knight_parry.png` | 2 + 2 + 4 | 8 / 12 / 16 |
| 8 | hurt | `knight_hurt.png` | 2 | 10 |
| 9 | death | `knight_death.png` | 8 | 8 |
| 10 | drink | `knight_drink.png` | 6 | 8 |
| 11 | climb | `knight_climb.png` | 4 | 8 |
| 12 | skill_charge | `knight_skill_charge.png` | 6 | 12 |

For the shared sheets: in cleanup, cut them into the separate files listed (e.g. frames 1-2 → `knight_jump.png`).

#### 1. idle
```
Idle breathing, 6 frames.
Frames: 1 neutral stand, hands empty and relaxed, lance strapped diagonally across his back · 2 chest rises slightly · 3 shoulders up a little, cape sways back · 4 hold · 5 exhale, shoulders down · 6 same as frame 1. Subtle: only breathing and the cape move.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

#### 2. run
```
Running cycle, 8 frames.
Frames: hands empty, arms pumping, lance strapped diagonally across his back. 1 right foot touches down · 2 body lowest · 3 legs passing · 4 body highest · 5 left foot touches down · 6 body lowest · 7 legs passing · 8 body highest. Cape streams behind and bounces.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

#### 3. jump / fall / land
```
Jump, fall and land, 6 frames.
Frames: 1 take-off: knees bent, pushing up · 2 rising: legs tucked, cape flowing down behind · 3 falling: legs reaching down, cape lifting up · 4 falling, cape higher · 5 landing impact: deep crouch, cape settling · 6 rising back to stand. Hands empty, lance strapped diagonally across his back.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell, except frames 2-4, where he is in the air (a little higher in the cell).
```

#### 4. attack_light
```
Quick lance thrust (light attack), 5 frames.
Frames: 1 wind-up: lance pulled back, weight on the back foot · 2 thrust starts, front foot steps · 3 full extension, lance straight out at chest height (the hit) · 4 hold extended · 5 pull back to stance.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

#### 5. attack_heavy
```
Heavy overhead chop, 7 frames: a big two-handed blow that swings the lance from high above the head DOWN to the ground in front.
Frames: 1 wind-up: lance raised high above the head with both hands, body leaning back, coiled · 2 hold (the warning pose) · 3 the lance starts coming down, a step forward · 4 lance halfway down, level in front of the chest · 5 lance tip slammed into the ground in front, body bent forward and low (the hit) · 6 hold, lance on the ground · 7 lift the lance and return to stance.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

#### 6. roll
```
Forward dodge roll, 6 frames.
Frames: 1 duck and lean forward · 2 tucked into a ball, cape wrapping round · 3 upside down mid-roll · 4 tucked ball · 5 coming up on one knee · 6 standing. Lance strapped across his back the whole time.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

#### 7. block / block_hit / parry
```
Guarding, 8 frames.
Frames: 1 raising the guard: lance shaft held diagonally across the body · 2 braced guard · 3 blow lands: pushed back half a step, guard rattled, sparks off the shaft · 4 back to braced guard · 5 parry start: guard · 6 snaps the shaft outward and up to knock a blow aside · 7 shaft high, body open (the parry moment) · 8 back to guard.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

#### 8. hurt
```
Getting hit, 2 frames.
Frames: 1 recoil: head and shoulders thrown back, one foot lifted · 2 stagger, hunched. Hands empty, lance strapped across his back.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

#### 9. death
```
Death, 8 frames.
Frames: 1 hit hard, recoil · 2 staggers, arms hanging · 3 falls to one knee · 4 on one knee, head bowed · 5 tipping forward · 6 falling · 7 face down on the ground, cape over him · 8 lying still. The lance stays strapped across his back.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

#### 10. drink
```
Drinking a potion, 6 frames.
Frames: 1 lance strapped across his back, hand to the belt · 2 brings the small flask up · 3 lifts the flask to the visor slit · 4 drinking, the ember glow in the slit brightens · 5 lowers the flask · 6 back to stance.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

#### 11. climb
```
Climbing a ladder, 4 frames, seen from BEHIND (back to the camera), lance strapped diagonally across his back.
Frames: 1 right hand up, left foot up · 2 pulling up · 3 left hand up, right foot up · 4 pulling up. Loops. (Draw the ladder rungs faintly or not at all.)

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

#### 12. skill_charge
```
Charging rush (lance skill), 6 frames.
Frames: 1 crouch low, lance levelled, ember glow on the tip (the warning pose) · 2 hold · 3 bursts forward · 4 sprinting, lance levelled, cape flat behind · 5 same as 4 (it loops while charging) · 6 skids to a stop.

Use the attached character sheet: same knight, same design, colours and proportions, identical in every frame.
Side view, facing right. Pixel art: crisp hard pixels, no anti-aliasing, no blur, no gradients, no motion-blur smears. 1-pixel dark outline.
Format: a grid of square cells, 4 cells per row, filled left to right, then the next row. Each cell is 256x256 (a 64x64 game sprite drawn at 4x: every game pixel is a 4x4 block). One frame per cell, nothing crossing into the next cell. Transparent background (or plain flat light grey if transparent is not possible). No text, no numbers, no frame borders.
The knight is about 192 px tall in every cell, centred horizontally, feet on the same line near the bottom of the cell.
```

Later, when other weapon types get their own sets: `skill_slam` (greatsword), `skill_flurry` (daggers), and attack sets per type.

---

## Cleanup checklist (Aseprite / LibreSprite)

1. Open the PNG. If it has a grey background, remove it (Magic Wand on the background → Delete).
   **Sprite → Sprite Size** → 25 %, method **Nearest neighbour** (undoes the 4× scale).
2. **Sprite → Color Mode → Indexed**, using our palette (save the palette once as `knight.gpl`;
   Aseprite: Palette menu → Load). Stray colours snap to ours; repaint any that look wrong.
3. **File → Import Sprite Sheet**, type **By rows**, cell 64 × 64, so each frame is its own frame.
   (AI won't hit the grid exactly: nudge frames that sit off-centre.)
4. Check every frame: feet on the **same bottom line**, body **centred**, no blurry pixels, outline closed.
   Use onion skin (shows the previous frame faintly) to spot jumps in size or position.
5. Play the animation at the FPS in the table. Fix jitter by nudging frames 1 px.
6. **File → Export Sprite Sheet**: Horizontal strip, no padding, PNG, transparent.
   Name it as in the table (`knight_run.png`…) and save into `assets/sprites/knight/`.
7. Hide the knight layer and export again as the weapon strip (`lance_<animation>.png`), same frames.
8. Ask Claude to wire it in. (Credits: our own art — add a row "AI-assisted, cleaned by us" in `docs/ops/credits.md`.)

## Mobs (to do)
Same workflow: A character sheet → one prompt per animation. Sizes from the art spec
(normal mob 64 × 64, large 96 × 96, boss 128–192). Next to write: Skeleton, Hell Hound, Fire Skull,
Hell Beast, Dark Ghost, Ghost, Hellcat (boss).
