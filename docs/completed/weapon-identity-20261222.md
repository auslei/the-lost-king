From: docs/backlog/weapon-layer-20261216.md, docs/research/weapon-sprites-20261216.md, game review 2026-12-22

# Weapon identity: weapons that look, feel and are found differently

Status: done 2026-12-22 (approved the same day: Lance-only start; art budget up to US$3, about US$0.17 spent).

## Motivation
Switching weapons only changes numbers. Every weapon uses the same thrust and chop.
You start with three of four weapons, so finding one is never a moment. Walking with
the shield up slides without animation. Hits have no weight.

## Goal
Each weapon type plays its own attacks, weapons are found in the world, guarding has a
walk, and hits feel heavy.

## Usability
Same buttons as today. Nothing new to learn: Q still switches, pickups are walked over.

## Decisions and assumptions
- Three weapon types (decided 2026-12-16): **thrust** (lance), **swing** (greatsword, scythe),
  **quick** (daggers). `Weapon.type` picks the attack animations.
- Today's light (thrust) and heavy (overhead chop) stay as the thrust set. The swing set reuses
  the overhead chop as its heavy. New art: swing light (wide slash), quick light (fast cut),
  quick heavy (double cut), block walk. Four Nano Banana sheets, about US$0.04 a try.
- The weapon stays a separate sprite placed on the fist (`Player.HAND`), as now.
- New game starts with the **Lance only**. Greatsword and Twin Daggers are placed in the
  Cemetery as pickups; the scythe stays the Hellcat drop. Old saves keep all three.
- Finding a weapon shows a banner ("Greatsword found") and plays a sound.
- Hit-stop: the game freezes a few frames when a hit lands (longer for heavy); heavy and
  skill hits also shake the camera a little. Both are Inspector values; 0 turns them off.
- Not in this plan (goes to the art feature): the spear drawn on the knight's back, real
  skill animations, better weapon pictures.

## Sections
1. **Hit feel** — `HitStop` helper (`scripts/fx/`), camera shake on the player's Camera;
   called from `Player._on_hit_landed`.
2. **Weapon types** — `Weapon.type`; `Attack` picks `attack_<light|heavy>_<type>` when the
   knight has it, else the thrust set; `STRIKE` and `HAND` rows per animation; hit zone per type
   (swing light is tall and wide, quick is short).
3. **Art** — four sheets through `tools/nb_gen.py` → `tools/nb_strips.gd`; measure `HAND`.
4. **Block walk** — `block_walk` animation while moving in Block.
5. **Weapon pickups** — `Treasure` can hold a `Weapon`; ground pickup shows the weapon picture;
   banner on the HUD; starting list = Lance; two pickups placed in the Cemetery; old-save rule.

## Acceptance criteria
1. A landed light, heavy or skill hit freezes the game briefly; heavy longer than light.
   With the values at 0 nothing freezes.
2. Lance, greatsword and daggers each play a different light-attack animation; daggers and
   lance play different heavies. The scythe uses the greatsword's set.
3. Holding block and walking plays `block_walk`; standing still shows the guard pose.
4. A new game has only the Lance. Walking over the greatsword pickup adds it, shows the
   banner, and it is still owned (and the pickup gone) after a reload.
5. A save made before this change still has lance, greatsword and daggers.
6. Q with one weapon does nothing and does not break.

Hand-checked: the new animations and the banner look right in a play capture.

## Deviations
- Hit zone per type is one number on the weapon (`Weapon.light_zone_height`: 48 for greatsword and
  scythe, 32 for the others) instead of a full rectangle per type. Reach already differs per weapon.
- Swing timing changed on purpose: the greatsword and scythe light is a 4-frame slash at 12 fps
  (hit a little later than the old thrust, about 0.26 s in for the greatsword). Daggers keep their
  old timing (light 10 fps, heavy 8 fps: hit at 0.25 s, as before).
- The Arena test room hands you the greatsword and daggers (not saved), so everything can be tried.
- Tests that switch weapons call `carry_all_weapons()`; three old expectations were updated
  (weapon count after a bad save path, treasure count in the Cemetery, 5 more steps for the slam).
- The knife throw also gives hit-stop. A weapon treasure over a pit pays no shards.

## Outcome (2026-12-22)
Shipped on `feature/weapon-identity`. 411 tests green. Two review rounds, findings fixed.
New animations, pickup and banner checked in play captures. Left for the art feature: the spear
drawn on the knight's back, real skill animations, better weapon pictures.
