# Simpler phone controls: ten buttons become four

**Outcome (2026-12-25):** four phone buttons; the rest by tapping. Comfort on a real phone still to be tried.

From: a request on 2026-12-25 ("there are too many buttons").

- **Motivation:** ten look-alike buttons with letter codes are hard to learn and hard to hit.
- **Goal:** four buttons are always under the right thumb; a fifth shows only while it can be used; the rest is done by tapping things already on the screen.
- **Usability:** left thumb steers as before. Right thumb: attack, jump, dodge, block. No swipe gestures, no automatic fighting.

Approved by the Human on 2026-12-25, with changing the tests that pin today's phone buttons.

## Acceptance criteria
1. Always shown on a touch screen: attack (the biggest), jump, dodge, block, and a small map icon at the top right. Nothing else in the button area.
2. Attack: a tap is a light attack; holding it for `hold_time` (0.15 s) is one heavy attack, which starts while the thumb is still down.
3. The skill button is there only while there is enough Focus for the weapon's skill, and never moves another button.
4. Tapping the red or blue potion on the screen drinks that kind; tapping the weapon picture switches weapon. The tap areas are at least 28 px wide and high and don't overlap.
5. Tapping a "Talk" / "Rest" style prompt does the same as pushing the stick up, which still works.
6. Pictures instead of letter codes. The four main buttons are bigger than before (radius over 19 px) and fit on a 480 x 270 screen without overlapping each other, the money or the potions.
7. Keyboard, controller and the computer's screen layout do not change.
8. By hand, on a real phone: comfortable, and light attacks do not feel late.

## Contract
- `TouchControls.button_centre(button_name) -> Vector2` and `button_radius(button_name) -> float` (screen px). Names: `attack`, `jump`, `dodge`, `block`, `weapon_skill`, `open_map`. `TouchControls.is_button_shown(button_name) -> bool`.
- `@export var hold_time := 0.15`.
- `Hud.tap_area(what) -> Rect2` (screen px) for `"weapon"`, `"health"`, `"mana"`; empty when there is no touch screen.
- Potions and weapon go through the same input actions as before (`drink`, `switch_weapon`), so the player's states do not change. Picking a potion sets `GameState.selected_potion`.
- If a light attack feels late on a real phone, the fallback is a small separate heavy button.

## Deviations
- Buttons and stick hide during cutscenes and dialogue, or the tap that closes the last line would also attack or jump.
- Prompts are one word on phones ("Rest"), on a small backing.
- One check outside the listed test files changed: `test/test_chest.gd` pinned the old phone wording.

## Result
Criteria 1-7 are covered by `test/test_phone_buttons.gd` and `test/test_phone_buttons_unit.gd`. Full suite: 836 passed, 0 failed. Criterion 8 (comfort and speed on a real phone) is still to be tried by a person.

The first review found four problems, each shown by a failing test and then fixed: a hold was cut short by the freeze of a landed hit; a prompt couldn't be tapped while the stick was pushed up; a touch cancelled by the phone still attacked; a thumb left on the stick stopped steering after a conversation.

The second review (of those fixes only) found one more: a thumb that moved while the map was open made the knight walk the old way afterwards. The stick now waits for the thumb's next movement. That last fix was tested but not reviewed again (two-round limit).
