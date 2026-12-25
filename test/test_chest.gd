extends TestCase
## Chests (scenes/world/chest.gd) in the real Arena: open on interact only, pay their
## contents once as ground pickups, and stay open after a reload.

const ARENA := "res://scenes/levels/arena.tscn"
const CHEST := "res://scenes/world/chest.tscn"
const SWORD := "res://data/weapons/greatsword.tres"
const AT := Vector2(-340, 0)  # on the Arena floor, clear of the shrine and dummies
const FULL := {"once_id": "test_chest", "ashes": 150, "shards": 2, "rare_shards": 1, "red_sapphires": 1, "blue_sapphires": 2}

var arena: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")  # these tests aren't about the intro
	arena = load(ARENA).instantiate()
	arena.get_node("AttackingDummy").free()  # it would hit the knight standing at the chest
	tree.root.add_child(arena)
	await step(3)


func after_each() -> void:
	Input.action_release("interact")
	Input.action_release("dodge")
	if is_instance_valid(arena):
		arena.queue_free()
	await step(1)


## A chest on the Arena floor with these exported values (set before it enters the tree).
func _chest(values: Dictionary, parent: Node = arena) -> Chest:
	var chest: Chest = load(CHEST).instantiate()
	for key in values:
		chest.set(key, values[key])
	chest.position = AT
	parent.add_child(chest)
	return chest


func _stand_at_chest() -> void:
	arena.player.global_position = AT
	await step(5)


func _press_interact() -> void:
	Input.action_press("interact")
	await step(3)
	Input.action_release("interact")
	await step(2)


## Everything you own that a chest can pay, as one comparable list.
func _wallet() -> Array:
	return [GameState.ashes, GameState.shards, GameState.rare_shards, GameState.sapphires.health, GameState.sapphires.mana]


func test_walking_up_does_not_open_it() -> void:
	var chest := _chest(FULL)
	var prompt: Label = chest.get_node("Prompt")
	await step(3)
	assert_true(not prompt.visible, "far away: no prompt")
	await _stand_at_chest()
	await step(30)
	assert_true(not chest.opened, "still closed")
	assert_true(prompt.visible, "standing at it: prompt shown")
	assert_true(_wallet() == [0, 0, 0, 0, 0] and drops(arena).ashes == 0, "nothing paid, nothing on the floor")
	assert_true(not GameState.has_flag("chest:test_chest"), "not remembered as opened")


func test_interact_out_of_reach_does_nothing() -> void:
	var chest := _chest(FULL)
	arena.player.global_position = AT + Vector2(80, 0)
	await step(5)
	await _press_interact()
	assert_true(not chest.opened, "too far: stays closed")


func test_interact_opens_it_and_pays_each_thing_once() -> void:
	var values := FULL.duplicate()
	values["weapon"] = load(SWORD)
	var chest := _chest(values)
	await _stand_at_chest()
	await _press_interact()
	assert_true(chest.opened, "interact opens it")
	assert_true(not chest.get_node("Prompt").visible, "an open chest has no prompt")
	assert_true(GameState.has_flag("chest:test_chest"), "remembered at once")
	assert_true(FileAccess.file_exists(GameState.save_path), "and saved")
	await step(60)  # the loot falls; the knight standing there picks up what lands on him
	assert_true(SWORD in GameState.found_weapons, "the greatsword is handed over")
	collect_drops(arena)
	await step(2)
	assert_true(_wallet() == [150, 2, 1, 1, 2], "150 Ashes, 2 shards, 1 rare shard, 1 red and 2 blue sapphires (%s)" % [_wallet()])
	chest.open()
	await step(30)
	collect_drops(arena)
	assert_true(_wallet() == [150, 2, 1, 1, 2], "opening again pays nothing (%s)" % [_wallet()])


