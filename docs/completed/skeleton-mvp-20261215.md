# The Lost King — Skeleton / MVP Plan

From: first conversation with the Human (no backlog item yet).
Outcome: M0–M8 shipped to main on 2026-12-15 (169 tests green). M9 (levels) continues in a new plan.

## Preamble

**Motivation** — Build a 2D side-scrolling action game with "soulslike" combat (hard, deliberate fights, like Elden Ring), and learn game development along the way. No prior game-dev experience.

**Goal (success criteria for this plan)**
- One test screen ("the Arena") where every core mechanic can be tried.
- Player can: run, jump, light attack, heavy attack, dodge-roll, block, parry, use a weapon skill.
- At least 2 mob types and 1 boss fight that drops a weapon.
- 3 weapons, each with its own special skill and upgrade levels.
- A checkpoint ("shrine") with rest, respawn and death penalty.
- A cutscene placeholder that runs on the same game systems (real characters, real camera).
- Code is split so new weapons, mobs and levels are mostly *data*, not new code.

**Usability** — Single player, on Mac. Keyboard first, gamepad supported from day one (Input Map makes this free).

## Decisions & assumptions

| Topic | Decision |
|---|---|
| Engine | Godot 4.7.2 (installed), GDScript |
| Genre | 2D side-scroller with soulslike combat. Original names, story and art — inspired by the genre, not a copy of Elden Ring |
| Art style | Gothic retro pixel art, detailed (gothic action-platformer feel, our own designs). Screen **480×270** (×3 windowed, ×4 at 1080p, integer scaling), nearest-pixel filtering. Changed from 640×360 in M1 to fit the pack's 384-px art. Spec: `docs/ops/art-spec.md` |
| Art for now | "Gothicvania Cemetery" (ansimuz), public domain — imported. Missing animations are faked (see art spec) |
| Art pipeline later | Sprites made in Gemini/ChatGPT or by an illustrator must follow one spec (frame size, frames per action) — written up in M0 |
| Data | Weapons, mobs, bosses = Godot **Resources** (`.tres` files: data you edit in the Inspector) |
| Tests | Own ~50-line runner (`test/run_tests.gd`, no addon) — GUT was planned but not needed. Run: `Godot --headless --path . --fixed-fps 60 -s res://test/run_tests.gd` |
| Version control | `git init` this folder (it is not a git repo yet) |
| Level building | Deferred until the Arena mechanics feel right |

Rejected: building all levels up front (mechanics would change under them); 3D (much harder); a paid asset pack (not needed yet).

## Folder layout

```
scenes/   player/  enemies/  bosses/  weapons/  ui/  levels/  cutscenes/
scripts/  components/ (health, stamina, hitbox, hurtbox, state machine)
          autoload/   (GameState, EventBus)
data/     weapons/*.tres  enemies/*.tres
assets/   sprites/  audio/  fonts/
test/     unit tests (GUT)
```

## Core architecture (short)

- **Scene** = a reusable building block (player, enemy, door). **Node** = a part inside it.
- **Components** — small nodes reused everywhere: `Health`, `Stamina`, `Hitbox` (deals damage), `Hurtbox` (receives it).
- **State machine** — the player and each enemy is always in one state: Idle, Run, Jump, Attack, Roll, Block, Parry, Stagger, Dead. Each state is one small script. Keeps combat bugs contained.
- **EventBus** (autoload = global script) — signals like `player_died`, `boss_defeated`, `item_picked`. Systems talk without knowing each other.
- **GameState** (autoload) — inventory, weapon levels, currency, last shrine, story flags. Saves to disk.
- **Cutscenes** — a `CutsceneDirector` plays a list of steps: `move actor to X`, `play animation`, `say line`, `camera pan`, `wait`, `set flag`. Actors are the *real* player/NPC scenes, driven by fake input. So the cutscene reuses movement, animation and combat.

## Milestones

Each milestone ends with something you can play. After each one I explain the new Godot ideas, and give you one small hands-on task in the editor.

| # | Milestone | Playable result | You learn |
|---|---|---|---|
| M0 | Setup | Git, folders, input map, sprite pack imported, sprite spec doc | Editor tour, nodes vs scenes, Input Map |
| M1 | Movement | Knight runs, jumps, camera follows in the Arena | `CharacterBody2D`, physics, `AnimatedSprite2D`, Camera2D |
| M2 | Combat core | Light/heavy attack, stamina bar, health, training dummy | Hitbox/Hurtbox, signals, state machine |
| M3 | Defence | Dodge roll (invincible frames), block (costs stamina), parry (tiny window → enemy staggered → critical hit) | Timers, animation-driven timing, tuning feel |
| M4 | Mobs | Melee grunt + ranged archer with simple AI (patrol, chase, attack, telegraph) | Enemy AI states, raycasts, projectiles |
| M5 | Weapons | 3 weapons (e.g. sword, greatsword, spear), each with a skill (uses a "Focus" bar), upgrade +0…+5 with materials | Custom Resources, data-driven design |
| M6 | Loop | Shrine checkpoint: rest heals + respawns mobs; death drops currency, pick it back up; save/load | Autoloads, save files |
| M7 | Boss | 2-phase Arena boss, boss health bar, fog gate, drops a weapon | Bigger state machines, phases, UI |
| M8 | Story placeholders | Intro cutscene, NPC dialogue box, trigger zones, story flags | Reusable cutscene steps |
| M9 | Levels (next plan) | Tilemap areas, transitions, one boss per area | TileMap, level design |

