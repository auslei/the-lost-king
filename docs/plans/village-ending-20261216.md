From: Human request, 2026-12-16. Builds on docs/plans/m9-cemetery-level-20261215.md (one long map per area).

# Bigger map: more mobs, a village after the Hellcat, a hidden door, "To be continued"

## Motivation / goal / usability
- **Motivation:** the game is short and ends right after the boss. The Human wants a fuller first chapter to share with friends.
- **Goal (done when):**
  - Between the start and the Hellcat there are **2–3 new kinds of mob**, not just skeletons and ghosts.
  - After the Hellcat, the road leads into a **small village** (houses, props) with **2–3 NPCs** to talk to.
  - One NPC hints at a way in "from above". A **ladder** (climb up and down) leads to an upper-floor **hidden door**.
  - Entering the door shows a **"To be continued" screen**. That is the end of the game; from there you go back to the title.
- **Usability:** same controls as now (keyboard, pad, touch). Climbing: Up / Down (stick up/down) on a ladder. Entering the door: interact.

## Decisions (Human, 2026-12-16)
| Topic | Decision |
|---|---|
| Village map | Same long Cemetery map, extended right past the boss yard. No map travel / loading |
| Hidden door | Ladder up to an upper floor/roof + NPC hint. Enter with interact |
| Art | CC0 packs by ansimuz, downloaded to `~/Downloads/` (checked): **Gothicvania Town** (tiles, houses, props, 4 villagers) and **Gothicvania Patreon's Collection**. Details: `docs/ops/sprites.md` |
| New mobs | All four: Hell Hound, Fire Skull, Hell Beast, Dark Ghost |
| Ladder art | Town pack has none: draw a simple 16 px ladder tile to match |
| Height (Human, later the same day) | Levels get upper routes: ladders where there's a ladder, jump-through platforms where there isn't |
| Secrets | Breakable walls hide rooms with shards, rare shards and sapphires |

## Assumptions (defaults; say if wrong)
- The village has a shrine at its entrance (so dying there doesn't send you back before the boss).
- The ending screen: "To be continued…" fades in, then any button returns to the title. The save stays (Continue puts you at the village shrine).
- The old "the road continues…" end trigger after the boss goes away (the village replaces it).
- Ladders are a new reusable `Ladder` node (an Area2D you place and size); climbing is a new player state `Climb`. Jump lets go of the ladder. No attacking while climbing.
- If the Town pack has no ladder art, a simple 16 px ladder tile is drawn to match.
- New mobs reuse the existing `Enemy` base and states where possible; each new kind gets its own scene in `scenes/enemies/`.

## Height, platforms, secrets
- **Jump-through platforms**: tiles on their own physics layer (6, `platforms`) with one-way collision. Jump up through them; **Down + Jump** drops through (touch: stick down + JMP). Enemies stand on them too.
- **Ladders**: `Ladder` node (Area2D, sized in the editor, drawn with a 16 px ladder tile). Up/Down grabs it, climb both ways, step off at the top onto the floor above, Jump lets go. Works on touch (stick up/down).
- **Breakable walls**: `BreakableWall` node (solid body + Hurtbox), drawn with the level's wall tiles plus a faint code-drawn crack. Takes `hits_to_break` hits (default 3), crumbles with a dust puff, and stays broken (`GameState` flag by `wall_id`).
- **Hidden rooms**: 3–4, behind breakable walls, some only reachable by ladder/platforms. Rewards are placed pickups with a `once_id`: collected once, never respawn (`GameState` flag). Spread: shards ×2 rooms, rare shard ×1, sapphires (red + blue) ×1.

## New mobs
| Mob | Behaviour | Built from | Placed in |
|---|---|---|---|
| Hell Hound | Paces; on sight dashes, then lunge-jumps; short recovery after (punish window). Low HP, fast | Patrol / Chase + new `Lunge` state | Grave field, hill (pairs) |
| Fire Skull | Floats; telegraph (flare), then swoops in a straight line at where you were, drifts back up. Unblockable? No — blockable, parry knocks it down | Hover + new `Swoop` state | Ruins, hill (in the air) |
| Hell Beast | Stands on a ledge, breath telegraph, spits 1–3 fireballs (blockable, can be dodged or jumped). Doesn't move; tanky | New `Spit` state + fireball projectile (like the ghost's orb) | Ruins and hill ledges |
| Dark Ghost | Idle, vanishes (invulnerable), reappears near you, shriek = short-range blast after a telegraph; hittable only while visible | New `Blink` / `Shriek` states, ghost base (passes through walls/player) | Hill, before the chapel |

Each: HP / damage / Ashes are `@export`s; drops like other mobs; tests for its attack hurting, its telegraph, being killable, and its own trick (lunge recovery, swoop return, fireball blocked, can't be hit while vanished).

## Sections
1. **Import art** — unzip into `assets/sprites/<pack>/`, rows in `docs/ops/credits.md`, update `docs/ops/art-spec.md` "Have" table.
2. **New mobs** (4, see table) — scenes + new states; tests per mob. Can run in parallel with 3.
3. **Traversal + secrets** — `Ladder` + `Climb` state; one-way platforms + drop-through; `BreakableWall`; once-only pickups (`once_id`). Tests: grab with Up/Down, climb both ways, jump off, top exit, can't grab mid-roll; jump up through a platform and land, Down+Jump drops, plain Down doesn't; wall needs N hits, blocks until broken, stays broken after reload; once-only pickup doesn't come back after collecting + reload.
4. **Level build** — Cemetery gets upper routes (ladders, platforms) and 2 hidden rooms; then the village: extend `cemetery.tscn` (load/edit/re-pack, never rebuild): road, houses, NPCs + dialogue in `story_text.gd`, shrine, ladder, hidden door → `EndScreen` (to be continued → title). Tests: NPC lines, door only reachable via ladder, end screen shows and returns to title.
5. **Place mobs** in the Cemetery sections between start and boss; check every enemy stands on ground (existing test pattern).
6. Full suite, `/code-review`, `--write-movie` run-through, Human play-test.

## Status
- [x] 0 — Packs downloaded and checked (public domain).
- [x] 1 — Import art (town tiles/props/villagers, 4 mobs; credits)
- [x] 2 — New mobs: Hell Hound + Hell Beast (fireball extends Orb), Fire Skull (0.6 scale) + Dark Ghost. Tests in `test/test_{hell_hound,hell_beast,fire_skull,dark_ghost}.gd`
- [x] 3 — Traversal + secrets: `OneWayPlatform`, `Ladder` + `Climb`, `BreakableWall`, `Treasure`. Tests in `test/test_{platforms,ladder,secrets}.gd`. 339 green after merging all three
- [ ] 4 — Level build. Done ahead of it: villagers Elder Tobin / Mara / Bram (`scenes/npcs/villager_*.tscn`, talks in `story_text.gd`), `HiddenDoor` (`scenes/world/hidden_door.tscn`, goes over a House C roof window), `EndScreen`. Tests: `test/test_village.gd`
- [ ] 5 — Place mobs
- [ ] 6 — Integrate, review, run-through
