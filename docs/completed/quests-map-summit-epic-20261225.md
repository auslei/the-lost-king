# Epic: quests, map, summit boss and the gate

**Outcome (2026-12-25):** all four features shipped (quests, map, summit with the Horned Giant, the gate).

From: a direct request (2026-12-25). No backlog item covers it.

Status: approved 2026-12-25 (including the test updates listed under Assumptions and the US$3 art cap)

- **Motivation:** the world is now large and vertical, and players have no help knowing where they are, where to go, or why.
- **Goal:** at any time a player can open a map, see where they are and where the current quest leads, and every boss has a story reason to be fought.
- **Usability:** Tab / Select opens the map from anywhere. A gold `!` over a head means "this person has a quest for you".

**In scope:** five quests, quest log, `!` markers, map screen, one new boss with its arena, two new villagers, Garrick's gate scene.
**Out of scope:** a corner minimap, fast travel, stage 2, a quest for the Weaver house, new weapons.

## Features, in order

| # | Feature | Owns | Needs | Status |
|---|---------|------|-------|--------|
| 1 | `quests` | Quest data and progress, `!` over quest givers, "new quest" / "quest done" banner, quest log page, the quests for "Where am I?", the Bell Warden and the Hellcat | - | done |
| 2 | `map` | Map page, explored areas, quest goal marker, the new controls, touch button | 1 | done |
| 3 | `summit` | Ram-horned giant, summit arena, the block on the path, the husband and wife, their quest | 1, 2 | done |
| 4 | `gate` | Garrick stops you, the "Find the Lost King" quest, the gate's warning | 1, 2, 3 | done |

`summit` has sections: (a) arena, path block and shrine; (b) boss; (c) villagers and quest.

## The quests

| Quest | Given by | Goal on the map | Done when |
|-------|----------|-----------------|-----------|
| Where am I? | Starts by itself after the opening scene | Old Wanderer | You have talked to the Wanderer |
| Silence the Bell | Old Wanderer | Bell Warden's yard | The Bell Warden is beaten |
| The Beast Below | Elder Tobin | The deep hall | The Hellcat is beaten |
| The Stolen Wife | Corin, a new villager | The summit, then Corin | The giant is beaten and you have told Corin |
| Find the Lost King | Old Garrick | The Pilgrim Gate | Stays open: it leads into stage 2 |

## Acceptance criteria

### 1. quests
- A new game starts "Where am I?"; talking to the Wanderer completes it and gives "Silence the Bell".
- A gold `!` floats over anyone with a quest to give, and goes away once it is taken.
- Beating a boss completes its quest. If the boss was beaten before the quest was given, the giver thanks you and the quest is recorded as done; it never gets stuck.
- The quest log lists active quests with their next step, then finished ones. Choosing an active quest makes it the one the map points to.
- Progress survives death, resting and quitting. Saves from before this change load with nothing lost, and quests already met show as done.

### 2. map
- Tab / pad Select opens the map and pauses the game; the same button or Esc / B closes it. Phones get a MAP button.
- It is drawn from the level's real ground, opens centred on the knight, and scrolls with the arrows / stick.
- Places not yet visited are dark. Visited places stay visible after quitting.
- It shows the knight, visited shrines, and `!` at the followed quest's goal, even in a dark area. If the goal is outside the view, an arrow at the edge points to it.
- Q / pad LB switches between the map and the quest log.
- Weapon switching moves from pad Select to right-stick click (Q on the keyboard is unchanged). The title screen's control list matches.
- The map does not open during dialogue, menus or death.

### 3. summit
- Before Corin's quest is taken, a rockfall blocks the path just below the summit, and the knight says that somebody in town may know more. The rest of the mountain stays open.
- Taking the quest clears the rockfall for good.
- The giant is a full boss: asleep until you pass the fog gate, both sides locked, two phases, health bar, boss music, beaten only once.
- His moves: a horn charge (hits the wall and is stunned), a ground slam, and thrown boulders. Phase 2 is faster and adds falling rocks.
- The wife is seen held at the summit. Once he is beaten she can be talked to; afterwards she stands beside Corin in town.
- Telling Corin completes the quest and pays 500 Ashes and 2 rare shards, once.
- The peak chest is still there, behind the boss.
- A new shrine below the rockfall keeps the walk back to the fight short.

### 4. gate
- The first time you come near the gate, Garrick stops you and asks you to find the Lost King. This gives the quest.
- The gate cannot be used before that talk, whichever way you reach it.
- After it, the gate asks its usual question and names any unfinished quests. You can still go through.

## Shared shapes

- `data/quests/*.tres`: a `Quest` resource with `id`, title, giver, steps (text + goal marker name), and the boss or flag that finishes each step.
- Progress uses the existing saved `flags` (`quest:<id>`, `quest:<id>:done`) plus `defeated_bosses`, so there is one source of truth and old saves work.
- `GameState` also saves the followed quest and explored cells per level.
- Goals are `Marker2D`s under the level's `Markers`.
- New boss id: `horned_giant`.