Test focus per milestone: stamina spend/regen, damage after block, parry window both sides (inside = parry, outside = hit), upgrade costs and stat scaling, save → load round-trip, currency drop/recover.

## Verification

- Run the Arena from the editor (F5) after each milestone; you play-test and give feel notes.
- Test suite green before each milestone is called done (`test/run_tests.gd`, see CLAUDE.md).
- Tuning numbers (jump height, parry window, stamina costs) live in the Inspector so you can tweak them yourself.

## Status

- [x] M0 — git, folders, input map, display settings, art spec, Gothicvania Cemetery pack imported (public domain)
- [x] M1 — Player (run, jump, short hop, coyote time, jump buffer), Arena (tiles, 3 platforms, parallax), camera. 11 tests green
- [x] M2 — Health/Stamina/Hitbox/Hurtbox components, node-based StateMachine (Move/Attack/Hurt/Dead), light+heavy lance attacks with attack queueing, training dummies (passive + telegraphed attacker), HUD bars, restart on death. Named collision layers. 31 tests green
- [x] M3 — Roll (i-frames 0.03–0.3 s, spin + afterimages), Block (hold V: front only, chip 20%, stamina cost, guard break, slow regen, no turning), Parry = perfect block (fresh V press ≤0.18 s before a hit; no damage/stamina, attacker stunned → x3 riposte; 0.4 s anti-mash cooldown; no separate parry key — Human's decision). Keys: LMB light, RMB heavy, Shift dodge, V block. Placeholder anims from existing frames + Spark FX. 52 tests green
- [x] M4 — Enemy base (toolbox + StateMachine; poise: normal hits don't interrupt; parry → Stagger → x3 critical; death puff; `died` signal). Skeleton: Patrol/Chase/Attack (red wind-up → lunge → recover)/Stagger/Dead, optional buried start (Dormant → rise). Ghost: Hover+shoot orbs with glow telegraph; parried orb reflects at x2 damage. Hitbox rewritten: always monitoring + instant `_active` flag + per-frame overlap scan (monitorable must stay true to see walls); Arena low platform raised (was 32 px clearance). 66 tests green
- [x] Roll fix — input buffer (0.2 s) for dodge/attacks; stamina bar flashes on refusal. 73 tests green

### M5 — Weapons (done)

**Human's choices (2026-12-15):** Lance / Greatsword / Twin daggers. Skills: Charge / Slam / Flurry. Focus fills from hits and parries only (no regen). Upgrades: rules + a debug key now; shrine menu in M6.

**Design**
| Piece | What |
|---|---|
| `Weapon` Resource (`scripts/weapons/weapon.gd`, `data/weapons/*.tres`) | name, light/heavy damage + stamina, light/heavy anim speed, heavy lunge, reach (hitbox length), tint (stand-in visual), skill (charge/slam/flurry), skill focus cost + damage (skill timings are Player exports), upgrade costs (shards per level), damage bonus per level |
| `Arsenal` node on the Player | owned weapons, current one, level per weapon, shard count; `switch_next()`, `upgrade_cost()`, `try_upgrade()`, `scaled()` (damage × (1 + bonus × level)). M6's GameState will save it |
| `Focus` component | 0–100, starts empty, `gain()`, `try_spend()` (needs the full cost, unlike stamina) |
| Player | light/heavy numbers become read-only properties from the current weapon (states/tests unchanged); `focus_per_hit` (light/heavy hits only) and `focus_per_parry` |
| `Skill` state | Charge: fast dash, invincible, hitbox on. Slam: wind-up, then hits both sides at once (separate `SkillHitbox`, not flipped). Flurry: 4 quick hits |
| Input | `weapon_skill` O (+F, near WASD) / pad Y; `switch_weapon` Q / pad Back; `debug_upgrade` U (Arena only) |
| HUD | Focus bar (blue), weapon name +level, shard count |
| Visuals | Lance art reused for all three: per-weapon tint + reach until real art arrives |

**Assumptions:** shield values (block/parry) stay on the Player, not the weapon. Material = "shards", Arena starts with 15 (enough for one weapon to +5: costs 1,2,3,4,5). +10 % damage per level. Skills cost Focus only, no stamina.

**Tests:** arsenal switch/upgrade (cost paid, refused when poor, refused at +5, damage scales), focus gain/spend both sides, hits fill focus, parry fills focus, skill refused without focus, each skill deals damage, charge is invincible, slam hits behind, switch changes damage dealt.

- [x] M5 — Weapon Resources (lance, greatsword, twin daggers), Arsenal (switch Q, upgrades +0…+5 with shards, debug U in Arena), Focus bar (hits +8, parry +35, no regen), skills Charge/Slam/Flurry (O or F). Review fixes applied. Kept on purpose: Focus is paid when the skill starts, so getting hit in the slam wind-up loses it. 94 tests green
- [x] M6 — GameState autoload + save file; character levels (Ashes, 1 point: Str/End/Int/Luck, `data/balance.tres`); weapon upgrades with shards to +3 then rare shards; enemy Ashes + elites (gold, ×2) dropping shards by chance; death drops Ashes as a glowing pile (dead body can't pick it up); Shrine scene (E to rest → save, reload, menu: level up / upgrade / leave; pad + keys); shared `Level` base. Arena: shrine + elite skeleton; debug U = +100 ashes, +1 shard, +1 rare. Review fixes applied. Test runner now fails tests on script errors. 135 tests green
- [x] M7 — Boss room behind a fog gate (Arena extended to x 1088). Hellcat "Ashmaw, the Grave Cat" (`Boss` base: phases, tempo, wake, rewards; states Asleep/Stalk/Pounce/Swipe/Charge/Roar + reused Stagger/Dead). Phase 2 at 50 %: roar, 35 % faster, Charge leaves unblockable fire. Boss bar. Drops Hellfang Scythe (data only, slam skill), 2 rare shards, 400 Ashes; stays dead (GameState.defeated_bosses, found_weapons; weapon in hand now saved by path). Review fixes applied. 154 tests green
- [x] M8 — Story flags; Cutscene + CutsceneDirector (Scripted player state, steps say/wait/walk/pose/face/fade_in, enemies freeze, 0.4 s grace after); DialogueBox (typewriter, top of screen); Npc (steps beside you, first talk + repeat line); TriggerZone (waits until you're free); all text in `scenes/cutscenes/story_text.gd`. Arena: intro wake-up at the shrine, Old Wanderer (ghostly shader) at x −600, fog warning. Old saves skip the intro. Review fixes applied. 169 tests green
- Next: M9 levels — a new plan

### M6 — Loop (done)

**Human's choices (2026-12-15):**
- Two upgrade paths. **Ashes** (every enemy, lost on death, recoverable from where you died) buy **character levels**. **Shards** (special mobs only, never lost) buy **weapon levels**.
- 1 attribute point per level, spent at the shrine on one of: Strength, Endurance, Intelligence, Luck.
- Shards take a weapon +0→+3 (costs 1, 2, 3); **rare shards** take it +3→+5 (costs 1, 2).
- Resting respawns all regular enemies (bosses stay dead, from M7).
- Rejected: buying shards with Ashes (Human wants shards to come only from special mobs).

**Attributes** (each point; all numbers are exports, first guesses)
| Attribute | Gives |
|---|---|
| Strength | +5 % light/heavy damage |
| Endurance | +8 max health, +6 max stamina |
| Intelligence | +6 % skill damage, +5 max Focus |
| Luck | +5 % Ashes from kills, +3 % shard drop chance |
Level cost in Ashes: 100 at level 1, ×1.2 each level (rounded).

**Design**
| Piece | What |
|---|---|
| `GameState` autoload | All progress that must survive a scene reload: ashes, level, attribute points, shards, rare shards, weapon levels, weapon in hand, last shrine, dropped-ashes pile (position + amount). `save()` / `load()` to `user://save.json` |
| `Stats` (on GameState) | Attribute values → bonus helpers (`damage_multiplier()`, `max_health()`…). Player applies them on spawn and after a level-up |
| Arsenal | Same API; levels and shards stored in GameState. `Weapon.upgrade_costs` stays one list; new `rare_from_level := 3` says from which level the cost is in rare shards |
| Enemy rewards | `ashes_reward`, `elite` (glowing tint, ×2 health, ×2 ashes), `shard_chance`, `rare_shard_chance` (elite only). Drops become a popup + counter for now (pickups later) |
| Death | Ashes drop as a glowing pile where you fell → scene reloads → you start at the last shrine. Touch the pile = ashes back. Die before that = old pile gone |
| Shrine scene | Area2D + art; press E (`interact`) → rest: full health, Focus refilled, sets respawn, saves, enemies respawn (scene reload). Menu: **Level up** (pick an attribute, shows cost) / **Upgrade weapon** (shows shard or rare cost) / **Leave**. Keyboard + pad |
| HUD | Ashes counter; shards + rare shards next to the weapon label |
| Arena | One shrine near the start; one elite skeleton; debug U key and free shards removed |

**Tests:** save → load round-trip; level cost curve; each attribute's effect; level-up refused when poor; death drops ashes, pickup recovers, second death loses the first pile; shrine rest heals + sets spawn; weapon upgrade uses shards to +3 then rare shards, refused when short; enemy death gives ashes (Luck bonus), elite drop chances; respawn after rest.

### M7 — Boss (done)

**Human's choices (2026-12-15):** boss = the pack's **hellcat** (scaled ×1.5). Phase 2 (below 50 %) = faster + a new move. Drop = a **4th weapon reusing an existing skill kind** (data only), plus rare shards and Ashes.

**Design**
| Piece | What |
|---|---|
| Boss room | Arena extended right: floor to x = 1072, old right wall becomes the **fog gate** at x = 656, new wall at 1088, camera limit 1072 |
| `FogGate` (`scenes/world/fog_gate.tscn`) | Solid wall + "E Enter" prompt. E moves you through (one way) and wakes its boss. Gone for good once that boss is beaten |
| `Boss` (`scenes/bosses/boss.gd`, extends Enemy) | `boss_id`, `display_name`, phases (`phase_two_at` 0.5), `tempo()` (phase 2 speed-up 1.35), `drop_weapon`, `rare_shard_reward`. Asleep until `wake()`. Death → GameState.defeated_bosses + weapon + rare shards + Ashes, saved |
| Hellcat (`scenes/bosses/hellcat.tscn`) | States: Asleep, Stalk (pick a move by distance + cooldown), Pounce (crouch telegraph → leap at you → landing hit), Swipe (2-hit combo), Charge (phase 2 only: telegraph → dash across the room leaving **fire** that burns for 3 s), Roar (phase change, brief), Stagger/Dead (reused) |
| `FireTrail` | Hitbox hazard; ticks damage every 0.5 s, fades after 3 s |
| Boss bar | HUD: name + wide bar at the bottom; shown on wake, hidden on death |
| GameState | `defeated_bosses`, `found_weapons` (paths) — saved. Arsenal adds found weapons to its list |
| New weapon | `data/weapons/hellfang_scythe.tres`: long reach, sweeping, medium speed, purple-red tint, skill = slam |

**Assumptions:** the boss can be parried (shorter stun, 0.8 s). Resting doesn't revive a beaten boss. Dying in the fight resets the boss (level reload).

**Tests:** sleeps until woken; gate passes one way and blocks; phase 2 at half health (faster, charge unlocked; charge never in phase 1); pounce lands near you; fire hurts then expires; defeat → recorded, weapon + rare shards + Ashes, saved; after reload boss and gate are gone and the weapon is in the Arsenal; boss bar shows/hides.

### M8 — Story placeholders (done)

**Human's story (2026-12-15):** the hero wakes at the shrine with no memory and talks to himself. The first NPC (an old wanderer) answers cryptically: this is the End World, the King is lost, find the King to bring back the light. NPC look: robed (clothed) skeleton tinted pale blue-grey. Dialogue: the draft agreed in chat, all lines in `scenes/cutscenes/story_text.gd`.

**Design**
| Piece | What |
|---|---|
| `GameState.flags` | Saved story facts (`intro_seen`, `met_wanderer`, `fog_warning`) |
| `Cutscene` (RefCounted) | One script per scene with `once_flag` and an async `play(director)` made of steps |
| `CutsceneDirector` | Runs one cutscene: locks the player (new `Scripted` player state: invincible, no input, walks/poses on command), steps `say`, `wait`, `walk`, `pose`, `face`, `fade_in`; sets the flag and saves; unlocks once E/accept is released |
| `DialogueBox` | Bottom box: speaker + typewriter text; E / Enter / pad A finishes the line, then advances |
| `Npc` | Zone + sprite + "E  Talk". First talk = its conversation cutscene; later = its repeat line |
| `TriggerZone` | Plays a cutscene once when the player walks in |
| Level | Plays `intro_cutscene` on load if its flag isn't set |
| Arena | Intro (wake at shrine, which becomes the respawn point); Old Wanderer at x −470; fog trigger near the gate |

Rejected: cutscenes as Inspector-edited step lists (more machinery than a few lines of script; can come later if the Human wants to author them in the editor).

**Tests:** flags save/load; box typewriter + advance; director locks/unlocks player, sets flag, saves; intro plays once on a new game and not again; NPC first talk vs repeat; trigger fires once; the E that ends a conversation doesn't restart it.
