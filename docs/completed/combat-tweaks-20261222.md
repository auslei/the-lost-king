From: Human request 2026-12-18 (platforms, dodge, light→heavy combo, knife throw)

# Combat tweaks: pass-through ledges, combo heavy, dagger knife throw

## Motivation
Play feel. Bumping your head on thin floating ledges feels wrong; a light→heavy
combo rewards timing; daggers get a ranged special.

## Findings (before any change)
- One-way platforms already work: tested on every Cemetery `OneWayPlatform`
  (all within jump reach pass; 96–144 px ones need ladders/steps, by design).
- Dodge already has i-frames (0.03–0.3 s of a 0.4 s roll, knight see-through).
- The head-bump came from three thin floating grass ledges in the Cemetery that are
  painted as solid **Ground tiles** (cells x 86–91 y −4, x 93–97 y −7, x 108–112 y −4).

## Decisions (Human, 2026-12-18)
- Knife throw: **daggers only** — replaces the Flurry. Lance charge / greatsword slam stay.
- Platforms: turn the solid floating ledges into one-way platforms.
- Dodge: **no change**.
- Combo: heavy pressed **during the light swing or within ~0.4 s after it** deals double.

## Assumptions
- Only the three one-row floating ledges change. The secret attic room (x 78–83),
  the cave ceiling (x 131–136) and the right-end roof (x 342–346) stay solid:
  making them pass-through would let you skip the hidden door.
- Ledges become `OneWayPlatform` nodes (existing, tested, Down+Jump drop-through)
  instead of Ground tiles. Look is near-identical (no end-cap tiles).
- Flurry code and its tunables are deleted (no weapon uses it after this).
  `test_flurry_hits_several_times` is replaced by a knife test.
- Knife: flies straight (no gravity), skill damage per hit, vanishes on the first
  enemy or wall. Daggers `skill_damage` 9 → 30 (one hit instead of four). Focus cost unchanged (40).
- Combo multiplier and window are Inspector tunables (`combo_multiplier` 2.0,
  `combo_window` 0.4 s). A gold slash arc shows the combo landed.
- Lands-on-hit Focus gain does not apply to the knife (skills never refilled Focus).

## Sections
1. ✅ **Ledges** — re-pack `cemetery.tscn` (GEN_EDIT_STATE_MAIN): erase the 16 tiles,
   add `PlatformLedge1..3` (`OneWayPlatform`) at the same top-left spots and widths.
2. ✅ **Combo** — `Player.combo_window`, `combo_multiplier`, a countdown set when a light
   swing ends; `Attack` reads it on a heavy and doubles the damage.
3. ✅ **Knife** — `scenes/player/knife.tscn` + `knife.gd` (extends `Orb`: moves, hits
   enemy hurtboxes, dies on wall/enemy; drawn in code). `Weapon.skill` gains `"throw"`,
   `skill.gd` spawns it; daggers.tres → `throw`. Flurry removed.

## Acceptance criteria
1. In the Cemetery, the three floating ledges: jump up through from below and land on
   top; Down+Jump drops through. No one-row floating slab is left in `Ground`.
2. Light then heavy (heavy pressed during the light, or ≤ 0.4 s after it ends): the heavy
   deals 2× its damage. Heavy alone, or after the window: normal damage.
3. Daggers' skill throws a knife: hits an enemy 150 px away for skill damage, once;
   the knife is gone afterwards. Lance and greatsword skills unchanged.
4. Dodge behaviour unchanged (existing roll tests stay green).

Hand-checked: knife and gold combo arc are visible in a play capture.

## Deviations
- The knife is not a class (`knife.gd` extends `Orb`, no `class_name`); `skill.gd` preloads the scene.
- Added after code review (2026-12-22): the knife has a range (`Player.knife_range`, 240 px) instead of
  Orb's 5 s life, flies at y −16 with a 12 px tall hit zone (so it hits hounds), and vanishes when a
  cutscene starts. A roll, block, skill, hit or weapon switch ends the combo window. A sleeping boss
  can't be hurt (stops knife chip damage from outside the fog gate). `TEST_ONLY` that matches no file fails.
- The commit before this work holds level edits found uncommitted in the working copy (Ground tiles
  removed at the attic, cave and right-end roof; a fire skull moved). They look like editor edits by the
  Human and were kept as they were; they are outside this plan's "stay solid" assumption.

- Known and left as is (review round 2): like every other `OneWayPlatform`, the three ledges no longer
  stop projectiles (fireballs, orbs, the knife). A knife stops at a `BreakableWall` without damaging it.

## Outcome (2026-12-22)
Shipped on `feature/combat-tweaks`. 390 tests green. Knife and gold combo arc checked in a play capture.
