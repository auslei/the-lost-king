# Sprites — what we use, and what replaces it

Living list of every sprite and background in the game. **All of it is placeholder**:
the plan is to replace every row with our own art (rules: `docs/ops/art-spec.md`,
licences: `docs/ops/credits.md`). When you replace a row, change its **Status**.

Status: **placeholder** (third-party, in use) · **faked** (no art: code bends another
sprite) · **code-drawn** (shapes drawn in code) · **planned** (downloaded, not in the game yet) · **ours** (final).

## Characters

Frame sizes are width × height in pixels. Folder = `assets/sprites/gothicvania-cemetery/characters/`.

### Hero (`scenes/player/player.tscn`) — our knight (PixelLab), cell 100 × 80, faces right, empty hands

Built by `tools/knight_strips.gd` from `assets/sprites/knight/pixellab_test/raw/`; recipe in `docs/ops/sprite-prompts.md`.

| Animation | File | Frames | Status |
|---|---|---|---|
| idle | `knight/knight_idle.png` | 4 | ours |
| run | `knight/knight_run.png` | 8 | ours |
| jump / fall | `knight/knight_jump.png`, `knight_fall.png` | 2 + 2 | ours |
| light attack (thrust) | `knight/knight_attack_light.png` | 3 | ours (hit on frame 1) |
| heavy attack (chop) | `knight/knight_attack_heavy.png` | 8 | ours (hit on frames 4–5) |
| block / parry | `knight/knight_block.png`, `knight_parry.png` | 2 + 4 | ours |
| guarded walk | `knight/knight_block_walk.png` | 4 | ours (loops while walking in Block) |
| swing light (greatsword, scythe) | `knight/knight_attack_light_swing.png` | 4 | ours (hit on frame 2) |
| quick light / heavy (daggers) | `knight/knight_attack_light_quick.png`, `knight_attack_heavy_quick.png` | 4 + 4 | ours (hit on frame 1 / frame 2) |
| climb (from behind) | `knight/knight_climb.png` | 4 | ours (one frame per rung) |
| roll | `knight/knight_roll.png` (tucked frame) | 1 | ours, spun in code |
| hurt / death / drink | `knight/knight_hurt.png`, `knight_death.png`, `knight_drink.png` | 2 + 7 + 6 | ours |
| weapon skills | attack frames, frozen | — | reused |
| weapons (lance, greatsword, daggers, scythe) | `weapons/<name>.png`, drawn by `tools/make_weapons.gd`; on the fist per frame (`Player.HAND`), grip in each `.tres` | — | ours |

### Mobs and boss

**Redrawn 2026-12-22** (art direction feature): the animations listed below now use our own strips in
`assets/sprites/enemies/<creature>_<animation>.png`, redrawn by AI from the old sheets (same frames,
poses and sizes). The old Gothicvania files stay in the repo as the source the tool redraws from.
Recipe: `Godot --headless --path . -s res://tools/enemy_sheets.gd -- grid`, then
`python3 tools/nb_restyle.py <job> <try>` (jobs in `tools/enemy_jobs.json`, designs in
`tools/nb_prompts/enemy_*.txt`), then `... enemy_sheets.gd -- cut`. Status of these rows: **ours**.
Still placeholder: death puff, fireball, orb.


