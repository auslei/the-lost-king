# Highland scenery — the first stage redrawn

Outcome (2026-12-22): shipped on `feature/highland-scenery`. 438 tests green, two review rounds, about US$0.81 of pictures (19, all first tries).

From: the Human's request on 2026-12-22, after the art direction feature
(`docs/completed/art-direction-20261222.md`): "review all other graphics including background and
tiles, buildings ... the first stage" should feel like an open highland at golden hour.

## Why, goal, use (UI preamble)

- **Motivation:** the knight, enemies and HUD are now in one style. Everything behind them is still
  two old 16-bit art packs (purple moon, skull walls, tidy town houses). It dates the game.
- **Goal:** on the first stage, the title screen and the Arena, every backdrop, tile, prop, building,
  the shrine and the three villagers is our own art in the knight's style, in a golden highland mood.
- **Usability:** nothing changes for the player's hands. Same layout, same collisions, same spots.

## Decisions (Human, 2026-12-22)

- Mood: **Golden highland** — late-afternoon gold and teal sky, green wind-blown grass, pale ruins,
  a ruined keep on the horizon.
- Scope: **Everything** — sky and far layers, ground tiles, trees and stones, buildings and props,
  shrine, three villagers. Estimate US$2–4.

## Assumptions

- Mood only, our own designs. Prompts never name another game. No copied landmarks.
- The level file stays `cemetery.tscn` and is still a graveyard; only its look changes.
- Music does not change.
- The Old Wanderer (ghostly skeleton NPC), death puff, fireball and orb stay as they are (not asked).
- The cold "Ash" filter stays the default for levels; this stage gets a warmer setting.

## Rejected

- Redrawing the 16 px tile sheet in place with AI: it cannot keep 16 px seams. Instead the ground
  body is one big rock picture laid by world position (no repeat every 16 px), under a grass strip.
- Changing the level layout to add hills and slopes: bigger job, changes gameplay.

## Sections

1. **Tools.** Generalise the enemy redraw tools so they also do scenery: a jobs file
   `tools/scenery_jobs.json`, output in `assets/sprites/highland/`, raw tries in `raw/`.
   Backdrop layers are generated fresh (no old sheet to follow) and made to repeat by mirroring.
2. **Backdrops.** Sky, far hills, a ruined keep (one landmark, does not repeat), near layer.
   Used by the Cemetery, the title screen and the Arena.
3. **Ground.** New tile sheet with the same cells. Grass on top; the body is filled by a shader
   from a big seamless rock picture, placed by world position. One-way platforms and breakable
   walls use the same look. Town floor pieces (attic platforms) redrawn as old timber.
4. **Props and buildings.** Trees, bushes, stones, shrine statue, houses, church, lamp, well, wagon,
   barrel, crates, sign: each redrawn at its old size so every spot in the level still fits.
5. **Villagers.** Three idle strips redrawn, same frames and sizes.
6. **Light.** A `Level` can carry its own colour filter and fog colour; the Cemetery gets a warm
   one. The fog gate becomes a soft golden veil instead of a pale bar.
7. **Docs.** `docs/ops/sprites.md`, `docs/ops/credits.md`, `docs/ops/art-spec.md` style line,
   project `CLAUDE.md`.

## Acceptance criteria

Automated (`test/test_highland_scenery.gd`):

1. In the Cemetery, title screen and Arena, no backdrop, Decor prop, ground tile set, platform,
   breakable wall, shrine or villager uses a picture from the old packs' `environment` or
   `villagers` folders; they use `res://assets/sprites/highland/`.
2. Every repeating backdrop layer repeats exactly at its picture's width (no gap, no overlap).
3. Every Decor prop still stands on its spot: the bottom of its picture is on its own position.
4. The Cemetery's ground collides exactly where it did (same used cells; the existing level tests
   stay green).
5. The three villagers keep their frame counts and frame sizes.
6. The Cemetery's colour filter is warmer and less washed-out than the default; a level with no
   setting of its own still gets the default "Ash" filter.

Hand-checked in captures:

- [x] Golden highland mood reads at a glance; one clear landmark on the horizon.
- [x] No visible seams in backdrops or ground; cliffs no longer look like wallpaper.
- [x] Knight, enemies, pickups and HUD stay easy to read against the brighter scene.
- [x] Buildings read as patched ruins and match the knight's style.
- [x] Boss fight and village still look right; fog sits behind characters.

## Deviations

- Added `scenes/fx/cave.gdshader` for secret-room back walls: the old near-black boxes stood out against a bright sky.
- Sky is fixed to the screen vertically (it used to scroll with the level) so it always fills the view.
- Title screen credit line changed: the old music credit named a track that is no longer in the game.
- Extra tests added after review: fog colour does not leak between levels, hit walls flash, title sky is not mirrored.

## Results

- Acceptance tests 1–6: pass (`test/test_highland_scenery.gd`, 10 tests). Full suite: 438 passed, 0 failed.
- Hand checks: done in captures of the grave field, platforms, hill, boss gate and fight, village, attic houses, title screen.
- Review round 1: 7 findings, all fixed. Round 2: 8 findings; fixed the speck threshold, sky height, wall tint and flash setting, comments, test wall id.

## Open follow-ups

- Not checked on a real upright phone: sky height (made 1670 rows) and the title screen sky (shown as a 480 x 270 piece, so it is blown up on tall screens).
- The wall-flash test sets the shake by hand; it does not send a real hit.
- `tools/enemy_sheets.gd`: animation jobs still measure size before removing specks (older issue, enemies only).
- Not played by a person yet; not opened in a browser.
- Old Wanderer, death puff, fireball and orb are still old art.
- Next feature: `docs/backlog/vertical-world-20261222.md`.
