From: Human request, 2026-12-16 (friends will play the web build on phones).

# Touch controls for the web build

## Motivation / goal / usability
- **Motivation:** friends won't play on PC. They open https://auslei.github.io/the-lost-king/ on a phone.
- **Goal:** on a touch screen, every gameplay action and every menu can be done by tapping. On a PC nothing changes (the controls stay hidden).
- **Usability:** phone held sideways, two thumbs. Left thumb moves, right thumb fights.

## Decisions (picked by the Human)
- **Layout: "big four + small row".** Big: Jump, Attack (light), Dodge, Block in a diamond, bottom-right. Small: Heavy and Skill above the diamond; Weapon switch, Swap potion and Drink along the top-right.
- **Movement: virtual joystick** (floating: it appears where the left thumb lands on the left part of the screen). Left/right = `move_left` / `move_right` with strength. Pushing up = `interact` + `move_up` (the game uses Up only to talk/rest/enter, like the Up arrow). Down = `move_down`.
- **Screen fit: fill the screen.** `display/window/stretch/aspect = "expand"`: wide phones see more level sideways, no black bars. 16:9 PCs look the same.

## Assumptions
- Buttons use Godot's built-in `TouchScreenButton` (presses an Input action; multi-touch works). They are drawn with radial `GradientTexture2D` circles and a short text label, with no new art files.
- Shown only when `TouchControls.touch_screen()` (a touch screen, or `force_touch` in tests); an `@export var always_show` forces them.
- Hidden while the game is paused (shrine menu), so they don't cover the menu buttons; every held action is released on hide.
- Menus (title, shrine) are Godot Buttons, so taps already work. Dialogue: a tap anywhere advances it.
- Phone held upright: a "Turn your phone sideways" notice covers the game (touch devices only).
- Each level gets the controls from `Level._ready()` (one line), so every level has them without editing scenes.
- Review fixes: release held actions when the level reloads; upright phone pauses the game; a second finger's tap reaches menu buttons (Godot 4.7 Buttons take any finger's touch natively, pinned by a test); two taps in one frame advance dialogue once; up only when the push is mostly up; dialogue box and boss bar centred on wide screens; title screen shows a touch hint instead of the keyboard list.

## Sections (done inline: small)
1. `scenes/ui/touch_controls.gd` (buttons + joystick in one script) and `touch_controls.tscn` (so its tunables show in the Inspector). ✅
2. `Level._ready()` adds the controls; dialogue box advances on a screen tap; project setting `aspect = expand`. ✅
3. Tests `test/test_touch_controls.gd`: every button's action exists; joystick presses/releases the right actions (both directions, up = interact, release on lift); hidden when paused, actions released; hidden without touch screen unless forced; dialogue advances on tap. ✅
4. Check in a mobile-sized browser ✅. Re-export and publish to `gh-pages` after merge (waits for the Human's OK).

## Rejected
- D-pad buttons (Human picked the joystick).
- Keeping black bars.

## Follow-ups (not in this change)
- Fullscreen / "add to home screen" (PWA) to hide the phone's address bar.
- A GitHub Action that exports and publishes on every push to `main`.
