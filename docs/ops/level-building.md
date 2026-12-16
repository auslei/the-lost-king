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
| `shrine.tscn` | Checkpoint: rest, save, level up | **`shrine_id`** | `shrine_id` unique |
| `hidden_door.tscn` | Secret way in; ends the game ("To be continued") | — | Place it over a window/door in the background |
| `fog_gate.tscn` | Boss fog wall | `boss` (pick the boss node) | — |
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
| `bosses/hellcat.tscn` | Ashmaw, the boss | Behind a fog gate |

Every enemy has its numbers in the Inspector (health, damage, speeds, Ashes reward…). Hover a setting to read what it does.

**NPCs** (`scenes/npcs/`): `villager_elder.tscn`, `villager_mara.tscn`, `villager_bram.tscn`, `npc.tscn` (the Old Wanderer). Their words live in `scenes/cutscenes/story_text.gd`.

**Decoration**: drag any picture (`.png`) from `assets/sprites/…/props/` or `sliced-objects/` onto the level's **Decor** node. It's just a picture: no collision.

### Rules that matter
- **Enemies go directly under the level** (in the Scene panel they sit under the level's root, not inside another node). Otherwise falling into a pit won't kill them.
- **Ids must be unique**: every `wall_id`, `once_id` and `shrine_id`. Two the same and the game mixes them up.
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
3. exports the Web build into `builds/web/`,
4. pushes it to the `gh-pages` branch, which GitHub serves as the site.

The site updates about a minute later. Open it and hard-refresh (**Cmd+Shift+R**). On a phone, close and reopen the tab.

- `tools/publish_web.sh --no-tests` skips the tests (quicker, riskier).
- Normally publish from `main` (merged, finished work). It works from any branch, and says so.
- What players get: the Web export preset (Godot: **Project → Export → Web**). Saves are stored in each player's browser.

### Doing it by hand (what the script does)
1. Godot: **Project → Export…** → pick **Web** → **Export Project** → save as `builds/web/index.html` (untick "Export With Debug").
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
