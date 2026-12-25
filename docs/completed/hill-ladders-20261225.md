# The hill: ladders and ledges instead of steep slopes

**Outcome (2026-12-25):** the hill is flat steps with ladders, low slopes only.

From: play feedback on `docs/completed/quests-map-summit-epic-20261225.md` (built on its branch, not yet in `main`).

- **Motivation:** the hill's four long slopes (27° and 45°) look and feel too steep.
- **Goal:** the hill is climbed by walking, ladders and ledges; no hill slope is steeper than about 14°.
- **Usability:** walk a flat step, take the ladder up the cliff, fight on level ground, repeat. Ledges are a faster or hidden way up for a player who likes to jump.

Approved by the Human on 2026-12-25: layout C (big flat steps, a ladder on every cliff, ledges as extras), the 14° limit, and changing the existing tests that pin the hill's exact tiles or walk up its old slopes.

## Acceptance criteria
1. No ground tile on the hill (x < 0, y <= 0) has a surface steeper than 14.1°.
2. From the village to the summit and back down using only walking and ladders (the main route needs no jump).
3. At least 4 ledges on the open hillside that are not ladder tops; each is reached by a jump from the ground or from another ledge.
4. The rockfall still bars the summit until its quest is given, also for a knight who jumps.
5. The caves, chests, shrines, summit arena and giant are still there and reachable. Hill shrines keep their ids, so a save made there still starts there.
6. Rams and hurlers stand on the hill's flat steps.
7. The map screen shows the new shape (it draws the real tiles).
8. By hand: it looks right in stills (grass joins on the new ramps, no floating props).

## The shape (contract)
- Flats that keep their height: foot 0, first terrace -320 (`MountainShrine`, first cave), -576 (cliff ladder), -896 (second cave), -1216 (`SummitShrine`), summit -1376. New flats go between them. Caves, `CliffLadder` and `CaveLadder` stay.
- Every step up is a cliff (solid, vertical) with a ladder whose top is a one-way platform, or a low ramp. A cliff over 64 px always has a ladder.
- New tiles, 1 px up for every 4 along: sheet columns 24 to 27, `\` (high to low); row 4 the slope, row 3 the blades above, row 5 the roots below, like the old ones. Drawn by `tools/scenery.gd`. The old slope tiles stay in the sheet.
- `Markers/SlopeFoot` and `SlopeTop` sit on a low ramp that climbs more than 60 px. `Markers/SummitPath` is on the summit's level, just east of the rockfall.
- `HillRoute` (Node2D, child of the level) holds Marker2Ds in walking order, from the foothill to just before the summit's fog gate. Two neighbours are either a walk apart, or straight above each other on a ladder.

## Sections
One section: tiles, ground, pieces, monsters, decor, unit tests.

## Decisions
- Ramps of 14° need new tiles; the existing gentle tiles are 27° and still look steep on screen.
- The rockfall moves up onto the summit's level: on a ladder it could be climbed round.

## Rejected
- Big steps with ladders only (plainer); floating ledges only (a missed jump costs too much height).

## Deviations
- Only the `\` ramp tiles are made. The hill climbs west only, so `/` ones would be unused, and one of their cells, (20,5), already holds the village's timber plank.
- `test/test_cemetery.gd` counts the level's ladders: 7 became 14. Not in the approved list of test changes, but it follows from the layout.
- `CliffLadder` moved 16 px east: the old one stood half inside the cliff and could not be climbed.
- `SummitShrine` moved 64 px east (same id), clear of the ladders on both sides.
- Added after review: rams leave a knight on a ladder alone and stay off ladder tops; Ashes from an older save are moved onto the new ground.

## Result
Built 2026-12-25. Full suite 749 passed, 0 failed. Criteria 1 to 7 are covered by `test/test_hill.gd`, `test/test_hill_unit.gd` and the older level tests; criterion 8 was checked in stills. Two review rounds: 2 findings, then 3, all fixed. The fixes for the last 3 have tests but were not reviewed again (two-round limit).

To check by a person: how the climb feels, and whether the flat at y -736 is too bare.
