# Vertical world — up the mountain, down into the dungeon

From: `docs/backlog/vertical-world-20261222.md` (the Human's request, 2026-12-22; file removed when this plan was written).
Builds on `docs/completed/highland-scenery-20261222.md` (ground and cave shaders).

Status: **step 1 awaiting the Human's go-ahead.** Steps 2–4 get their own acceptance criteria when they start.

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
 y  -200   ...................... foothill slope starts east of the village
 y     0   START - graves - hill - boss gate - arena - village - foothill ->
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
5. **The map.** Mountain east of the village; catacombs and deep dungeon below; three ways down (pit,
   hill crypt, village well). Shrines: one on the mountain, one underground.
6. **Placing things.** All seven monster kinds underground; stop-gap skeletons on the ground; five chests
   (daggers, greatsword, three with Ashes and gems); the two loose weapon treasures are removed.
7. **Docs.** Project `CLAUDE.md`, `docs/ops/sprites.md`, `docs/ops/credits.md`, `README.md` if it describes the level.

### Acceptance criteria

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

## Deviations

(none yet)