Fixed names (the anchors use them):

- Quest ids: `where_am_i`, `silence_the_bell`, `beast_below`, `stolen_wife`, `find_the_king`.
- `scripts/quests.gd` (`class_name Quests`, static): `state(id)` returns `"unknown"`, `"active"` or `"done"`; `give(id)`, `follow(id)`, `followed()`, `active()`, `finished()`, `step_text(id)`, `goal_marker(id)`.
- Every quest giver `Npc` has a child `QuestMark`, visible while a quest waits.
- `GameState.followed_quest` (String) and `GameState.explored` (Dictionary), both saved.
- Input action `open_map`. The screen (`scenes/ui/map_screen.gd`) is in group `map_screen`, with `is_seen(world_position)`, `goal_position()` (`Vector2.INF` = none), `showing_log()`, `close()`.
- Cemetery nodes: `Corin`, `SummitSeal`, `SummitFogGate`, `HornedGiant`, `ElsbethSummit`, `Elsbeth` (in town), `GarrickStop`, `SummitShrine`; markers `SummitPath` (just below the rockfall) and `SummitArena`.
- `Portal.enter()` returns null while the gate may not be used.

## Anchors

| Test file | Fixes | Needs | Status |
|-----------|-------|-------|--------|
| `test/test_epic_quests.gd` | New game to Bell Warden quest line; old save loads; boss beaten early | 1 | passing |
| `test/test_epic_map.gd` | Open, close, explored areas saved, goal marker follows the quest | 1, 2 | passing |
| `test/test_epic_summit.gd` | Blocked, quest, open, beaten, told Corin, paid once | 1, 2, 3 | passing |
| `test/test_epic_gate.gd` | Gate refuses, Garrick's talk, gate opens with warning | 1, 2, 3, 4 | passing |

## Decisions

- One Epic; real terrain map; ram-horned giant; Garrick lets you pass after talking (all chosen in the pre-flight).
- Garrick is reused at the gate rather than adding a new villager.
- Rejected: rooms-and-lines map, map and log on one screen, crow queen, deserter captain, gate locked behind bosses.

## Assumptions

- "Tell him about the hilltop" means the villager tells the knight.
- Only the summit is locked, because the mountain sits beside the start and is used early.
- The flat summit is only about 350 px wide, too small for a charging boss. It is widened to the west to at least 600 px.
- The elite rock-thrower on the summit moves down the slope to make room.
- Existing tests that pin the old Select button, the open summit, Garrick's talk or the open gate are updated to the new behaviour. No other test is weakened.
- Names: Corin (husband), Elsbeth (wife), the Horned Giant.
- New art (the giant, Corin, Elsbeth) uses the project's image generation tools, with a spending cap of US$3. If the cap is reached, the feature is parked.
- Existing boss music and recorded sounds are reused.

## Decision log

- Test runner: the suite can run in parallel parts, each with its own save file (`tools/test_parallel.sh`), which takes about 15 s instead of 38 s.
- The quest log is built as its own page (`scenes/ui/quest_log.gd`) in feature 1; the button that opens it arrives with the map in feature 2.
- `Npc.quest` names the quest a person offers. It is set on the Cemetery's people only, so the Arena's Wanderer offers nothing.
- Banners that come together (a weapon found and a quest done) stack on two lines, so neither is lost.
- Extra markers: `Wanderer`, `WardenYard`, `HellcatHall`; features 3 and 4 add `Corin` and `PilgrimGate`. The flag `told_corin` finishes the last step of The Stolen Wife.
- Switching between map and log is its own input action, `map_page` (Q / pad LB), and the page names at the top can be tapped on phones.
- A place counts as explored when the knight has been within about a screen of it; walking on the surface does not reveal the caves below.
- Secret rooms look like solid rock on the map until opened.
- New places are saved within 10 seconds, when the map closes, and when the game is closed or left. Nothing is saved this way during the opening scene, or it would never play again.
- The Horned Giant is drawn in three sheets; his states are `Stalk`, `Charge`, `Slam`, `Throw`, `Rockfall`, `Stagger`, `Roar`.
- Elsbeth stays at the summit until Corin has been told; then she is home.
- Art spent so far: US$0.26 of the US$3 cap (six pictures; the giant's charge was drawn twice).
- The summit's flat floor is 672 px wide; the map grew 20 tiles to the west. `test_highland_scenery.gd` pins the number of ground tiles, so its numbers were updated for this change (its other checks are unchanged).
- Corin's brothers clear the rocks once you take the quest, which explains why the way opens.
- A stunned giant takes 1.5 times damage instead of the usual 3, because he can be stunned just by dodging him into a wall.
- After Corin is told, the screen fades and Elsbeth is beside him.
- Garrick wears a `!` like any quest giver. Trying the gate before his talk makes him speak.

## Checked by hand at the end

Still to be checked by a person (stills looked right at 480x270):

- Map readability on desktop and phone sizes; the look of the giant, the villagers and the `!`; how hard the boss fight feels.
