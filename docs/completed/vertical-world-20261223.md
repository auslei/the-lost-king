# Vertical world — up the mountain, down into the dungeon

From: `docs/backlog/vertical-world-20261222.md` (the Human's request, 2026-12-22; file removed when this plan was written).
Builds on `docs/completed/highland-scenery-20261222.md` (ground and cave shaders).

Status: **done 2026-12-23.** All four steps built on `feature/vertical-world`. Full suite 592 passed, 0 failed. Two review rounds, all findings fixed except: no line-of-sight check for the Rock Hurler, no automated test for "a blocked hit gives no Focus", no caw sound (a pitched stand-in). Hand checks still open for the Human: play-test of fairness and monster warnings, and the web build.

## Why, goal, use

- **Motivation:** level one is a flat strip. Height and depth give exploring a point; chests give a reason to go.
- **Goal:** level one is one connected map with three layers (ground, mountain above, underground below),
  each with its own monsters, joined by slopes, ladders, shafts and caves, with chests as rewards.
- **Usability:** same controls. The player walks up hills instead of only jumping on platforms, drops or
  climbs into the underground, and opens chests with the interact button.

## Decisions (Human, 2026-12-22)

- One big connected map for level one.
- Today's seven monsters all live underground. The ground gets a new set, the mountain another.
- Start with the spear (Lance) only. Greatsword and daggers are found in chests.
- Chests can hold weapons, Ashes and gems (shards, rare shards, sapphires), in any mix.
- Delivery: **four merges**, each playable. 2 new monsters per set. The Hellcat becomes the dungeon boss; a new boss guards the ground.

## The four steps

| Step | Branch | What |
|---|---|---|
| 1. The world | `feature/vertical-world` | Slopes, mountain, underground, chests, look per layer. Current monsters move underground. Sword and daggers go into chests. |
| 2. Ground monsters | `feature/ground-monsters` | 2 new highland monsters replace the stop-gap skeletons. |
| 3. Mountain monsters | `feature/mountain-monsters` | 2 new mountain monsters. |
| 4. Bosses | `feature/dungeon-boss` | Hellcat moves to a dungeon arena with the best chest. New ground boss at the old gate. |

Monster and boss ideas, to confirm at each step (our own designs):

- Ground: **Deserter** (ragged soldier with spear and shield: blocks, then thrusts) and **Carrion Crow** (perches, then dives).
- Mountain: **Crag Ram** (charges along ledges, knocks you back) and **Rock Hurler** (throws stones in an arc from above).
- Ground boss: **the Bell Warden** (huge chapel guardian swinging a great bell on a chain).

## Step 1 — the world

### Assumptions

- The Hellcat and its fog gate stay where they are until step 4, so the story still works.
- A few skeletons stay on the ground until step 2, so it is not empty.
- The old pits become drops into the underground. Only falling out of the bottom of the map kills.
- Music is unchanged (ground and village tracks; underground uses the ground track for now).
- No minimap (not asked).
- The map is laid out by a builder script from a text blueprint; the Human can repaint it in the editor after.

### Map sketch (1 tile = 16 px; today's ground is y = 0, x = 0 to 5600)

```
 y -1300   .................................. PEAK (chest: rare gems) .....
           mountain: slopes + ledges + 2 caves (chest: Ashes; shrine)
 y  -200   <- foothill slope starts just west of the START
 y     0   foothill - START - graves - hill - boss gate - arena - village
           pit drop        hill crypt stairs          village well (ladder)
 y  +150   CATACOMBS: three joined halls under the graves and hill
           (chest: daggers; chest: greatsword; shrine; all current monsters)
 y  +700   DEEP DUNGEON: long hall, sealed arena door (opens in step 4)
 y +1000   bottom of the map
```

### Sections

1. **Slopes.** New ground tiles: 45° and gentle (1 up per 2 across) slopes, both directions, grass on top.
   Knight and walking monsters walk up and down them without sliding, snagging or floating.
2. **Tall map support (`Level`).** Solid rock fill without per-tile collision inside; cave back walls
   behind underground rooms; camera limits and fall death from the whole map; pits no longer kill.
3. **Look per layer.** A `LookZone` (like `MusicZone`): inside its box the colour filter fades to its own
   setting and the fog can be switched off. Underground = dark and cold (the "Ash" look), no sky.
4. **Chests.** New world piece `Chest`: closed until the knight interacts; then opens, pays out its list
   (Ashes, shards, rare shards, red and blue sapphires, a weapon) and stays open for good (`once_id`). Own art.
5. **The map.** Mountain west of the start; catacombs and deep dungeon below; three ways down (pit,
   hill crypt, village well). Shrines: one on the mountain, one underground.
6. **Placing things.** All seven monster kinds underground; stop-gap skeletons on the ground; five chests
   (daggers, greatsword, three with Ashes and gems); the two loose weapon treasures are removed.
7. **Docs.** Project `CLAUDE.md`, `docs/ops/sprites.md`, `docs/ops/credits.md`, `README.md` if it describes the level.

### Acceptance criteria

**Step 1 result (2026-12-22): built; full suite 494 passed, 0 failed; captures of mountain, caves and catacombs checked.**

Automated (`test/test_vertical_world.gd`):

1. Holding Right at the foot of a slope, the knight walks up it with no jump; standing still on a slope
   he does not slide; walking down he stays on the ground (no hopping). A skeleton walks a slope too.
2. The map spans all three layers: there is standable ground above y = -1000 and below y = +600, and
   the camera limits cover them.
3. Falling into an old pit lands the knight alive underground. Falling below the bottom of the map still kills.
4. A chest opens only on interact, pays exactly its listed contents once, shows open afterwards, and is
   still open and empty after a reload.
5. A new game carries only the Lance. The daggers and the greatsword each come from a chest; no loose
   weapon pickups remain.
6. Every monster kind that exists today has at least one placed underground (y > 0). On and above the
   ground there are only the stop-gap skeletons, the Hellcat and villagers.
7. There is a shrine on the mountain and one underground; resting at each makes it the respawn point.
8. Underground, the colour filter is darker and colder than on the ground and the sky is not drawn
   behind rooms; back on the ground the warm filter returns.
9. Each layer can be reached on foot: scripted walks (drop down the pit; climb the well ladder back up;
   walk and climb from the village to the first mountain cave) arrive without teleporting.

Hand-checked in captures:

- [ ] Slopes look like natural hillsides, grass follows them, no seams or stair-steps.
- [ ] Caves and catacombs read as underground: dark, enclosed, knight and monsters still clear.
- [ ] The mountain feels high: sky, keep and hills behave as the camera climbs.
- [ ] Chests look right closed and open, and match the art style.
- [ ] HUD, prompts and pickups stay readable in every layer.

### Contracts for step 1 (what the sections promise each other)

- **Tile sheet cells** (`assets/sprites/highland/tileset.png`, drawn by `tools/scenery.gd`, collision in
  `scenes/levels/cemetery_tileset.tres`). Existing cells unchanged. New:
  - `(14,4)` 45° slope rising to the right `/` (solid bottom-right half); `(15,4)` 45° falling to the right `\`.
  - Gentle slopes (8 px up over 16): `(16,4)` `/` lower half, `(17,4)` `/` upper half, `(18,4)` `\` upper half, `(19,4)` `\` lower half.
  - `(8,5)` inner rock: looks like `(4..7,5)` but has **no collision** (for the inside of thick ground).
  - `(9,5)` rock with collision and no grass, for ceilings and cave walls (same as body; kept separate so it can get its own look later).
  - Grass follows the slope surface. All tiles still go through `scenes/fx/ground_material.tres`.
- **`Chest`** (`scenes/world/chest.tscn`, `chest.gd`, `class_name Chest`, a `Node2D`; position = bottom-middle, on the floor):
  exports `once_id: String`, `ashes`, `shards`, `rare_shards`, `red_sapphires`, `blue_sapphires` (ints, default 0),
  `weapon: Weapon`; `var opened: bool`; `func open()`. Opens when the knight stands at it in the `Move` state and
  presses `interact` (prompt label like the Shrine's). Currency comes out as `Pickup`s; a weapon is handed over at once with `GameState.find_weapon` (changed from
  the first draft: a weapon pickup left on the floor would be lost on reload while the chest stays open). Remembered with the GameState flag `chest:<once_id>`; set when opened, saved at once.
  Picture: `texture` export, 2 frames side by side (closed, open); drawn in code if empty.
- **`LookZone`** (`scenes/world/look_zone.gd`, `class_name LookZone`, an `Area2D` box like `MusicZone`): exports
  `grade: ShaderMaterial`, `fog := false`, `size`. `Level.update_look()` is the one place that picks the look
  (zone the knight is in, else the level's own) and fades the `Atmosphere/Shade` settings and the `Fog` node's
  `modulate.a` over about a second. Right after loading it is set at once, with no fade.
- **`Level`**: the camera's top limit follows the ground tiles too (highest tile minus a screen of sky);
  `camera_limit_top` stays as the lowest allowed value for flat levels.
- **Markers**: the Cemetery has a `Markers` node (Node2D) with `Marker2D` children used by the tests:
  `SlopeFoot`, `SlopeTop`, `Peak`, `DeepHall`, `PitDrop`, `FoothillStart`, `MountainCave`, `WellBottom`, `WellTop`.

## Steps 2–4 — monsters and bosses (written 2026-12-22, when step 1 was done)

Art is drawn (AI sheets cut by `tools/creature_strips.gd`): strips in `assets/sprites/enemies/`, all facing right.

| Creature | Strips (frames) | Cell | Anchor (feet / middle) |
|---|---|---|---|
| Deserter | `deserter_walk` (6), `deserter_attack` (4: guard, wind-up, thrust, recover) | 81 × 55 | (34, 54) |
| Carrion Crow | `crow_fly` (4), `crow_dive` (4: perched, cawing, diving, hit) | 38 × 40 | (19, 20) middle |
| Crag Ram | `ram_run` (6), `ram_charge` (4: standing, pawing, charging, stunned) | 58 × 41 | (29, 40) |
| Rock Hurler | `hurler_idle` (4: breathe ×2, step ×2), `hurler_throw` (4: wind-up, throw, shove, hurt) | 63 × 77 | (30, 76) |
| Bell Warden | `warden_walk` (4: stand ×2, step ×2), `warden_swing` (4: wind-up, swing, follow-through, recover), `warden_slam` (4: lift, slam, toll, staggered) | 100 × 132 | (39, 131) |

### What each one does (contracts)

All are `Enemy` scenes built like the skeleton (Body/Sprite, Hitbox, Hurtbox, Health, StateMachine; one state file per mode; tunables as `@export`s; a `Stagger` and a `Dead` state). New state files go in `scenes/enemies/states/` (bosses: `scenes/bosses/states/`).

- **Deserter** — `scenes/enemies/deserter.tscn`, script with `@export var guard_break_damage`. Walks a patrol, chases, thrusts a long spear (wind-up shown, then open while he recovers). His shield stops hits that come from the side he faces: no damage, a clang. It does not stop hits from behind, hits while he is attacking, recovering or staggered, or a hit of `guard_break_damage` or more (set so the Lance's heavy attack breaks it and its light attack does not): that one staggers him.
- **Carrion Crow** — `scenes/enemies/crow.tscn`, flying. Sits still on its perch until the knight is near, caws (the warning), dives at where he stands, then climbs back up and circles for another go. Dies in one or two hits.
- **Crag Ram** — `scenes/enemies/ram.tscn`. Paws the ground (the warning), then charges in a straight line, up and down slopes too, faster than the knight walks. A charge that runs into a wall leaves it in `Stagger`; one that runs out of ground or distance just ends. Stops at ledges like other walkers.
- **Rock Hurler** — `scenes/enemies/hurler.tscn` + a rock projectile scene. Slow and tough. From a distance it lobs rocks in an arc that land where the knight stands (they can be blocked and dodged, and break on the ground); it does not walk up to him. Up close it shoves him away.
- **Bell Warden** — `scenes/bosses/bell_warden.tscn`, a `Boss`, `boss_id = "bell_warden"`, `display_name = "The Bell Warden"`, at least 500 ashes. Moves: a wide bell swing, an overhead slam, and from phase 2 a toll that sends a shock wave along the ground both ways (unblockable: jump or roll). Uses the stock `Asleep` / `Roar` flow of `Boss`.

### Placement (Orchestrator, by builder script)

- Ground (x ≥ 0, above ground): deserters and crows replace the stop-gap skeletons. No old monsters above ground.
- Mountain (x < 0): rams on the slopes and terraces, hurlers on terraces and in the caves.
- The Hellcat and a fog gate move to the west end of the deep hall; the deep chest sits behind it. The Bell Warden and the old fog gate take the arena before the village.

### Acceptance criteria (`test/test_vertical_monsters.gd`)

1. Above ground: at least 3 deserters and 3 crows, nothing else; all six old kinds still underground, nothing else there.
2. A deserter blocks a light hit from the front, is hurt from behind, and a guard-breaking hit opens him up.
3. A deserter's thrust and a crow's dive each hurt a knight who stands still; a far-off crow stays on its perch.
4. Mountain: at least 3 rams and 2 hurlers, nothing else; none of them elsewhere.
5. A ram's charge hits from 260 px away; a charge into a wall leaves it staggered.
6. A hurler hurts a standing knight from a distance without walking up; a raised shield stops the rock.
7. The Bell Warden (id, name, fog gate, asleep) stands in the old arena; it fights when woken, enters phase 2 below half health, pays out and stays beaten.
8. The Hellcat and its fog gate are deep underground, with the richest chest behind it.

Hand checks: each monster's warning is readable; sizes look right next to the knight; the Warden fight is fair on the first try; no monster walks off its terrace.

## Deviations

- The mountain is **west of the start**, not east of the village: the village ends in a cliff that holds the attic secret, with no room for a foothill. The slope and foothill acceptance tests were made direction-free to match.
- Slopes got extra cells above and below each slope tile (rows 3 and 5, columns 14–19) so the grass has no step.
- Chests hand a weapon over directly instead of dropping it as a pickup (see Contracts).
- Added `Torch` (`scenes/world/torch.gd`, code-drawn flame and light) and a cave-floor tile `(10,5)`: without them the halls were too dark to read.
- Stale tests from older features were updated to the new layout (weapons in chests, seven ladders, four loose treasures, monsters under the village, the old ground checked at known spots instead of a full fingerprint).
- Review fixes changed three things from the first design: fog gates can be entered from the right and have their own wall height; the Bell Warden's arena has a second gate on the village side; the villagers no longer say a boss is dead (the village can be reached through the catacombs and the well).
- The old full-map fingerprint test was re-pinned to the new map (30001 tiles) and kept, with spot checks of the old surface added.
- After the build the Human asked that bosses can't be skipped. A grate (`BossSeal`, `scenes/world/boss_seal.gd`) now bars the village well until the Bell Warden is beaten, so the village can only be reached through his arena. Criterion 9 changed with it: the well ladder climbs back up only once he is beaten; while he lives the climb stops at the grate. Both are tested in `test/test_vertical_world.gd`.
- The underground has its own dark filter (`scenes/fx/cave_grade.tres`) rather than plain "Ash", which is brighter than the Cemetery's.
