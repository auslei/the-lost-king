# Building levels in the Godot editor (and publishing them)

A beginner's guide. Keep it open while you build. Everything here is drag and drop
plus the Inspector; no code needed.

## 0. Before you start
- Open the project in Godot (`project.godot`).
- If Claude is working on a level, don't edit that same level at the same time: two edits clash.
- Practise in the Arena (`scenes/levels/arena.tscn`): it's a debug room, nothing breaks.
- Save often (**Cmd+S**). Git keeps every committed version, so you can always go back.

## 1. Open a level
1. **FileSystem** panel (bottom-left) → `scenes/levels/`.
2. Double-click `cemetery.tscn` (the real game, Cemetery + Hollowmere) or `arena.tscn`.
3. Move around the view: **middle mouse drag** (or space + drag) to pan, **mouse wheel** to zoom.

## 2. Turn on grid snapping (do this once)
- In the toolbar above the view, click the **magnet** icon ("Use Grid Snap").
- Click the **⋮** next to it → **Configure Snap** → Grid Step **16 × 16**.
- Now pieces line up with the 16 px tiles.

## 3. Paint the ground
1. In the **Scene** panel (top-left), click **Ground**.
2. The **TileMap** panel opens at the bottom. Click a tile in it.
3. Paint in the view with the **left mouse**; **right mouse** erases.
- The level sizes itself from these tiles: camera edges, invisible end walls, and the
  pit death line (falling below the lowest tiles) all follow automatically.
- A gap down to nothing = a pit. A tall block = a wall. Erase tiles inside a hill to make a room.

## 4. Drag pieces in
Drag a `.tscn` from FileSystem onto the view. It lands where you drop it.

### Piece catalogue

**World** (`scenes/world/`)
| Piece | What it is | Main settings (Inspector) | Rules |
|---|---|---|---|
| `platform.tscn` | Jump-through ledge (jump up through it; Down + Jump drops; pad: use the stick for Down) | `width_tiles`, `texture` + `region` (which 16 px strip to repeat) | Position = its **top-left** |
| `ladder.tscn` | Climbable ladder (pad: use the stick to climb down) | `height_tiles` | Position = its **top**. The top must be a one-way platform (a gap in solid floor does not work). Not over a shrine/NPC/door (Up also interacts) |
| `breakable_wall.tscn` | Looks like wall, crumbles after a few hits, stays broken | `size_tiles`, `hits_to_break`, **`wall_id`** | Position = top-left. `wall_id` must be unique |
| `treasure.tscn` | A reward you can take only once | **`once_id`**, `kind` (Ashes, shard, rare shard, red/blue sapphire), `amount` | `once_id` required and unique. Needs a floor below (the pickup falls) |
| `chest.tscn` | A chest you open with interact; pays once | **`once_id`**, `ashes`, `shards`, `rare_shards`, `red_sapphires`, `blue_sapphires`, `weapon` | Position = bottom-middle, on a floor. `once_id` required and unique. A weapon is handed over at once |
| `torch.gd` (add a Node2D, attach the script) | A wall torch: flame and a pool of light. Picture only | `light_radius`, `light_color`, `flicker` | Put it under **Decor** so it sits behind characters |
| `look_zone.gd` (Node2D + script) | Inside its box the screen gets its own colour filter and fog | `size`, `grade`, `fog` | Position = top-left. Caves use `scenes/fx/cave_grade.tres`, fog off |
| `shrine.tscn` | Checkpoint: rest, save, level up | **`shrine_id`** | `shrine_id` unique |
| `hidden_door.tscn` | Secret way in; ends the game ("To be continued") | — | Place it over a window/door in the background |
| `fog_gate.tscn` | Boss fog wall | `boss` (pick the boss node), `from_right` (you arrive from its right side), `wall_height`, `veil_height` | Keep `wall_height` inside the room, or the wall pokes into the floor above. One boss can have a gate on each side |
| `trigger_zone.tscn` | Plays a cutscene when you walk in | `cutscene` | — |

**Enemies** (`scenes/enemies/`, bosses in `scenes/bosses/`)
| Piece | Behaviour | Where to put it |
|---|---|---|
| `skeleton.tscn` | Walks, chases, swings. Tick `starts_dormant` = buried, rises when you come close; `elite` = tougher | On the ground |
| `ghost.tscn` | Floats, shoots orbs | In the air |
| `hell_hound.tscn` | Runs at you, lunge-jumps, pauses after (hit it then) | On the ground |
| `hell_beast.tscn` | Rooted, spits 3 fireballs | On a ledge it guards |
| `fire_skull.tscn` | Floats, flares, swoops | In the air |
| `dark_ghost.tscn` | Vanishes, reappears beside you, shrieks | Anywhere (passes walls) |
| `deserter.tscn` | Shield stops hits from the front (a heavy blow breaks the guard); long spear thrust | On the ground, above ground |
| `crow.tscn` | Sits still, caws, dives, climbs back up | Perched: on the ground or a ledge (y about 10 above it), above ground |
| `ram.tscn` | Paws the ground, then charges; a wall stuns it | Mountain slopes and terraces, with room to run |
| `hurler.tscn` | Never walks: lobs rocks from far, shoves up close | Mountain terraces and caves (low roof: lower `flight_time` on its `Throw` node) |
| `bosses/hellcat.tscn` | Ashmaw, the boss of the deep hall | Behind a fog gate |
| `bosses/bell_warden.tscn` | The Bell Warden: swing, slam, and a ground shock wave in phase 2 | Behind a fog gate, on a flat floor (the wave stops at slopes) |

