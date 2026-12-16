From: Human request 2026-12-15 ("I cannot hear it from the game")

# Audio basics — sound effects, Cemetery music, volume

**Motivation** — The game is silent: the pack's 5 sounds are imported but nothing plays them.
**Goal** — Swings, jumps, hits, kills and rising skeletons make sound; the Cemetery has looping music that doesn't restart when you die; Music and SFX volume are separate and tweakable in the editor's Audio panel.
**Usability** — Human tweaks volume in the Audio panel (bottom of the editor); swapping a sound later = replacing a file.

## Decisions

| Topic | Decision |
|---|---|
| Volume | Two audio buses, `Music` and `SFX` (`default_bus_layout.tres`). Godot's Audio panel already has sliders — no code, no in-game menu yet |
| SFX | `Sfx.play(node, sound, pitch)` (static, like PopupText). A positional player is added to the node's *parent*, so a dying enemy doesn't cut off its own death sound. Small random pitch change so repeats don't sound robotic |
| Music | `Music.play(node, stream)` (static). One player on the tree root, outside the level, so it keeps playing through death/rest reloads. Same track again = no restart. Level gets an `@export var music` |
| Track | Pascal Belisle's loop from the Cemetery pack zip. Needs credit → `docs/ops/credits.md` |
| Hooks | jump; light/heavy attack (heavy lower pitch); skill; player hurt (not on block/parry); enemy hurt (higher pitch); enemy/boss death; buried skeleton rising |

**Skipped (YAGNI):** in-game volume menu; block/parry/footstep/boss-roar sounds (no files for them yet).

## Status
- [x] Buses, Sfx, Music, hooks, credits (`docs/ops/credits.md`), tests (`test/test_audio.gd`). 192 green

Note: the test run now ends with "leaked instance … OggVorbis" warnings — the last sounds still playing when the test process quits (the audio server frees them on its next mix). Test-process exit only, not the game.
