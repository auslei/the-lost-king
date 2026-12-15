# The Lost King — Skeleton / MVP Plan

From: first conversation with the Human (no backlog item yet).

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

### Next: M5 — Weapons (not started)
Agreed scope (from the plan table): 3 weapons as `.tres` Resources (e.g. lance, greatsword, twin daggers), each with damage/stamina/speed/reach, a special skill using a new "Focus" bar (weapon_skill action: O / gamepad Y), upgrades +0…+5 with materials, a key to switch weapons in the Arena.
Open questions to settle with the Human before building: weapon names/feel, what the skill per weapon does, how upgrades are bought (in M6 shrine, or a debug key for now), where per-weapon parry/block values live (weapon vs shield).
Note: only one hero attack animation exists (lance thrust); other weapons need placeholder visuals (tinted/scaled thrust, or code-drawn arcs) until art arrives.

- [ ] M5 … M8
