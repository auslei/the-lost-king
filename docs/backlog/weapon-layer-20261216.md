From: docs/research/weapon-sprites-20261216.md

# Weapon layer: each weapon its own sprite on top of the knight

**Why:** switching weapons only changes a tint, so weapons feel the same.
**Blocked on:** the new knight art (the placeholder has the lance drawn in).

## Decided (2026-12-16)
- Separate weapon sprite, grouped by type: thrust (lance), swing (greatsword, scythe), quick (daggers).
- In hand for attacks, skill, block/parry; strapped on the back in every other animation.
- Art: generated with the weapon, split in cleanup (`docs/ops/sprite-prompts.md`).

## Code scope (when art arrives)
- `Body/Weapon` `AnimatedSprite2D` next to `Body/Sprite`; mirrors the knight's animation + frame.
- `Weapon.tres` gets `sprite_frames` (its layer) and `type` (thrust / swing / quick); the knight plays
  `attack_light_<type>` etc. when a type has its own attack set, else the thrust set.
- Hitbox as data on the weapon (`light_hitbox: Rect2`, active frames) instead of `reach` + fixed frames.
- Drop `Weapon.tint` once every weapon has a layer.
- Tests: weapon layer follows animation/frame; switching swaps the layer; per-type attack fallback.
