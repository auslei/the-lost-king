# Boss bar goes off-centre when the screen is resized

**Why:** found in code review 2026-12-22 (was already there). `Hud._ready` works out
`boss_box.position.x` once from the screen width, so turning a phone or resizing the web
window before a boss wakes leaves the boss name and bar to one side.

**Fix:** anchor `BossBox` to the screen centre (anchors 0.5, offsets -240 / +240), like the
weapon banner. Small; fold it into the HUD work of the art direction feature.