| Character | Scene | Sprite | Frame | Animations | Missing / faked |
|---|---|---|---|---|---|
| Skeleton | `scenes/enemies/skeleton.tscn` | `skeleton`, `skeleton-rise` | 44 × 52 | walk 8, rise-from-grave 6 | attack, hurt, stagger (walk frames reused) |
| Elite skeleton / buried | same scene, settings | `skeleton`, `skeleton-rise` | 44 × 52 | as above | own look |
| Ghost | `scenes/enemies/ghost.tscn` | `ghost` | 37 × 65 | float 4 | attack (fires a code-drawn orb, `orb.tscn`) |
| Hellcat (boss) | `scenes/bosses/hellcat.tscn` | `hell-gato` | 96 × 53 | run 4 | idle, swipe, pounce, roar, charge, stagger, phase change (all reuse run) |
| Deserter | `scenes/enemies/deserter.tscn` | `enemies/deserter_walk`, `deserter_attack` (new AI art, `tools/creature_strips.gd`) | 81 × 55, feet at (34, 54) | walk 6, attack 4 (guard, wind-up, thrust, recover) | death (smoke puff) |
| Carrion Crow | `scenes/enemies/crow.tscn` | `enemies/crow_fly`, `crow_dive` | 38 × 40, middle at (19, 20) | fly 4, dive 4 (perched, cawing, diving, hit) | death (smoke puff), a caw sound |
| Crag Ram | `scenes/enemies/ram.tscn` | `enemies/ram_run`, `ram_charge` | 58 × 41, feet at (29, 40) | run 6, charge 4 (standing, pawing, charging, stunned) | death (smoke puff) |
| Rock Hurler | `scenes/enemies/hurler.tscn` (+ `rock.tscn`, drawn in code) | `enemies/hurler_idle`, `hurler_throw` | 63 × 77, feet at (30, 76) | idle 4 (2 step frames unused), throw 4 (wind-up, throw, shove, hurt) | death (smoke puff) |
| Bell Warden (boss) | `scenes/bosses/bell_warden.tscn` | `enemies/warden_walk`, `warden_swing`, `warden_slam` | 100 × 132, feet at (39, 131) | walk 4, swing 4, slam 4 (lift, slam, toll, staggered) | death (small smoke puff), roar pose |
| Horned Giant (boss) | `scenes/bosses/horned_giant.tscn` (+ `boulder.tscn`, `rock_warning.gd`, drawn in code) | `enemies/giant_walk`, `giant_charge`, `giant_slam` | 82 × 123, feet at (38, 122) | walk 4 (2 stand, 2 step), charge 4 (wind-up, 2 run, stunned), slam 5 (lift, slam, boulder overhead, thrown, roar) | death (smoke puff) |
| Corin, Elsbeth (villagers) | `scenes/npcs/villager_corin.tscn`, `villager_elsbeth.tscn` | `enemies/corin`, `enemies/elsbeth` | 28 × 45, feet at (11, 44); 25 × 42, feet at (11, 41) | idle 2; Elsbeth also sitting 1 | walking |
| Hell Hound | `scenes/enemies/hell_hound.tscn` | `gothicvania-patreon/hell-hound/` (faces left, `flip_h`) | 64 × 32 (jump 65 × 48) | idle 6, walk 12 (patrol), run 5 (chase), jump 6 (lunge; wind-up = frame 0 + red tint) | death (uses `enemy-death` puff), hurt (white flash) |
| Hell Beast | `scenes/enemies/hell_beast.tscn` | `gothicvania-patreon/hell-beast/` (faces left) | 55 × 67 (burn 74 × 160) | idle 6, breath 4 (telegraph + red tint), burn 6 (death) | hurt (white flash) |
| Fireball (Hell Beast) | `scenes/enemies/fireball.tscn` | `hell-beast/fire-ball.png` | 19 × 16 | fly 3 (gold tint when parried) | — |
| Fire Skull | `scenes/enemies/fire_skull.tscn` | `gothicvania-patreon/fire-skull/` (faces left, shown at 0.6 scale) | 96 × 112 | burn 8 (fly / swoop; flare = tint + pulse), stunned 4 (`fire-skull-no-fire.png`, after a parry) | death (`enemy-death` puff) |
| Dark Ghost | `scenes/enemies/dark_ghost.tscn` | `gothicvania-patreon/dark-ghost/` (faces left) | 64 × 80 | idle 7, vanish 7, appear 6, shriek 4 (blast ring is code-drawn) | death (`enemy-death` puff) |
| Training dummy (Arena) | `scenes/enemies/training_dummy.tscn` | `skeleton` | 44 × 52 | 1 frame | — |
| Death puff (all enemies) | — | `enemy-death` | 44 × 52 | 5 | — |
| Unused | — | `ghost-halo`, `skeleton-rise-clothed` | | | |

### NPCs

| Character | Scene | Sprite | Status |
|---|---|---|---|
| Old Wanderer | `scenes/npcs/npc.tscn` | `skeleton-clothed` (8 frames) + see-through shader `ghostly.gdshader` | placeholder |

## Backgrounds, tiles and props

**Redrawn 2026-12-22** (highland scenery feature). Folder = `assets/sprites/highland/`. The old
Gothicvania pictures stay in the repo as the source the props are redrawn from.