func test_loot_spills_as_separate_pickups() -> void:
	var chest := _chest({"once_id": "test_chest", "ashes": 40, "rare_shards": 3})
	await step(3)
	chest.open()
	var on_floor := _pickups(arena)
	assert_true(on_floor.size() == 2, "one pickup per thing inside, none for the zeros (%d)" % on_floor.size())
	assert_true(drops(arena) == {"ashes": 40, "shard": 0, "rare_shard": 3, "red_sapphire": 0, "blue_sapphire": 0}, "with the listed amounts (%s)" % [drops(arena)])
	assert_true(on_floor.size() == 2 and on_floor[0].global_position.x < AT.x and on_floor[1].global_position.x > AT.x, "spread to both sides")
	assert_true(_wallet() == [0, 0, 0, 0, 0], "nothing is paid until you pick it up")


func test_no_floor_below_pays_at_once() -> void:
	var chest := _chest({"once_id": "test_chest", "ashes": 40, "weapon": load(SWORD)})
	chest.position = Vector2(-340, 2000)  # far under the Arena: nothing to land on
	await step(3)
	chest.open()
	assert_true(_pickups(arena).is_empty(), "no pickups")
	assert_true(GameState.ashes == 40 and SWORD in GameState.found_weapons, "Ashes and weapon handed over directly")


func test_stays_open_after_a_reload() -> void:
	var chest := _chest(FULL)
	await step(3)
	chest.open()
	collect_drops(arena)
	chest.free()
	var again := _chest(FULL)
	await step(5)
	assert_true(again.opened, "a chest with the same once_id is already open")
	again.open()
	await _stand_at_chest()
	await _press_interact()
	await step(30)
	collect_drops(arena)
	assert_true(_wallet() == [150, 2, 1, 1, 2], "and pays nothing more (%s)" % [_wallet()])
	var other := _chest({"once_id": "another_chest", "ashes": 5})
	assert_true(not other.opened, "a different chest is still closed")


func test_no_opening_mid_roll() -> void:
	var chest := _chest(FULL)
	await _stand_at_chest()
	Input.action_press("dodge")
	await step(4)
	assert_true(arena.player.machine.is_in(&"Roll"), "rolling (%s)" % arena.player.machine.current.name)
	Input.action_press("interact")
	await step(3)
	assert_true(not chest.opened, "busy hands: stays closed")


func test_empty_once_id_removes_it() -> void:
	# (The chest also reports this with push_error, so an "ERROR: Chest ... has no once_id" line is expected.)
	var chest: Chest = load(CHEST).instantiate()
	chest.ashes = 10
	chest.position = AT
	assert_true(chest.once_id == "", "no id by default")
	arena.add_child(chest)
	await step(2)
	assert_true(not is_instance_valid(chest), "removed")
	assert_true(drops(arena).ashes == 0 and GameState.ashes == 0, "and pays nothing")


func test_owned_weapon_is_not_handed_out_again() -> void:
	GameState.find_weapon(SWORD)
	var chest := _chest({"once_id": "test_chest", "ashes": 10, "weapon": load(SWORD)})
	await step(3)
	chest.open()
	assert_true(chest.opened, "it still opens")
	var on_floor := _pickups(arena)
	assert_true(on_floor.size() == 1 and on_floor[0].weapon == null, "only the Ashes come out")
	assert_true(GameState.found_weapons.count(SWORD) == 1, "the sword is carried once")


func test_sits_behind_the_fog_with_a_readable_prompt() -> void:
	# The level sorts scenery in its _ready, so the chest must be there before the level loads.
	var level: Level = load(ARENA).instantiate()
	var chest := _chest({"once_id": "test_chest"}, level)
	tree.root.add_child(level)
	await step(3)
	var fog: Node2D = null
	for child in level.get_children():
		if child is Fog:
			fog = child
	assert_true(fog != null and chest.z_index < fog.z_index, "the chest is behind the ground fog")
	var prompt: Label = chest.get_node("Prompt")
	assert_true(not prompt.z_as_relative and prompt.z_index > fog.z_index, "its prompt is in front of the fog")
	level.queue_free()


func test_prompt_uses_touch_words_on_phones() -> void:
	TouchControls.force_touch = true
	var chest := _chest({"once_id": "test_chest"})
	TouchControls.force_touch = false
	assert_true(chest.get_node("Prompt").text == "Open", "phone wording (%s)" % chest.get_node("Prompt").text)
	assert_true(chest.get_node("Prompt").is_in_group(TouchControls.PROMPTS), "and it can be tapped")
