# Solid enemies (no rolling or walking past)

From: Human request, 2026-12-15 ("make sure the player cannot roll (easily) past monsters, otherwise they can skip levels").

## Finding
Player and enemy bodies never collided: you could walk, not just roll, through any enemy. Rolling only made it safe (i-frames).

## Decisions
- Enemies are solid by default (`Enemy.solid`): player and enemy block each other. To pass: kill it or jump over (jump 72 px > skeleton 38 px).
- Not solid: Ghost (flies), Hellcat (its charge is meant to be rolled through; the road only opens after it dies anyway), buried skeletons until they rise, dying enemies.
- No standing on heads: either side slides off (`Enemy.slide_off_heads`), toward the open side if a wall is near.
- A skeleton rising under the player waits for them to step out before turning solid.

## Sections
1. Enemy/Player/scene changes + tests. — DONE: 229 tests green; code-review findings fixed (rise overlap, wall-side head, enemy on player's head, no slide while dead/scripted, real Hellcat check). Human play-test pending.