| Thing | File | Size | Used in | Status |
|---|---|---|---|---|
| Sky (fixed to the screen, drifts slowly) | `sky.png` | 960 × 360, repeats | Cemetery, Arena, title | ours |
| Ruined keep (the landmark, one copy) | `keep.png` | 208 × 139 | Cemetery, Arena | ours |
| Far hills | `hills.png` | 960 × 147, repeats | Cemetery, Arena, title | ours |
| Near layer (graves, walls, arch) | `near.png` | 960 × 289, repeats (lower 160 rows = dark earth for pits) | Cemetery, Arena, title | ours |
| Ground tiles (16 × 16) | `tileset.png` via `scenes/levels/cemetery_tileset.tres`: holds orders, not art; `scenes/fx/ground.gdshader` fills them from `rock.png` (256 × 256) and `grass.png` (256 × 32) by level position | 448 × 160 | Cemetery, Arena | ours |
| Jump-through platform, breakable wall | same sheet and shader (`platform.gd`, `breakable_wall.gd`; wall adds a code-drawn crack); attic floors use the timber plank at (320, 80) | 16 px tiles | anywhere | ours |
| Secret-room back walls | `scenes/fx/cave.gdshader` on the `Gloom*` rectangles (dark `rock.png`) | — | Cemetery | ours |
| Trees, bushes, stones | `tree_1..3`, `bush_small`, `bush_large`, `stone_1..4` | as the old ones | Cemetery | ours |
| Shrine | `statue.png` | 63 × 75 | `scenes/world/shrine.tscn` | ours |
| Houses, chapel, village props | `house_a..c`, `church`, `well`, `wagon`, `barrel`, `crate`, `crate_stack`, `sign`, `street_lamp` | as the old ones | Cemetery village | ours |
| Villagers (idle) | `villager_bram.png` 5 × (40 × 47), `villager_elder.png` 8 × (34 × 42), `villager_mara.png` 7 × (37 × 46) | strips | `scenes/npcs/villager_*.tscn` | ours |
| Fog gate (golden veil), pickups (Ashes, shards, sapphires), HUD potion icons, enemy orb, Dark Ghost blast ring | — | — | world / HUD | code-drawn |
| Ladder | — (rails + rungs drawn in `scenes/world/ladder.gd`) | 16 px wide | anywhere | code-drawn |

Recipe. New pictures: `python3 tools/nb_scene.py <sky|hills|keep|near|rock|grass> <try>`, set the try in
`PICK` in `tools/scenery.gd`, then `Godot --headless --path . -s res://tools/scenery.gd`. Redrawn props:
`Godot --headless --path . -s res://tools/enemy_sheets.gd -- grid <job>`, `python3 tools/nb_restyle.py <job> <try>`,
`... enemy_sheets.gd -- cut <job>` (jobs in `tools/scenery_jobs.json`, designs in `tools/nb_prompts/scenery_*.txt`).

## Downloaded, not in the game yet (for the village + new mobs plan)

Both by ansimuz, public domain (CC0). Imported (only the files we use) into `assets/sprites/gothicvania-town/` (`environment/`, `environment/props/`, `villagers/`) and `assets/sprites/gothicvania-patreon/` (`hell-hound/`, `fire-skull/`, `hell-beast/`, `dark-ghost/`). Rows below move up into the tables above as each goes into the game.

**Gothicvania Town** — `GothicVania-town-files/PNG/`

| Thing | Files | Frame / size | Notes |
|---|---|---|---|
| Town tiles | `environment/layers/tileset.png` | 592 × 192, 16 px | roofs, walls, door, windows, wooden platforms, stairs. **No ladder: ladders are code-drawn** |
| Town background / middle layers | `environment/layers/background.png`, `middleground.png` | 384 × 288 | |
| Props | `environment/props-sliced/` | — | house-a/b/c, church, well, wagon, crates, barrel, sign, street lamp |
| Villagers (4) | `spritesheets/{bearded,hat-man,oldman,woman}-{idle,walk}.png` | 42–52 tall | idle + walk each |
| Music | `Music/rpg_village02_loop.ogg` | — | needs a credit check before use |

**Gothicvania Patreon's Collection** — candidates for new mobs

| Candidate | Files (`<name>-Files/PNG/`) | Frame | Animations |
|---|---|---|---|
| Demon | `demon-{idle,attack}.png`, `breath*.png` | 160 × 144 / 240 × 192 | big: a future boss |
| Nightmare (horse), wolf, Gothic hero, castle tiles | — | — | not planned |

## Placeholders: actions we will need art for

Nothing in the game draws these yet, or it fakes them. Our own art should cover them.

| Character | Action | Why / when |
|---|---|---|
| Hero | weapon skills: charge, slam, throw (knife drawn in code) | faked today |
| Hero | one attack set per weapon *type* (thrust, swing, quick stabs) | weapons change hitbox and look; see `docs/research/weapon-sprites-20261216.md` |
| Skeleton | attack (wind-up telegraph), hurt, stagger | reuses walk |
| Ghost | cast (orb) | reuses float |
| Hellcat | idle, swipe, pounce, roar, charge wind-up, stagger, phase 2, death | reuses run |
| Villagers | talk | idle is used |