Every enemy has its numbers in the Inspector (health, damage, speeds, Ashes reward…). Hover a setting to read what it does.

**NPCs** (`scenes/npcs/`): `villager_elder.tscn`, `villager_mara.tscn`, `villager_bram.tscn`, `npc.tscn` (the Old Wanderer). Their words live in `scenes/cutscenes/story_text.gd`.

**Decoration**: drag any picture (`.png`) from `assets/sprites/…/props/` or `sliced-objects/` onto the level's **Decor** node. It's just a picture: no collision.

### Rules that matter
- **Who lives where:** deserters and crows above ground, rams and hurlers on the mountain (x < 0), the older six underground. `test/test_vertical_monsters.gd` checks it.
- **Slopes** are tiles in row 4 of the sheet (45°: columns 14–15; gentle: 16–19; low: 24–27, going down to the right only). **On the hill use only the low ones** (`test/test_hill.gd` checks), with a ladder on every cliff. Put the matching row-3 cell above and row-5 cell below each one, or the grass shows a step. Changing the ground means new numbers in `test_highland_scenery.gd` (`GROUND_CELLS`, `GROUND_HASH`).
- **Keep monsters about 160 px away from shrines**, so nobody is attacked the moment they wake there.
- **Enemies go directly under the level** (in the Scene panel they sit under the level's root, not inside another node). Otherwise falling into a pit won't kill them.
- **Ids must be unique**: every `wall_id`, `once_id` and `shrine_id`. Two the same and the game mixes them up.
- **Guard gates** (`guard_gate.gd`): give each its own `gate_id`, pick its `guards`, and keep it taller than a jump (72 px) from any ledge nearby. A **barricade** (`barricade.gd`) only slows the knight down.
- **A ladder's top must be a one-way platform.** Climbing passes through platforms, not solid tiles: over a gap in a solid floor you fall back down.
- **Rename** pieces in the Scene panel (double-click the name), e.g. `HoundGraveField2`. It helps later.

## 5. Tweak in the Inspector
- Click a piece → the **Inspector** (right) shows its settings. Platforms, ladders and walls redraw as you type.
- Change an enemy's numbers only for that one enemy here. To change **every** hound, open `hell_hound.tscn` itself and change it there.

## 6. Play-test
- **F6** = play the scene that's open (start right there).
- **F5** = play the whole game from the title.
- Tip: to start somewhere far into the level, temporarily drag the **Player** node there, play with F6, then press **Cmd+Z** to move it back before saving.
- Your save file affects where you start (last shrine). Starting a **New Game** from the title clears it.

## 7. Check nothing broke (the tests)
Run in the Terminal, in the project folder:
```
timeout 300 /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --fixed-fps 60 -s res://test/run_tests.gd
```
The last line says e.g. `340 passed, 0 failed`. A `FAIL` line names what broke (e.g. an enemy inside a wall, two walls with the same id). Or just ask Claude to run them.

## 8. Save your work (git)
```
git add -A
git commit -m "Level: more hounds in the grave field"
```
Or ask Claude to commit.

## 9. Publish to the web (github.io)
The game is live at **https://auslei.github.io/the-lost-king/**. To put your latest version there:

```
tools/publish_web.sh
```

It:
1. stops if you have uncommitted changes (commit first, step 8),
2. runs the tests and stops if anything fails,
3. makes the web version in `builds/web/` (`tools/build_web.sh`; run that alone to try it without publishing),
4. pushes it to the `gh-pages` branch, which GitHub serves as the site.

The site updates about a minute later. Open it and hard-refresh (**Cmd+Shift+R**). On a phone, close and reopen the tab.

- `tools/publish_web.sh --no-tests` skips the tests (quicker, riskier).
- Normally publish from `main` (merged, finished work). It works from any branch, and says so.
- What players get: the Web export preset (Godot: **Project → Export → Web**). Saves are stored in each player's browser.

### Doing it by hand (what the script does)
1. In the Terminal: `tools/build_web.sh`. (Not Export in the Godot editor: that adds a "service worker", which can leave players stuck on an old version.)
2. In the Terminal:
   ```
   cd builds/web
   touch .nojekyll
   git init -b gh-pages
   git add -A
   git commit -m "web build"
   git push -f git@github.com:auslei/the-lost-king.git gh-pages
   ```
3. GitHub → the repo → **Settings → Pages**: Source = *Deploy from a branch*, branch `gh-pages`, folder `/ (root)` (already set up).
