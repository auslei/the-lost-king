# Weapons: part of the hero sprite, or a separate sprite? And their hitboxes

Question (Human, 2026-12-16): weapons will change what the hero holds, so the hit
zones change too. Should a weapon be drawn into the hero, or be its own sprite?

## Today
- 4 weapons (`data/weapons/*.tres`): Lance, Greatsword, Twin Daggers, Hellfang Scythe.
- The hero sprite has the **lance drawn in**. Other weapons just tint the hero (`Weapon.tint`).
- One hitbox rectangle, stretched in code from the body to `Weapon.reach`
  (`player.gd`, `_equip()`). It is on during attack frames 1–2 (`attack.gd`).

## The three usual ways

| Way | How | Good | Bad |
|---|---|---|---|
| **A. Drawn in** | One full hero set per weapon | Best look, simplest code | Art = weapons × every animation (4 weapons × ~15 animations = 60 sheets). Every hero change redraws all of them |
| **B. Separate layer** | Hero drawn with empty hands + a weapon sprite on top, same canvas, same frame count | Add a weapon = draw only the weapon pixels; hero art shared | Artist must draw weapon frames for each animation it shows in; poses must suit every weapon |
| **C. Hand anchor** | Weapon is one image; each hero frame stores a hand point + angle, code places the weapon | Fewest weapon pixels | Lots of per-frame data; stiff look for swings; fiddly |

## Recommendation: B, grouped by weapon *type*

1. **Weapon types**, not single weapons, decide the hero's attack poses:
   *thrust* (lance, spear), *swing* (greatsword, scythe), *quick* (daggers).
   The hero gets one attack set per type, drawn with empty hands.
2. **Each weapon is its own layer**: an `AnimatedSprite2D` called `Weapon` next to the hero
   sprite under `Body`. It plays the same animation name on the same frame, drawn on the same
   64 × 64 canvas, so it lines up without any anchor data. A weapon `.tres` points to its own
   `SpriteFrames`. Idle/run can show the weapon on the back (one frame per type).
3. **Hitboxes are data on the weapon**: per attack (light, heavy, skill) a rectangle and the
   frames it is active on, e.g. `light_hitbox := Rect2(10, -40, 36, 26)`,
   `light_active_frames := Vector2i(1, 2)`. The attack state reads them instead of `reach`.
   A sweeping scythe can later have one rectangle per frame (`Array[Rect2]`).
4. **Upgrades / variants** (Lance +3, a red lance) are a recolour of the weapon layer only.

Why not A: 4 weapons already, more planned. Why not C: swings would look stiff, and it needs the most data.

Art cost with B: hero = ~15 animations + 3 attack sets (one per type);
each weapon = its frames for the animations where it is visible.

## When to do it
Only when our own hero art arrives: the placeholder hero has the lance drawn in, so it can't
be split. Until then keep the tint. The hitbox-as-data part (step 3) can be done any time
it's needed (e.g. a weapon that hits above the hero).

## Decision (Human, 2026-12-16)
- Way **B** (separate weapon layer), grouped by weapon type.
- Weapon is **in hand only for attacks, skill and block/parry**; **on the back** in every other animation (less art).
- Art is generated **with** the weapon, then split onto its own layer in cleanup (prompts: `docs/ops/sprite-prompts.md`).
- Code side scoped in `docs/backlog/weapon-layer-20261216.md`.
