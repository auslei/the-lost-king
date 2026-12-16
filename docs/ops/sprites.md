# Sprites — what we use, and what replaces it

Living list of every sprite and background in the game. **All of it is placeholder**:
the plan is to replace every row with our own art (rules: `docs/ops/art-spec.md`,
licences: `docs/ops/credits.md`). When you replace a row, change its **Status**.

Status: **placeholder** (third-party, in use) · **faked** (no art: code bends another
sprite) · **code-drawn** (shapes drawn in code) · **planned** (downloaded, not in the game yet) · **ours** (final).

## Characters

Frame sizes are width × height in pixels. Folder = `assets/sprites/gothicvania-cemetery/characters/`.

### Hero (`scenes/player/player.tscn`) — frame 100 × 59, faces right, **lance drawn into the sprite**

| Game action | Sprite used | Frames | Status |
|---|---|---|---|
| idle | `knight/knight_idle.png` (PixelLab, cell 100 × 80) | 4 | **ours** (trial) |
| run | `knight/knight_run.png` (PixelLab, cell 100 × 80) | 8 | **ours** (trial) |
| jump / fall | `hero/hero-jump` | 4 | placeholder |
| light attack | `hero/hero-attack` | 5 | placeholder |
| heavy attack | `hero-attack`, played slower | 5 | faked |
| block | `hero-attack` wind-up frame, held | 1 | faked |
| parry | 2-frame lance flick + code-drawn spark | 2 | faked |
| climb (ladder) | `hero-jump` pose, paused, mirrored every 8 px climbed | 1 | faked |
| roll (dodge) | `hero/hero-crouch` frame, spun in code + ghost trail | 1 | faked |
| hurt | `hero/hero-hurt` | 1 | placeholder |
| drink potion | idle frames | — | faked |
| weapon skills (charge / slam / flurry) | attack frames + code effects | — | faked |
| death | — (body just stops) | — | missing |
| switch weapon | colour tint per weapon (`Weapon.tint`) | — | faked |

### Mobs and boss

| Character | Scene | Sprite | Frame | Animations | Missing / faked |
|---|---|---|---|---|---|
| Skeleton | `scenes/enemies/skeleton.tscn` | `skeleton`, `skeleton-rise` | 44 × 52 | walk 8, rise-from-grave 6 | attack, hurt, stagger (walk frames reused) |
| Elite skeleton / buried | same scene, settings | `skeleton`, `skeleton-rise` | 44 × 52 | as above | own look |
| Ghost | `scenes/enemies/ghost.tscn` | `ghost` | 37 × 65 | float 4 | attack (fires a code-drawn orb, `orb.tscn`) |
| Hellcat (boss) | `scenes/bosses/hellcat.tscn` | `hell-gato` | 96 × 53 | run 4 | idle, swipe, pounce, roar, charge, stagger, phase change (all reuse run) |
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

Folder = `assets/sprites/gothicvania-cemetery/environment/`.

| Thing | File | Size | Used in | Status |
|---|---|---|---|---|
| Ground tiles (16 × 16) | `tileset.png` via `scenes/levels/cemetery_tileset.tres` | 448 × 160 | Cemetery, Arena | placeholder |
| Sky (back parallax layer) | `background.png` | 384 × 224, repeats | Cemetery, Arena, title | placeholder |
| Mountains (middle layer) | `mountains.png` | 192 × 179, repeats | Cemetery, Arena, title | placeholder |
| Graveyard (front layer) | `graveyard.png` | 384 × 123, repeats | Cemetery, Arena, title | placeholder |
| Trees, bushes, stones | `sliced-objects/tree-*`, `bush-*`, `stone-*` | various | Cemetery | placeholder |
| Shrine | `sliced-objects/statue.png` | 63 × 75 | `scenes/world/shrine.tscn` | placeholder |
| Fog gate, pickups (Ashes, shards, sapphires), HUD potion icons, enemy orb, Dark Ghost blast ring | — | — | world / HUD | code-drawn |
| Ladder | — (rails + rungs drawn in `scenes/world/ladder.gd`) | 16 px wide | anywhere | code-drawn |
| Jump-through platform, breakable wall | cemetery `tileset.png` regions, repeated (`platform.gd`, `breakable_wall.gd`; wall adds a code-drawn crack) | 16 px tiles | anywhere | placeholder |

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
| Hero | climb (ladder, up/down loop + top exit) | faked with the jump pose |
| Hero | death, drink, land, block, parry, roll, heavy attack | faked today |
| Hero | weapon skills: charge, slam, flurry | faked today |
| Hero | one attack set per weapon *type* (thrust, swing, quick stabs) | weapons change hitbox and look; see `docs/research/weapon-sprites-20261216.md` |
| Skeleton | attack (wind-up telegraph), hurt, stagger | reuses walk |
| Ghost | cast (orb) | reuses float |
| Hellcat | idle, swipe, pounce, roar, charge wind-up, stagger, phase 2, death | reuses run |
| Villagers | talk | idle is used |
