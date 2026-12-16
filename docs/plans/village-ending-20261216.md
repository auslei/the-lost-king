From: Human request, 2026-12-16. Builds on docs/plans/m9-cemetery-level-20261215.md (one long map per area).

# Bigger map: more mobs, a village after the Hellcat, a hidden door, "To be continued"

## Motivation / goal / usability
- **Motivation:** the game is short and ends right after the boss. The Human wants a fuller first chapter to share with friends.
- **Goal (done when):**
  - Between the start and the Hellcat there are **2–3 new kinds of mob**, not just skeletons and ghosts.
  - After the Hellcat, the road leads into a **small village** (houses, props) with **2–3 NPCs** to talk to.
  - One NPC hints at a way in "from above". A **ladder** (climb up and down) leads to an upper-floor **hidden door**.
  - Entering the door shows a **"To be continued" screen**. That is the end of the game; from there you go back to the title.
- **Usability:** same controls as now (keyboard, pad, touch). Climbing: Up / Down (stick up/down) on a ladder. Entering the door: interact.

## Decisions (Human, 2026-12-16)
| Topic | Decision |
|---|---|
| Village map | Same long Cemetery map, extended right past the boss yard. No map travel / loading |
| Hidden door | Ladder up to an upper floor/roof + NPC hint. Enter with interact |
| Art | Human downloads CC0 packs by ansimuz: **Gothicvania Town** (houses, props, 4 townsfolk) and **Gothicvania Patreon's Collection** (Fire Skull, Flying Demon, Dark Ghost, …) |

## Assumptions (defaults; say if wrong)
- The village has a shrine at its entrance (so dying there doesn't send you back before the boss).
- The ending screen: "To be continued…" fades in, then any button returns to the title. The save stays (Continue puts you at the village shrine).
- The old "the road continues…" end trigger after the boss goes away (the village replaces it).
- Ladders are a new reusable `Ladder` node (an Area2D you place and size); climbing is a new player state `Climb`. Jump lets go of the ladder. No attacking while climbing.
- If the Town pack has no ladder art, a simple 16 px ladder tile is drawn to match.
- New mobs reuse the existing `Enemy` base and states where possible; each new kind gets its own scene in `scenes/enemies/`.

## Sections (to be detailed after the sprites are in)
1. **Import art** — unzip into `assets/sprites/<pack>/`, rows in `docs/ops/credits.md`, update `docs/ops/art-spec.md` "Have" table.
2. **New mobs** (2–3) — scenes + any new states; tests per mob (attacks hurt, can be killed, drops).
3. **Ladder + Climb state** — tests: grab with Up/Down, climb both ways, jump off, top/bottom exit, can't grab mid-roll.
4. **Village + ending** — extend `cemetery.tscn` (load/edit/re-pack, never rebuild): road, houses, NPCs + dialogue in `story_text.gd`, shrine, ladder, hidden door → `EndScreen` (to be continued → title). Tests: NPC lines, door only reachable via ladder, end screen shows and returns to title.
5. **Place mobs** in the Cemetery sections between start and boss; check every enemy stands on ground (existing test pattern).
6. Full suite, `/code-review`, `--write-movie` run-through, Human play-test.

## Status
- [ ] 0 — Waiting for the Human to download the two packs.
