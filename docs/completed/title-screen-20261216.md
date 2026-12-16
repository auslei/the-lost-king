From: Human request 2026-12-15

# Title screen

**Motivation** — The game drops you straight into the level; there's no title, no way to see the controls, no way to start over.
**Goal** — Launching shows "The Lost King" over the cemetery art, a menu (Continue / New Game / Quit, or Start / Quit with no save) and the full control list. Works with keyboard and controller only (no mouse needed).
**Usability** — Arrows / d-pad pick, Enter / Space / Z / pad A press. New Game asks "are you sure?" when a save exists, because it wipes it.

## Decisions
| Topic | Decision |
|---|---|
| Layout | Title on top, menu in the middle, controls panel always visible below (Human picked) |
| Buttons | Save exists → Continue, New Game (confirm), Quit. No save → Start, Quit (Human picked) |
| New Game | `GameState.reset()` + `save()` (overwrites the old save), then load the Cemetery |
| Music | Title plays the Cemetery track; `Music` keeps it going into the level without a restart |
| Controls text | Written out by hand (matches `test_controls.gd`). If keys change, update both |
| Scene | `scenes/ui/title_screen.tscn` = main scene; levels unchanged. Builder script, then the Human can restyle in the Inspector |

**Skipped:** pause menu / "back to title" from in-game; settings screen; custom font (assets/fonts is empty).

## Status
- [x] Title scene + script + tests (`test/test_title.gd`). 203 green. Real run: title → Continue → Cemetery, music carries over
