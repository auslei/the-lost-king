# Enemies that parry, jump and throw, and gates you have to fight for

**Outcome (2026-12-25):** soldiers parry, leap and throw spears; three guarded gates.

From: play feedback after `docs/completed/hill-ladders-20261225.md` (this branch sits on top of it).

- **Motivation:** a knight who only runs and jumps gets past the first soldiers without a fight, and shield soldiers never punish careless hits.
- **Goal:** three places on the map can only be passed by beating their guards; soldiers parry, jump and throw.
- **Usability:** every new move has a visible warning and at least one answer. No gate ever traps the player.

Approved by the Human on 2026-12-25, with the test changes: tests that pin the soldiers' old behaviour, and which enemies stand where.
Next, as their own plans: the simpler phone buttons, then a loading picture for the web build in place of the Godot logo.

## Acceptance criteria
1. Shield soldier: the first light hit from the front is blocked and his shield flashes. Another light melee hit from the front within about 1 s is parried: no damage to him, the knight is stunned for a moment (no damage from the parry itself), and he strikes back. After a longer pause it is a plain block again.
2. A guard-breaking hit still breaks his guard, also while he is ready to parry. Hits from behind and during his own attack still land. Thrown weapons are blocked, never parried.
3. Soldiers and skeletons crouch briefly, then leap: up to a ledge the knight stands on (up to 64 px higher), over a small gap with ground beyond, and up in front of a knight who tries to jump over them. They never leap into a pit.
4. A spear thrower throws from a distance after a wind-up. The spear can be blocked, dodged and parried back, and breaks on walls. Up close he fights with the shield and spear like any soldier.
5. Three guard gates: before the chapel, on the hill's flat at y -736, and in the catacombs before the well and deep ladder. A knight who runs, jumps and rolls for as long as he likes stays on the near side while a guard lives.
6. A gate opens when all its guards are dead, and stays open after resting and reloading.
7. A gate opens for a knight who stands on its far side (an old save, or coming from the well).
8. Low barricades and about six more enemies at narrow spots; none within 160 px of a shrine, none that can hit a knight on a ladder who has no answer.
9. By hand: stills look right; it is hard but fair to play.

## Contract
- `Deserter`: `parry_memory := 1.0`, `parry_stun := 0.5`. The parry uses the knight's `Hurt` state with `{"from", "time"}`.
- `Enemy.leap_height := 0.0` (px, 0 = cannot leap; soldiers and skeletons 72). State `Leap`, with a crouch of at least 0.15 s.
- `scenes/enemies/spear_thrower.tscn` (the soldier, plus state `Throw`), `scenes/enemies/spear.tscn` (class `Spear`, like `Rock`: drawn in code).
- `scenes/world/guard_gate.gd`, class `GuardGate`: `gate_id`, `guards: Array[Enemy]`, `from_right` (the side you arrive from), saved as flag `gate:<gate_id>`; frees itself when it opens. If no guard exists any more it opens, so it can never lock for good. Taller than any jump, also from a ledge nearby.
- `scenes/world/barricade.gd`, class `Barricade`: low solid stakes you must jump (position = bottom-middle).
- Level nodes: `GuardGateChapel` (guards: `DeserterCaptain` and a spear thrower), `GuardGateHill` (`from_right`; a ram and a hurler), `GuardGateCatacombs` (a hound and two skeletons).

## Decisions
- A parry is earned by hitting a raised shield twice, not by chance, so a player can learn it.
- Rams and hurlers keep their own attacks and do not leap.
- No new art files: existing poses, the rest drawn in code.

## Deviations
- `GuardGateChapel` stands at x 2840: the flat only starts at x 2800.
- A soldier holds his guard for 0.5 s after a block; without it he attacks at once and a parry would hardly ever happen.
- Soldiers and skeletons also leap low walls, or the barricades would trap them.
- A guard who falls far below his gate counts as beaten.

## Result
Built 2026-12-25. Full suite 795 passed, 0 failed. Two review rounds: 2 findings, fixed; then none.
A scripted player with the starting Lance opened every gate in 3 of 3 runs, with his health refilled when low. Damage taken: chapel 16 to 36, hill 20 to 26, catacombs 98 to 116 (of 100 health).
To check by a person: how hard the fights feel, the catacombs gate above all.
