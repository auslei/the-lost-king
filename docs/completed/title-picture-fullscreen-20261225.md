# Our own loading picture and icon, and full screen on the web

**Outcome (2026-12-25):** own loading picture and icon, full screen on the web. Real phone still to be tried.

From: docs/backlog/phone-fullscreen-pwa-20261216.md and requests on 2026-12-25.

- **Motivation:** the web page still loads with the Godot logo, and browser bars take space on a phone.
- **Goal:** no Godot logo anywhere a player looks; the game can fill the screen wherever the browser allows it.
- **Usability:** computer and Android: a "Full screen" button in the title menu. iPhone browsers don't let a page do that, so there the title screen says to use Share > Add to Home Screen, which opens the game without bars.

Go-ahead given by the Human on 2026-12-25. Publishing and tagging need their own yes.

## Acceptance criteria
1. The loading picture is the game's own (knight, castle, title), and so is the icon in the browser tab, on the home screen and on the game window.
2. The title menu has a "Full screen" button where the device can do it. It reads "Leave full screen" while on, also after leaving with Esc.
3. Where it can't (iPhone in the browser), there is a one-line tip instead. Opened from the home screen, there is neither.
4. The web build can be installed: full screen, sideways, with our icons. No threads and no page reload trick.
5. Players always get the newest version: the browser keeps no copy of its own, and nothing reloads a game being played.
6. By hand: checked in a real browser on a computer; on a phone still to be tried by a person.

## Decisions
- Pictures are made from the game's own art (`assets/ui/`), no new image costs.
- The tip and button are chosen by one plain function (`TitleScreen.full_screen_offer`), so it can be tested without a browser.

## Deviations
- The potions and weapon hide on phones while people talk: at their new size they ran into the talk box.
- The opening scene asked for a kneeling pose the redrawn knight doesn't have (one error per frame, nothing to see). The request is gone; a test checks every pose a scene uses.
- The menu's rows are closer together, so four fit above the controls. The "does it fit" tests now use a 480 x 270 screen (without a window they got a square one).
- Criterion 5 first said "a cached copy updates itself". The review showed how Godot's service worker can leave players on old files, reload another tab in mid-game, or lose an offline copy on a weak connection. Offline play was never asked for, so `tools/build_web.sh` takes the worker out.
- From the same review: the tip says the home-screen copy has its own save; F11 no longer hides the button; old Safari gets the tip; a refused request (controller button in a browser) says what works.

## Result
Full suite: 846 passed, 0 failed. Criteria 1-5 are tested, and tried in a desktop browser, also with a phone's screen shape and touch: loading picture, icon, full screen on and off, the tip, a new game, an attack by tapping. Not tried: a real phone, and Add to Home Screen on an iPhone.

Two review rounds. The second found two small points (a false "Use Enter or click" on a slow computer, old publishing notes); both are fixed, but not reviewed again (two-round limit).
