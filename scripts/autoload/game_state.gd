extends Node
## GameState: everything about YOUR progress that must survive a scene reload
## (dying, resting) and quitting the game. It's an "autoload": Godot creates it once
## at start-up and every script can reach it by name, e.g. GameState.ashes.
##
## Currencies:
##   Ashes       — from every enemy. Buy character levels. Dropped where you die.
##   Shards      — from elite enemies. Upgrade weapons +0 → +3.
##   Rare shards — rarer elite drops (and bosses, M7). Upgrade weapons +3 → +5.
##   Sapphires   — rare drops from any enemy. Red: +1 health potion; blue: +1 mana potion.
##
## Potions: "health" heals, "mana" refills Focus. Refilled by resting and by dying.

## Something changed (currency, level, attribute...). The HUD listens.
signal changed

const ATTRIBUTES := ["strength", "endurance", "intelligence", "luck"]
const POTIONS := ["health", "mana"]

## Tests point this at a separate file so they never touch your real save.
var save_path := "user://save.json"
var balance: Balance = preload("res://data/balance.tres")

var ashes := 0
var level := 1
var attributes := {}
var shards := 0
var rare_shards := 0
## Weapon file path → level (0-5).
var weapon_levels := {}
## File path of the weapon in hand ("" = the first one).
var held_weapon := ""
## Where you respawn: a shrine's id ("" = the level's normal start).
var shrine_id := ""
## Your lost Ashes: {"amount", "scene", "x", "y"}, or empty if none are waiting.
var dropped := {}
## Bosses beaten (their boss_id). They never come back.
var defeated_bosses: Array[String] = []
## Weapons found in the world (file paths), on top of the ones you start with.
var found_weapons: Array[String] = []
## A weapon was just found (its file path). The Arsenal adds it; the HUD shows a banner.
signal weapon_found(path: String)
## Save files written by this version say 2. Older ones (no number) come from when you
## started with all three weapons, so they are handed the greatsword and daggers on load.
const SAVE_VERSION := 2
const OLD_START_WEAPONS: Array[String] = ["res://data/weapons/greatsword.tres", "res://data/weapons/daggers.tres"]
## Potions you can carry, potions left, and sapphires held — each keyed by kind
## ("health" = red sapphire, "mana" = blue sapphire).
var potion_max := {}
var potions := {}
var sapphires := {}
## The potion the drink button uses ("health" or "mana").
var selected_potion := "health"
## Story facts that are true or not yet ("intro_seen", "met_wanderer"...).
var flags := {}
## The quest you chose to follow. Read it through Quests.followed(), which also checks
## that it is still open.
var followed_quest := ""
## Places you have been, for the map: level file path -> {cell: true} (cells: Level.cell_of).
var explored := {}
## Set when resting: after the reload the level opens the shrine menu.
## Not saved: it only lives for one reload.
var resting := false


func _ready() -> void:
	reset()
	load_game()


## Fresh new game (doesn't touch the save file until the next save()).
func reset() -> void:
	ashes = 0
	level = 1
	attributes = {}
	for a in ATTRIBUTES:
		attributes[a] = 0
	shards = 0
	rare_shards = 0
	weapon_levels = {}
	held_weapon = ""
	shrine_id = ""
	dropped = {}
	defeated_bosses = []
	found_weapons = []
	flags = {}
	followed_quest = ""
	explored = {}
	for k in POTIONS:
		potion_max[k] = balance.potion_start_count
		potions[k] = balance.potion_start_count
		sapphires[k] = 0
	selected_potion = "health"
	resting = false
	changed.emit()


# ---------- Ashes and levels ----------

func add_ashes(amount: int) -> void:
	ashes += amount
	changed.emit()


## Ashes needed for the next level: grows by level_cost_growth each level.
func level_cost() -> int:
	return roundi(balance.level_base_cost * pow(balance.level_cost_growth, level - 1))


## Pay Ashes, gain a level and one point in `attribute`. False if you can't afford it.
func try_level_up(attribute: String) -> bool:
	assert(attribute in ATTRIBUTES, "unknown attribute " + attribute)
	var cost := level_cost()
	if ashes < cost:
		return false
	ashes -= cost
	level += 1
	attributes[attribute] += 1
	changed.emit()
	return true


