# Ground drops (Ashes and shards)

From: Human request, 2026-12-15 ("ashes and shards should be drops on the ground and picked up").

## Decisions
- Enemy kills drop pickups instead of paying straight into the wallet: Ashes (orange ember), shard (blue), rare shard (purple). Walk into one to collect. Collecting saves.
- Drops fall from where the enemy died to the floor below (a ray on the world layer).
- No floor below (enemy died in a pit): the reward goes straight to the player, as before.
- Drops are not saved: leaving, dying or reloading loses uncollected ones.
- Boss rewards (Ashes, rare shards, weapon) are still paid at once: the boss is saved as beaten on the kill and never returns, so unsaved drops could be lost forever (code-review finding).
- A sideways spread that would push a drop into a wall drops it under the body instead.
- The death pile (AshPile) already works this way. Unchanged.
- Art: drawn in code like AshPile (the art pack has no item sprites).

## Sections
1. `scenes/world/pickup.gd` (`Pickup.spawn(level, pos, kind, amount)`); Enemy/Boss rewards use it. Tests updated + new pickup tests. — DONE: 221 tests green, code-review findings fixed (boss pays at once, wall check, world coordinates, comments, `drop_spread` export). Human play-test pending.
