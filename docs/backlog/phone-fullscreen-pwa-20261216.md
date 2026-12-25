# Phone full screen: turn the web build into an installable web app (PWA)

**Why (Human, 2026-12-16):** the game opens on a phone, but browser bars stay; they want full screen.
**Go-ahead:** given 2026-12-25 ("also enable full screen"). Build after `docs/plans/enemies-gates-20261225.md` and the simpler phone buttons.
**Built together with:** a loading picture (made from the game's own art) in place of the Godot logo, asked for the same day.
**Also in scope now:** a "Full screen" button on the title screen, for computers and Android (below it was optional). Hidden where the browser can't do it.
Publishing to GitHub Pages and tagging a release still need their own yes.

## Plan
1. `export_presets.cfg` (Web preset): `progressive_web_app/enabled=true`, `display=0` (fullscreen),
   `orientation=1` (landscape). Keep threads off (no cross-origin isolation needed).
2. Icons 144, 180 and 512 px from the game icon → set `progressive_web_app/icon_*`.
3. Export, test on desktop, publish with `tools/publish_web.sh`, then tag v0.1.1 + release notes.

## Notes
- The player opens it via **Add to Home Screen** (iPhone Safari: Share menu; Android Chrome: ⋮ menu),
  then it launches without browser bars.
- Trade-off: the installed app caches the game, so after an update players may need to close and
  reopen it once. Say so in the release notes.
- Optional, Android only: an in-game "Full screen" button (`DisplayServer.window_set_mode`, needs a tap).
  iPhone Safari doesn't allow full screen for pages, so the PWA is the main fix.
