# The Lost King — Claude notes

Godot 4.7.2, GDScript, 2D soulslike side-scroller. Skeleton plan (M0–M8) done: `docs/completed/skeleton-mvp-20261215.md`. Next: M9 levels (new plan in `docs/plans/`). Art rules: `docs/ops/art-spec.md`.

## Commands
- Godot binary: `/Applications/Godot.app/Contents/MacOS/Godot`
- Tests (must stay green): `Godot --headless --path . --fixed-fps 60 -s res://test/run_tests.gd` (wrap in `timeout 300`)
- After adding a new `class_name`, run `Godot --headless --path . --import` once, or scripts fail with "Could not find type".
- See it running (no window needed): `Godot --path . --write-movie <dir>/f.png --fixed-fps 60 -s <script>` — a SceneTree script that instances `scenes/levels/arena.tscn` and drives `Input.action_press`; read the PNGs.

## Conventions
- Characters = `CharacterBody2D` toolbox script + `StateMachine` child with one `State` node/file per mode. States call toolbox helpers; `machine.change_to(&"Name", msg)`.
- Reusable components in `scripts/components/` (Health, Stamina, Hitbox, Hurtbox). Hits flow Hitbox → `Hurtbox.receive_hit(hitbox)` → owner's `_on_hurt(hit)`; the current state may intercept via `on_hit(hit) -> bool` (Block does block/parry). Attackers react to parries via `on_parried()` on the hitbox's `owner`.
- "Body" Node2D pivot holds everything that flips; `body.scale.x` = facing. Art that faces left gets `flip_h = true` so every character faces right by default.
- Physics layers: 1 world, 2 player, 3 enemies (solid ones: player and enemy block each other, `Enemy.set_solid`; ghosts, bosses, buried and dying enemies are not), 4 player_hurtbox (value 8), 5 enemy_hurtbox (value 16), 6 platforms (value 32: one-way, player and ground enemies stand on them; Down+Jump drops through). Hitboxes sit on layer 0.
- Weapons are data: `Weapon` Resources in `data/weapons/*.tres`; progress (current weapon, levels, shards) lives in the Player's `Arsenal` node. Player's `light_damage` etc. are read-only properties from the current weapon. A new weapon = a new `.tres`; only a new *kind* of skill needs code (`scenes/player/states/skill.gd`).
- Progress that must survive reloads/quitting lives in the `GameState` autoload (`scripts/autoload/game_state.gd`, saves to `user://save.json`); tuning for levels/attributes is `data/balance.tres`. Arsenal stores weapon levels there by weapon `resource_path`. Potions (health / mana = Focus) and sapphires live in GameState (`potions`, `potion_max`, `sapphires`, keyed "health"/"mana"); drunk via the player's Drink state, refilled on rest and death. Kill rewards are ground pickups (`Pickup.spawn`, `scenes/world/pickup.gd`; not saved, collecting saves; no floor below = paid at once); tests use `drops(parent)` / `collect_drops(parent)` from TestCase.
- Every level's root script extends `Level` (`scripts/level.gd`) and has children `Player`, `Hud` and `Ground` (TileMapLayer); it handles shrine spawn, Ash pile, rest menu, death. Camera limits, end walls and pit death come from `Ground`'s used tiles — no hand-set limits. Enemies are direct children of the level (pit check). Main scene = `scenes/ui/title_screen.tscn` (→ Cemetery); the Arena is a debug room. Levels reload only when they are `current_scene`, so tests "reload" by instancing a fresh level.
- Bosses extend `Boss` (`scenes/bosses/boss.gd`, itself an `Enemy`): asleep until `wake()` (a `FogGate` calls it), `tempo()` speeds phase 2, beaten bosses free themselves on load. Boss-specific moves are states in `scenes/bosses/states/`. Hazards set `Hitbox.unblockable`.
- World pieces in `scenes/world/` (all `@tool`, drawn in code so they show in the editor): `OneWayPlatform` and `BreakableWall` (position = top-left), `Ladder` (position = top-middle; its top must be a platform or a gap in solid floor), `Treasure` (once-only pickup, `once_id`), `HiddenDoor`, `Shrine`, `FogGate`. Remembered things use `GameState` flags: `wall:<id>`, `treasure:<id>`, `met_<npc>`.
- Cutscenes: a script extending `Cutscene` (`once_flag`, async `play(d)`), run with `CutsceneDirector.run(level, scene)`. The player goes to the `Scripted` state; enemies pause while `CutsceneDirector.is_playing()`. All dialogue text lives in `scenes/cutscenes/story_text.gd`.
- Controls: Hollow Knight-style keyboard (arrows, Z jump, X/S attacks, C dodge, D block, F skill, Q switch, A drink potion, W swap potion, Up/E interact), no mouse; pad Y = interact, pad X = drink, d-pad Down = swap potion. Menus: A / Enter / Space select, B / Esc back (`ui_accept` / `ui_cancel` are set in project.godot — Godot 4.7's defaults have no pad buttons). The title screen lists them by hand and `test/test_controls.gd` pins them — change all three together. Touch screens (web on phones): `TouchControls` (`scenes/ui/touch_controls.gd`, added by every `Level`) presses the same actions — a new gameplay action needs a row in its `BUTTONS`. Display stretch aspect is `expand` (wide screens see more level).
- Sound: `Sfx.play(node, Sfx.X, pitch)` and `Music.play(node, track)` (`scripts/fx/`), buses `SFX` / `Music`. Third-party files get a row in `docs/ops/credits.md`.
- Player input goes through the input buffer (`player.buffered(action)` / `consume(action)`) for dodge and attacks; don't read `is_action_just_pressed` for those in states.
- Tunables are `@export` vars so the Human can tweak them in the Inspector. Comments are written for a beginner (the Human is learning).
- Scenes were generated by throwaway builder scripts; edit existing scenes by loading with `instantiate(PackedScene.GEN_EDIT_STATE_MAIN)`, modifying, and re-packing, so Inspector edits are kept. Never rebuild a scene from scratch.

## Gotchas
- An `Area2D` with `monitorable = false` does not detect static bodies (walls/floors). Keep hitboxes monitorable.
- Godot can report an action as *held* one frame before *just pressed*; check fresh presses for more than the entry frame.
- In tests, `await tree.physics_frame` resumes *before* nodes run that frame: wait 2 steps after `Input.action_press` before asserting.
- Set exported values on an instance *before* `add_child` if `_ready` reads them.
- The test runner resets `GameState` and points it at `user://test_save.json` before every test, and fails a test on any script error (a crashed test used to count as passed).
- A `-s` script that names a class whose script uses `GameState` fails to compile ("Identifier not found: GameState"): `-s` scripts compile before autoloads exist. In throwaway driver scripts, `load()` such scripts or use `has_method` instead of the class name. Tests are fine (the runner loads them later).
- `--write-movie` runs: fake `Input.action_press` taps are unreliable for UI (dialogue/menus); drive those by calling methods (`box().press()`, `npc.talk()`).
- Builder/driver `-s` scripts: do the work in `_initialize()` (not `_init`) so scripts using GameState compile; instance child scenes with `instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)` or every property is saved as an override. GameState resets itself in its `_ready` after `_initialize`, so drivers set flags/build levels on the first physics frame.
- macOS `sed` treats `\n` in replacements literally — use python for multi-line edits.
