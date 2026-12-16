From: docs/backlog/weapon-layer-20261216.md (lance part), docs/ops/sprite-prompts.md (PixelLab section)

# Knight sprites: wire every PixelLab animation into the player

Branch `feature/pixellab-knight`. Raw frames: `assets/sprites/knight/pixellab_test/raw/Idle/animations/`.
Strips are built by `tools/knight_strips.gd` (cell 100 × 80, feet row 58, legs centred on x 52).

## Decisions
- Human chose PixelLab for the full set (2026-12-16); 34 of 40 trial generations spent.
- Roll: no usable AI roll → a tucked jump frame spun in code (roll.gd already spins the sprite).
- Skill charge: no new art → reuses attack/run poses.
- Attacks are empty-handed (PixelLab equipment needs a paid plan) → the lance is a separate sprite
  placed on the hand per frame (section 3). Outside attacks/guard the lance is hidden for now;
  "lance on the back" is a follow-up.
- No "land" animation: the game has no land state (YAGNI).

## Sections
1. **Plain swaps** (art + tiny state edits): jump, fall, hurt, death (new `death` anim, dead.gd),
   drink (new `drink` anim, drink.gd), block, parry, roll (tucked frame), climb (new `climb` anim,
   back view, frame advances per rung instead of mirroring). — **DONE** (air frames lined up one by one).
2. **Attacks**: `attack_light` (jab, 3 frames, hit on frame 1) and `attack_heavy` (chop, 8 frames,
   hit on frames 4–5) replace the shared `attack`; attack.gd reads the strike window per animation;
   skill.gd poses use the new frames. Tests: strike timing for both, skills still hit. — **DONE**
3. **Lance layer**: `Body/Weapon` Sprite2D, a lance image drawn by a tool script; a per-animation,
   per-frame hand table (position + angle) places it; shown only in attacks, block, parry, skill.
   Tests: visible/hidden per state, follows the frame. — **DONE** (other weapons: the lance stretched to
   their reach and tinted; the whole-body tint on attacks is gone).
   Play-test follow-up: every weapon now has its own picture (`tools/make_weapons.gd`, `Weapon.sprite` +
   `grip`); the thrust angles 25° down so it stabs at waist height, not the neck.