## You died: all carried Ashes are left at `pos`. An older pile is replaced (lost for good).
func drop_ashes(scene: String, pos: Vector2) -> void:
	dropped = {} if ashes == 0 else {"amount": ashes, "scene": scene, "x": pos.x, "y": pos.y}
	ashes = 0
	changed.emit()


## You touched your pile: the Ashes come back.
func recover_ashes() -> void:
	ashes += dropped.get("amount", 0)
	dropped = {}
	changed.emit()


# ---------- Potions ----------

## Drink one of `kind`. False (nothing used) if none are left.
func use_potion(kind: String) -> bool:
	if potions[kind] <= 0:
		return false
	potions[kind] -= 1
	changed.emit()
	save()  # quitting mid-fight mustn't give it back
	return true


## A drink that was stopped (not by a hit): the potion goes back in the bag.
func refund_potion(kind: String) -> void:
	potions[kind] = mini(potions[kind] + 1, potion_max[kind])
	changed.emit()
	save()


## Resting or dying: all potions back.
func refill_potions() -> void:
	for k in POTIONS:
		potions[k] = potion_max[k]
	changed.emit()


func swap_potion() -> void:
	selected_potion = "mana" if selected_potion == "health" else "health"
	changed.emit()


func potion_at_max(kind: String) -> bool:
	return potion_max[kind] >= balance.potion_max_count


## Pay sapphires for one more potion of `kind` (it comes full). False if at max or too poor.
func try_upgrade_potion(kind: String) -> bool:
	if potion_at_max(kind) or sapphires[kind] < balance.potion_upgrade_cost:
		return false
	sapphires[kind] -= balance.potion_upgrade_cost
	potion_max[kind] += 1
	potions[kind] += 1
	changed.emit()
	return true


# ---------- Story flags ----------

func has_flag(flag: String) -> bool:
	return flags.get(flag, false)


func set_flag(flag: String) -> void:
	flags[flag] = true
	changed.emit()  # quests start and finish on flags


# ---------- What attributes give ----------

func attack_multiplier() -> float:
	return 1.0 + balance.strength_damage * attributes.strength

func skill_multiplier() -> float:
	return 1.0 + balance.intelligence_skill * attributes.intelligence

func bonus_health() -> float:
	return balance.endurance_health * attributes.endurance

func bonus_stamina() -> float:
	return balance.endurance_stamina * attributes.endurance

func bonus_focus() -> float:
	return balance.intelligence_focus * attributes.intelligence

func ashes_multiplier() -> float:
	return 1.0 + balance.luck_ashes * attributes.luck

func shard_chance_bonus() -> float:
	return balance.luck_shard_chance * attributes.luck

func sapphire_chance_bonus() -> float:
	return balance.luck_sapphire_chance * attributes.luck


# ---------- Weapons ----------

## Adds a weapon (its .tres file path) to the ones you carry, for good. Does not save:
## the caller does. Finding it twice does nothing.
func find_weapon(path: String) -> void:
	if path in found_weapons:
		return
	found_weapons.append(path)
	weapon_found.emit(path)
	changed.emit()


# ---------- Save / load ----------

func save() -> void:
	# Explored cells are written as one short text per level, "3,-2 4,-2 ...", to keep the file small.
	var seen := {}
	for scene in explored:
		seen[scene] = " ".join(explored[scene].keys().map(func(c): return "%d,%d" % [c.x, c.y]))
	var data := {
		"version": SAVE_VERSION,
		"ashes": ashes, "level": level, "attributes": attributes,
		"shards": shards, "rare_shards": rare_shards,
		"weapon_levels": weapon_levels, "held_weapon": held_weapon,
		"shrine_id": shrine_id, "dropped": dropped,
		"defeated_bosses": defeated_bosses, "found_weapons": found_weapons,
		"flags": flags, "followed_quest": followed_quest, "explored": seen,
		"potion_max": potion_max, "potions": potions, "sapphires": sapphires,
		"selected_potion": selected_potion,
	}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not save to %s: %s" % [save_path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(data, "\t"))


