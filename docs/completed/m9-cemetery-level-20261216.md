From: docs/completed/skeleton-mvp-20261215.md (M9 row)

# M9 — The Cemetery: first real level

## Preamble

**Motivation** — The game only has a test room (the Arena). M9 turns the skeleton into a real game you play from start to finish.

**Goal (success criteria)**
- Launching the game (F5 / Play) starts in the Cemetery, not the Arena.
- The Cemetery is one long, continuous level (about 9 screens), with no loading screens inside it.
- You can play from start to end: wake-up intro → NPC → shrine → fights and platforming → second shrine → fog gate → Hellcat → "to be continued" at the far end.
- Falling into a pit kills you (normal death: Ashes dropped, respawn at the shrine).
- The Human can repaint the tiles in the editor, and the camera and level edges follow the new tiles with no code change.

**Usability** — Single player, keyboard or gamepad. The Human play-tests the level, then reshapes it in the editor (TileMap painting, moving enemies) as the learning step.

## Decisions & assumptions

| Topic | Decision |
|---|---|
| Scope | 1 full area (Cemetery). New areas wait for new art (Human, 2026-12-15) |
| Structure | One long scene per area, no in-area transitions. Godot only draws on-screen tiles, so length is cheap. Between-area travel is decided when area 2 exists |
| Who builds it | Claude drafts it with a throwaway builder script; the Human repaints/tweaks in the editor |
| Arena | Stays as a debug room (open it from the editor). Keeps its own copies of everything, so existing tests keep working |
| Camera + edges | `Level` works out the camera limits and invisible end walls from the `Ground` tiles (`get_used_rect()`). Repaint → it just follows. Arena's numbers are the same as its tiles, so it doesn't change |
| Pits | `Level` kills the player when they fall below the bottom of the tiles. No extra "kill zone" node needed |
| Boss | The same Hellcat, at the far end. Beating it in one level counts for both (it's saved by boss id), which is fine for a debug room |
| End of level | A trigger zone at the far right plays a short "the road continues…" line. Stands in for area 2 |
| Saving | No change. With one real level there's no need to remember *which* level you were in |

**Skipped (YAGNI):** pausing off-screen enemies (`VisibleOnScreenEnabler2D`); add it only if the game slows down. Spike hazards (the tileset has spikes; easy to add later). Autotile terrain set (the pack's tiles aren't laid out for it).

## Level layout (draft, left → right)

| x (px) | Section | Contents |
|---|---|---|
| 0–500 | Gate | Wake-up intro, Old Wanderer NPC, Shrine "cemetery_gate" |
| 500–1300 | Grave field | 2 skeletons, 1 buried skeleton, gravestones and trees |
| 1300–2100 | Ruins | Stepped platforms, a ghost above, one pit to jump |
| 2100–2900 | The hill | Higher ground, skeletons, elite skeleton, ghost, second pit |
| 2900–3150 | Chapel | Shrine "chapel", fog-warning trigger |
| 3150–3700 | Boss yard | Fog gate, flat arena, Hellcat |
| 3700–3900 | Road | "To be continued" trigger |

## Sections

1. **Level base upgrades** (`scripts/level.gd`, arena) — camera limits + end walls from `Ground`, pit death. Remove the camera code from `arena.gd`. Tests: limits match the tiles, walls block both ends, falling below the floor kills, Arena still works.
2. **Cemetery scene** — throwaway builder script → `scenes/levels/cemetery.tscn` + `cemetery.gd` (extends Level). Tiles, parallax background (repeats across the whole width), decorations, enemies, shrines, NPC, intro, fog gate, Hellcat, end trigger. End text in `story_text.gd`.
3. **Wire up** — `run/main_scene` → cemetery. Tests: level loads, player at the start, shrines have different ids, fog gate is wired to the Hellcat, every enemy stands on ground after a few frames (none spawned inside walls or in the air), the end trigger plays its line.
4. **Look + feel** — `--write-movie` run through the level → contact sheet. Human play-tests and tweaks.

## Status

- [x] 1 — Level base upgrades. Arena's old right camera limit was 1 tile short (1088); tiles end at 1104
- [x] 2 — Cemetery scene (`scenes/levels/cemetery.tscn`, uses `scripts/level.gd` directly — no extra script needed)
- [x] 3 — Wire up + tests (`test/test_level.gd`, `test/test_cemetery.gd`). 183 green after review fixes
- [ ] 4 — Contact sheet done (scripted walk start → chapel clears both pits); Human play-test pending

**Changes found while building**
- Enemies walked off ledges into pits → `Enemy.keep_off_ledges()` (Patrol turns, Chase waits at the edge, the attack lunge stops). Export `ledge_look_ahead`.
- `TriggerZone.after_boss` (boss id): the end-of-level line can't fire mid-fight.
- `Player.die()`: one way in to death (fatal hit or pit).
- Ruins platforms raised to 48 px headroom (32 px trapped a skeleton — same as the Arena in M4).
- Pits narrowed 4 → 3 tiles: a full-speed jump covers ~88 px, so 64 px pits left only ~20 px of take-off room.

**Code review (medium) — fixed:** enemies step down drops up to `max_step_down` (72 px) but still stop at pits; enemies below the level die (`Enemy.die()`, pays out — a boss can't fall forever); dying in mid-air leaves Ashes at your last standing spot; patrol re-centres at a ledge instead of freezing; CLAUDE.md Level contract names `Ground`.
**Accepted:** Arena is 16 px wider (now matches its tiles). **Known issue:** an old save with Ashes dropped in the Arena can only get them back from the Arena (open it from the editor).
