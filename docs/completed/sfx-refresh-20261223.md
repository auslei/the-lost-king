From: docs/backlog/sound-effects-refresh-20261223.md (the Human's request on 2026-12-23: "sound effects ... sounded dated").
Builds on `feature/hidden-rooms` (stacked on stage-end and vertical-world; none merged when this started).

# Sound effects refresh

## Decisions (the Human's answers, 2026-12-23)

- **Source:** free recorded packs, public domain (CC0). No account, safe to sell later, a row each in the credits.
- **Scope:** replace all 15 sounds and add own sounds for events that borrowed one. 30 sounds in all.

## How

- `tools/sfx_build.py` holds a recipe per sound: layers of source recordings, each with a speed, a gain and a delay, then a length and a loudness. It writes `assets/audio/sfx/<name>.wav`.
- The source recordings it uses (49 files, 3 MB) live in `tools/sfx_sources/<pack>/` (not imported by Godot).
- The old script `tools/make_sfx.py` and the five old `.ogg` files are removed.
- Packs (all CC0, from OpenGameArt): RPG Sound Pack and Swishes Sound Pack (artisticdude); 100 CC0 SFX, 80 CC0 RPG SFX, 80 CC0 creature SFX (rubberduck); Different steps on wood, stone, leaves, gravel and mud (TinyWorlds); Crow caw (zeroisnotnull).

## The sounds

| Sound | Was | Used for |
|---|---|---|
| attack, attack_swing, attack_quick | one whoosh | the lance's thrust, the greatsword's swing, the daggers |
| hurt, kill, rise | old .ogg | a hit landing, a monster dying, a skeleton rising |
| jump, roll, step, block, parry, death, drink | synth | the knight |
| pickup, found, menu_move, menu_select | synth | loot and menus |
| chest | "found" | a chest opening |
| portal | none | stepping through the stage portal |
| crumble | "kill", low | a secret wall breaking |
| caw | "hurt", high | the crow's warning |
| growl | "jump" | the hound's lunge |
| spit, swoop, throw | "attack" | fire skull, ghost, rock hurler |
| snort, impact | "attack", "block" | the ram's charge and its crash into a wall |
| shriek | "rise", high | the dark ghost's shriek |
| roar | none | the Hellcat's rage |
| bell | "parry", low | the Bell Warden's bell |

## Acceptance criteria

1. Every sound in `Sfx` is its own recorded file (30, all different, none of the old ones left).
2. The three weapon types swing with three different sounds.
3. A chest opening, a wall crumbling, the portal, the crow's caw and the Warden's bell each play their own sound.
4. The older sound tests still pass (jump, attack pitch, hurt, kill, block, parry, steps, menus).
5. By ear (the Human): the sounds fit. The Orchestrator cannot hear; picks were made from file names and measurements.

## Status

Done 2026-12-23. Outcome: 30 recorded sounds built by `tools/sfx_build.py`; 607 tests green. One review round (9 findings: 7 fixed, 1 not real, 1 left for the Human's ear). Criterion 5 (by ear) is still open: the Human has not listened yet.

## Deviations

- The acceptance tests were written just before the wiring and were not run red first.
- Review: the weapon skill now uses the weapon type's swing; the crow dives with a plain whoosh, not the ghost's rush; saved hurt pitches for crow, hurler and Warden were retuned for the new hit sound; the tool reports a missing ffmpeg plainly.
- Review finding not real: the Hellcat's charge is its own state file with no sound; only the ram snorts.
- Left for the Human's ear: the menu click and the portal sound start together on "yes".