## Loads the save file if there is one. Returns false (and keeps the current state)
## if it's missing or unreadable — a broken file never wipes your progress in memory.
func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary:
		push_error("Save file %s is unreadable; ignoring it" % save_path)
		return false
	# JSON stores every number as a float, so whole numbers are turned back into ints.
	# Every part is checked: a hand-edited or damaged file falls back to defaults, never crashes.
	ashes = _int(data.get("ashes"), 0)
	level = maxi(_int(data.get("level"), 1), 1)
	var attrs = data.get("attributes")
	for a in ATTRIBUTES:
		attributes[a] = _int(attrs.get(a), 0) if attrs is Dictionary else 0
	shards = _int(data.get("shards"), 0)
	rare_shards = _int(data.get("rare_shards"), 0)
	weapon_levels = {}
	var levels = data.get("weapon_levels")
	if levels is Dictionary:
		for path in levels:
			weapon_levels[str(path)] = _int(levels[path], 0)
	held_weapon = str(data.get("held_weapon", ""))
	shrine_id = str(data.get("shrine_id", ""))
	dropped = {}
	var pile = data.get("dropped")
	if pile is Dictionary and pile.get("amount") is float and pile.get("scene") is String \
			and pile.get("x") is float and pile.get("y") is float:
		dropped = {"amount": int(pile.amount), "scene": pile.scene, "x": pile.x, "y": pile.y}
	defeated_bosses = _strings(data.get("defeated_bosses"))
	found_weapons = _strings(data.get("found_weapons"))
	if _int(data.get("version"), 1) < 2:  # an old save: you already owned these
		# Put in front, so Q still cycles lance, greatsword, daggers, then anything found later.
		var later := found_weapons.filter(func(p): return not p in OLD_START_WEAPONS)
		found_weapons = OLD_START_WEAPONS.duplicate()
		found_weapons.append_array(later)
	flags = {}
	var saved_flags = data.get("flags")
	if saved_flags is Dictionary:
		for f in saved_flags:
			if saved_flags[f] is bool and saved_flags[f]:
				flags[str(f)] = true
	var chosen = data.get("followed_quest")
	followed_quest = chosen if chosen is String else ""
	explored = {}
	var seen = data.get("explored")
	if seen is Dictionary:
		for scene in seen:
			explored[scene] = _cells(seen[scene])
	# Potions (a save from before potions existed gets the starting ones).
	var maxes = data.get("potion_max")
	var left = data.get("potions")
	var gems = data.get("sapphires")
	for k in POTIONS:
		var start: int = balance.potion_start_count
		potion_max[k] = clampi(_int(maxes.get(k), start) if maxes is Dictionary else start, start, balance.potion_max_count)
		potions[k] = clampi(_int(left.get(k), potion_max[k]) if left is Dictionary else potion_max[k], 0, potion_max[k])
		sapphires[k] = maxi(_int(gems.get(k), 0) if gems is Dictionary else 0, 0)
	var sel = data.get("selected_potion")
	selected_potion = sel if sel in POTIONS else "health"
	changed.emit()
	return true


## Explored cells from the save file: "3,-2 4,-2" (anything that isn't two whole numbers is skipped).
func _cells(value) -> Dictionary:
	var out := {}
	if value is String:
		for word in value.split(" ", false):
			var xy: PackedStringArray = word.split(",")
			if xy.size() == 2 and xy[0].is_valid_int() and xy[1].is_valid_int():
				out[Vector2i(xy[0].to_int(), xy[1].to_int())] = true
	return out


## A list of words from the save file (anything else in it is skipped).
func _strings(value) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for v in value:
			if v is String:
				out.append(v)
	return out


## A whole number from the save file, or `fallback` if it's missing or not a number.
func _int(value, fallback: int) -> int:
	return int(value) if value is float or value is int else fallback


## Start over: forget progress and delete the save file.
func delete_save() -> void:
	reset()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
