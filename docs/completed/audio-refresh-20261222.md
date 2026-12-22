From: game review 2026-12-22 (Human: "music is bad, we should do better music")

# Audio refresh: new music per area, and the missing sounds

Status: approved by the Human 2026-12-22 (Lyria 4 through OpenRouter, 4 tracks).

## Motivation
One sci-fi loop plays everywhere, the boss fight has no music of its own, and block, parry,
roll, pickups, potions, footsteps and menus are silent.

## Decisions and assumptions
- Four tracks made with Google Lyria 4 (`tools/music_gen.py`, prompts in `tools/music_prompts/`,
  about US$0.10 a try): title, Cemetery, boss fight, village (Hollowmere). Dark orchestral, no vocals.
- Tracks are kept as MP3 (Godot plays them as they are), set to loop on import.
- Claude can't hear: tracks are checked by length, loudness and the model's own description only.
  **The Human listens and says which to redo.**
- Music changes with a one-second crossfade. The boss track starts when the boss wakes and the
  level's track returns when it dies. The village track plays inside a `MusicZone` over Hollowmere.
- Missing sound effects are synthesised in code (`tools/make_sfx.py`, plain retro-style tones and
  noise): block, parry, roll, pickup, weapon found, drink, footstep, player death, menu move, menu
  select. They can be replaced file by file later.
- The old `cemetery_loop.ogg` (a sci-fi pack track) is removed, with its credits row.

## Sections
1. **Music code** — crossfade in `Music.play`; `Level.boss_music`; `MusicZone` (`scenes/world/`).
2. **Tracks** — generate, pick, import with loop on; wire title, Cemetery, boss, village.
3. **Sound effects** — `tools/make_sfx.py` → `assets/audio/sfx/*.wav`; `Sfx` constants;
   `Sfx.play_ui` for menus; calls in the player states, pickups, HUD banner and menus.

## Acceptance criteria
1. The title screen and the Cemetery each play their own track, and neither is the old file
   (which no longer exists). Every music track loops.
2. In the Cemetery, waking the Hellcat switches to the boss track; killing it switches back.
3. Walking into Hollowmere switches to the village track; walking back out returns to the Cemetery track.
4. Block, parry, roll, drinking, collecting a pickup, finding a weapon, running (footsteps), dying,
   and moving / pressing in a menu each play their own sound on the SFX bus.

Hand-checked by the Human: the four tracks sound right and loop without a jolt.

## Deviations
- The first Cemetery try came back empty from the model; try 2 is used. Total spend US$0.40 (4 tracks kept, try 1 of each but the Cemetery).
- Weapon-found fanfare and menu sounds are not placed in the world (`Sfx.play_ui`), so they also play while the game is paused.

- Review round 1 added: one function picks the track (boss fight > zone > level), so they can't disagree.

## Outcome (2026-12-22)
Shipped on `feature/audio-refresh`. 422 tests green. Two review rounds; findings fixed except the follow-ups below.

| Criterion | How it was checked |
|---|---|
| 1 Own looping tracks, old file gone | `test_audio_refresh.gd` |
| 2 Boss track from wake to death | `test_audio_refresh.gd` (also with the village zone) |
| 3 Village track inside Hollowmere only | `test_audio_refresh.gd` (also loading at the village shrine) |
| 4 The missing sounds | `test_audio_refresh.gd` |
| Tracks sound right and loop cleanly | **Open: the Human listens.** Claude checked only length (about 2 min each) and loudness (about -16 dB mean) |

## Follow-ups (not done)
- A track always restarts from its beginning when you come back to it (pacing across the village edge restarts it each time).
- No footsteps while a cutscene walks the knight.
- The crossfade is untested on the web build (players are set to stream playback, which is what fades need there).
- Sound effects are simple synthesised tones; replace any `.wav` in `assets/audio/sfx/` with a better one.
