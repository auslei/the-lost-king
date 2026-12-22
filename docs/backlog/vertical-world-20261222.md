# Vertical world — up the mountain, down into the dungeon

Asked by the Human on 2026-12-22, during the highland scenery feature. Parked until that merges.

## The ask (the Human's words, tidied)

Make the level bigger by adding more dimensions:

- **Up:** climb to high places. A mountain you walk up (hills and slopes, not only platforms),
  with new areas such as caves and new monsters.
- **Down:** underground areas, deep, with dungeon bosses and better loot.
- **Chests:** they give weapons, Ashes, gems and so on.

## Why

The first stage is one flat strip. Height and depth give exploring a point, and loot gives a reason to go.

## Notes for planning

- Probably several features, in this order: (1) slopes and a climbable mountain area,
  (2) chests with mixed loot, (3) a cave or dungeon area with its own look, (4) new monsters, (5) a dungeon boss.
- Today the ground is square tiles only: slopes need new tile shapes and a check of player and enemy movement on them.
- `Treasure` (`scenes/world/`) already gives a weapon once. Chests can grow from it.
- The highland ground shader fills rock by level position, so tall cliffs and caves get their look for free
  (`scenes/fx/ground.gdshader`, `scenes/fx/cave.gdshader`).
- Camera limits and pit death come from the ground tiles (`Level`): deep areas need a look at both.
- Open questions for the Human: one big connected map or separate levels joined by doors? How many new
  monsters and bosses in the first step? What does "better loot" mean (new weapons, upgrade gems, more Ashes)?
