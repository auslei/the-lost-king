From: docs/backlog/hidden-rooms-sealed-20261223.md (the Human's request on 2026-12-23).
Builds on `feature/stage-end` (itself on `feature/vertical-world`; neither merged when this started).

# Hidden rooms look like solid ground until opened

## What the Human asked for

- A hidden room is closed by a wall with only a slight visual hint.
- Until it is opened, the room is not shown: the spot looks like solid ground.

## Decisions and assumptions

- The three secret rooms of the Cemetery (grave alcove, hill crypt, village attic) each get a **cover**: a new world piece `SecretCover` (`scenes/world/secret_cover.gd`, script only, position = top-left, `size` in px). It draws rock with the ground material, the same way the secret wall does, over the room and everything in it (dark back wall, treasure, ladder).
- The cover lifts (short fade) when its `wall` breaks. A room whose wall was broken on an earlier visit has no cover.
- The hill crypt can also be entered from below (its ladder from the catacombs). So a cover also lifts when the knight steps inside it. That is not saved: it comes back on reload until the wall is broken.
- The hint stays the wall's faint crack. It is made a little fainter, since the dark room no longer gives the secret away and the crack is now the only sign.
- The cover is only a picture: no collision. The wall still does the blocking.

## Contracts

- `BreakableWall` gets `signal broken`.
- `SecretCover`: `@export var wall: BreakableWall`, `@export var size: Vector2`, `@export var fade_time`; `reveal()`.
- Cemetery nodes: `CoverGraveAlcove`, `CoverHillCrypt`, `CoverVillageAttic`.
- `SecretCover` is in `Level._is_scenery` and comes after the room's contents in the tree, so it draws over them.

## Acceptance criteria

1. Each of the three secret rooms has a cover that hides the whole room behind its wall: its treasure lies inside the cover's box, and the cover is drawn over it.
2. Breaking the wall removes the cover.
3. On a later visit (wall already broken) there is no cover.
4. Stepping into a covered room (the crypt, from its ladder) removes the cover.
5. By eye: before opening, each spot looks like plain rock with a faint crack; after, the room shows as before.

## Status

Done 2026-12-23. Outcome: three `SecretCover`s in the Cemetery; each secret room looks like plain rock until its wall breaks or the knight steps in. 602 tests green. One review round (8 findings, all fixed).

## Deviations

- Review round 1: a treasure is drawn by a pickup that sits in front of everything, so the cover now hides the pickups in its box until it lifts (criterion 1 and its test now check the pickup, not the empty Treasure node).
- Each cover is one tile wider and taller than its room, to hide the far wall's edge line and the grass on the room's floor.
- The cover lifts when any part of the knight is inside, not only the feet.
- A cover asks the save whether its wall was broken (not only whether the wall node is gone), warns if it has no wall, and is see-through in the editor without changing a saved value.
- `BreakableWall.broken` is sent after the wall's flag is saved.
