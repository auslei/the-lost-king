# Making our own sprites with AI (ChatGPT / Gemini) — prompts and workflow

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

1. **Design sheet** — prompt A below. Generate until you like it. This picture is the
   **reference**: attach it to every later prompt.
2. **Reference frame** — prompt B: one idle frame at the real size. Clean it up and fix the palette.
   Everything else is matched to it.
3. **One animation per request** — prompt C + the animation's block. Attach the design sheet
   *and* the cleaned reference frame.
4. **Clean up** (checklist below), export, put the PNGs in `assets/sprites/knight/`.
5. Tell Claude: "new knight sprites are in" — Claude wires them in and updates `docs/ops/sprites.md`.

Tips when frames drift:
- Ask for **fewer frames** (2–3 key poses) and draw the in-betweens yourself.
- Say "keep the design, colours and proportions **identical** to the attached reference".
- Ask for the sheet **at 4× size** (each game pixel = a 4 × 4 block); you shrink it later with
  "nearest neighbour". Small images straight from the AI come out blurry.
- New chat if it keeps drifting; re-attach the references.

## Weapons: decide before drawing attacks

`docs/research/weapon-sprites-20261216.md` recommends, long term, a hero with empty hands plus
a separate weapon layer. AI handles that badly (the weapon won't line up frame to frame).
**First pass: draw the knight holding his lance**, like today's placeholder. That works in the
game straight away (other weapons keep their colour tint). Split weapons into layers later,
when attacks per weapon type are drawn (by hand or an artist).

---

## The hero: "the Knight"

### Who he is (for the design)
A knight who woke at a shrine in the End World with no memory. Searching for the lost King.
Weary, quiet, persistent. Not shiny: everything he wears is old, dented, and ash-stained.
Read at 48 px tall, he needs a **strong silhouette**: closed helm with a glowing slit, ragged
cape, long lance.

### Palette (paste with every prompt)
18 colours. Hex codes:
- Outline / deepest shadow: `#0e0c12`
- Steel (blackened): `#1d1c24`, `#2e2d38`, `#4a4957`, `#6d6c7a`, `#9a99a6` (highlight only)
- Cloak (ash grey-olive): `#1f2219`, `#353a2a`, `#545a43`, `#7a7f63`
- Tarnished gold trim: `#4d3b1c`, `#8a6a2e`, `#c39a4a`
- Leather: `#2b1b14`, `#4e3324`
- Ember glow (visor slit, rare accents): `#e0662a`, `#ffb04a`
- Skin: none visible (fully armoured)

### A. Design sheet (concept, not game-ready)
```
Character design sheet for an original dark-fantasy knight, pixel art style.
Show the same character three times side by side: front view, side view facing right, back view.
Full body, standing, neutral pose. Plain flat light-grey background. Add a row of the palette swatches underneath.

The knight: tall and lean, slightly hunched, weary posture. Closed rounded great helm with a single
narrow horizontal visor slit; a faint ember-orange glow inside the slit. Blackened, dented steel
plate armour over dark chainmail, thin tarnished-gold trim on the helm rim and pauldrons. A long
tattered cape in ash grey with an olive tint, draped over the left shoulder, ragged torn hem down to
the calves. Leather belts crossing the waist with a small hanging flask. Holds a long plain iron lance,
point up, in the right hand. Nothing shiny: worn, ash-stained, melancholy. Gothic, solemn mood.

Pixel art: crisp hard pixel edges, no anti-aliasing, no blur, no soft gradients. Limited palette:
use only these colours: [paste the palette]
```

### B. Reference frame (the real size)
```
Pixel art game sprite of the knight in the attached design sheet, idle standing pose,
side view facing right, lance held upright in the right hand, cape hanging still.

Exact format: one 64x64 pixel cell, drawn at 4x scale (256x256 image, every game pixel a 4x4 block).
The knight is about 48 pixels tall (192 px at 4x), feet on the bottom row of the cell, centred horizontally.
Transparent background. 1-pixel dark outline (#0e0c12) around the silhouette.
Crisp hard pixels, no anti-aliasing, no blur, no gradients, no dithering noise.
Use only these colours: [paste the palette]
Keep the design identical to the attached sheet.
```

### C. Animation sheet (use for every animation below)
```
Pixel art sprite sheet animation of the knight in the attached reference images
(design sheet + idle frame). Keep his design, colours and proportions IDENTICAL to the references.
Animation: [NAME] — [N] frames.
Frames: [paste the frame list]

Exact format: a single horizontal row of [N] cells, each cell 64x64 pixels, drawn at 4x scale
(each cell 256x256, every game pixel a 4x4 block), so the image is [N x 256] x 256 pixels.
Side view, facing right. Feet on the same bottom line in every cell (except where the frame list says
he leaves the ground), character centred in each cell, about 48 pixels tall.
Transparent background. 1-pixel dark outline. Crisp hard pixels, no anti-aliasing, no blur,
no gradients, no motion-blur smears. Use only these colours: [paste the palette]
```

### Hero animations (frame lists to paste into C)

Frame counts match `docs/ops/art-spec.md`. FPS is how fast the game plays them.

| # | Animation (file name) | Frames | FPS | Frame list (paste into prompt C) |
|---|---|---|---|---|
| 1 | idle (`knight_idle.png`) | 6 | 6 | 1 neutral stand, lance upright · 2 chest rises slightly · 3 shoulders up 1 px, cape sways back · 4 hold · 5 exhale, shoulders down · 6 back to 1. Subtle: only breathing and cape. |
| 2 | run (`knight_run.png`) | 8 | 12 | A full running cycle, lance held forward low at the hip: 1 contact right foot · 2 down · 3 passing · 4 up · 5 contact left foot · 6 down · 7 passing · 8 up. Cape streams behind and bounces. |
| 3 | jump (`knight_jump.png`) | 2 | 8 | 1 take-off: knees bent, pushing up · 2 rising: legs tucked, cape flowing down behind. Feet off the ground in frame 2. |
| 4 | fall (`knight_fall.png`) | 2 | 8 | 1 falling: legs reaching down, cape lifting up · 2 same with cape higher (loops). Off the ground. |
| 5 | land (`knight_land.png`) | 2 | 12 | 1 impact crouch, knees deep, cape settling · 2 rising back to stand. |
| 6 | attack_light (`knight_attack_light.png`) | 5 | 14 | Quick lance thrust: 1 wind-up: lance pulled back, weight on back foot (clear telegraph) · 2 thrust starts, front foot steps · 3 full extension, lance straight out at chest height (the hit) · 4 hold extended · 5 pull back to stance. |
| 7 | attack_heavy (`knight_attack_heavy.png`) | 7 | 10 | Big two-handed lunge: 1 deep wind-up, lance high over shoulder, body coiled · 2 hold (telegraph) · 3 step and drive forward · 4 full lunge, lance far out, body low and stretched (the hit) · 5 hold · 6 recover, pull back · 7 stance. |
| 8 | roll (`knight_roll.png`) | 6 | 16 | Forward dodge roll: 1 duck and lean forward · 2 tucked ball, cape wrapping · 3 upside down mid-roll · 4 tucked ball · 5 coming up on one knee · 6 standing up. Lance held close along the body. |
| 9 | block (`knight_block.png`) | 2 | 8 | 1 raising the guard: lance shaft held across the body diagonally, braced · 2 braced guard (held while blocking). |
| 10 | block_hit (`knight_block_hit.png`) | 2 | 12 | 1 pushed back half a step, guard rattled, sparks off the shaft · 2 back to braced guard. |
| 11 | parry (`knight_parry.png`) | 4 | 16 | Sharp deflect: 1 guard · 2 snap the shaft outward-up to knock the blow aside · 3 shaft high, body open (the parry moment) · 4 back to guard. |
| 12 | hurt (`knight_hurt.png`) | 2 | 10 | 1 recoil: head and shoulders thrown back, one foot lifted · 2 stagger, hunched. |
| 13 | death (`knight_death.png`) | 8 | 8 | 1 hit hard, recoil · 2 lance slips · 3 falls to one knee · 4 knee, head bowed, lance dropping · 5 tipping forward · 6 falling · 7 face-down on the ground, cape over him · 8 still (last frame held). Lance lies beside him. |
| 14 | drink (`knight_drink.png`) | 6 | 8 | Drinks from the flask (health/Focus potion): 1 lance planted, hand to belt · 2 flask up · 3 lifts helm visor slightly / flask to the slit · 4 drinking, tiny ember glow brightens · 5 lowers flask · 6 back to stance. |
| 15 | climb (`knight_climb.png`) | 4 | 8 | Climbing a ladder, seen from **behind** (back to camera), lance strapped across his back: 1 right hand up, left foot up · 2 pulling up · 3 left hand up, right foot up · 4 pulling up. Loops. |
| 16 | skill_charge (`knight_skill_charge.png`) | 6 | 12 | The lance skill, a charging rush: 1 crouch low, lance levelled, ember glow on the tip (telegraph) · 2 hold · 3 burst forward · 4 sprinting with lance levelled, cape flat behind · 5 same (loops while charging) · 6 skid to a stop. |

Later, when other weapon types get their own sets: `skill_slam` (greatsword), `skill_flurry` (daggers), and attack sets per type.

---

## Cleanup checklist (Aseprite / LibreSprite)

1. Open the PNG. **Sprite → Sprite Size** → 25 %, method **Nearest neighbour** (undoes the 4× scale).
2. **Sprite → Color Mode → Indexed**, using our palette (save the palette once as `knight.gpl`;
   Aseprite: Palette menu → Load). Stray colours snap to ours; repaint any that look wrong.
3. **Sprite → Import Sprite Sheet** (or Canvas Size + slices) so each frame is its own 64 × 64 frame.
4. Check every frame: feet on the **same bottom line**, body **centred**, no blurry pixels, outline closed.
   Use onion skin (shows the previous frame faintly) to spot jumps in size or position.
5. Play the animation at the FPS in the table. Fix jitter by nudging frames 1 px.
6. **File → Export Sprite Sheet**: Horizontal strip, no padding, PNG, transparent.
   Name it as in the table (`knight_run.png`…) and save into `assets/sprites/knight/`.
7. Ask Claude to wire it in. (Credits: our own art — add a row "AI-assisted, cleaned by us" in `docs/ops/credits.md`.)

## Mobs (to do)
Same workflow: A design sheet → B reference frame → C per animation. Sizes from the art spec
(normal mob 64 × 64, large 96 × 96, boss 128–192). Next to write: Skeleton, Hell Hound, Fire Skull,
Hell Beast, Dark Ghost, Ghost, Hellcat (boss).
