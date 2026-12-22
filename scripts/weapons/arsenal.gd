class_name Arsenal
extends Node
## The weapons the player carries and which one is in hand.
##
## Weapon files hold the fixed numbers. YOUR progress (levels, shards, weapon in
## hand) lives in GameState, so it survives dying, resting and quitting.

## Weapon switched or upgraded. The HUD listens.
signal changed

## Drag weapon .tres files here in the Inspector. The first one starts in hand.
@export var weapons: Array[Weapon] = []


func _ready() -> void:
	weapons = weapons.duplicate()  # our own list, so adding to it doesn't change other copies
	# Weapons found in the world (e.g. boss drops) join the starting ones.
	for path in GameState.found_weapons:
		_add_path(path)
	GameState.weapon_found.connect(_on_weapon_found)  # picked up while playing


## Finding a weapon never changes the one in your hand. (The save can name a weapon you
## didn't carry until now, e.g. one held in the Arena test room: it must not jump into your hand.)
func _on_weapon_found(path: String) -> void:
	var in_hand := current()
	_add_path(path)
	if current() != in_hand:
		GameState.held_weapon = in_hand.resource_path


func _add_path(path: String) -> void:
	var w = load(path) if ResourceLoader.exists(path) else null
	if w is Weapon:  # the path may come from the save file: don't trust it blindly
		add_weapon(w)


## Adds a weapon to the list (ignored if already carried).
func add_weapon(weapon: Weapon) -> void:
	for w in weapons:
		if w.resource_path == weapon.resource_path:
			return
	weapons.append(weapon)
	changed.emit()


func current() -> Weapon:
	assert(not weapons.is_empty(), "Arsenal has no weapons: drag some .tres files into its Weapons list")
	# The weapon in hand is remembered by its file, so it stays right even if the list changes.
	for w in weapons:
		if w.resource_path == GameState.held_weapon:
			return w
	return weapons[0]


## Next weapon in the list (wraps around to the first).
func switch_next() -> void:
	if weapons.size() < 2:
		return
	var next := (weapons.find(current()) + 1) % weapons.size()
	GameState.held_weapon = weapons[next].resource_path
	changed.emit()


func level_of(weapon: Weapon) -> int:
	return GameState.weapon_levels.get(weapon.resource_path, 0)


func max_level(weapon: Weapon) -> int:
	return weapon.upgrade_costs.size()


## Does the NEXT level cost rare shards (instead of normal ones)?
func needs_rare(weapon: Weapon) -> bool:
	return level_of(weapon) >= weapon.rare_from_level


## Shards (or rare shards, see needs_rare) for the next level; -1 if already at max.
func upgrade_cost(weapon: Weapon) -> int:
	var level := level_of(weapon)
	if level >= max_level(weapon):
		return -1
	return weapon.upgrade_costs[level]


## Pays and raises the level. Returns false (and changes nothing)
## if the weapon is maxed out or you can't afford it.
func try_upgrade(weapon: Weapon) -> bool:
	var cost := upgrade_cost(weapon)
	var rare := needs_rare(weapon)
	var have := GameState.rare_shards if rare else GameState.shards
	if cost < 0 or have < cost:
		return false
	if rare:
		GameState.rare_shards -= cost
	else:
		GameState.shards -= cost
	GameState.weapon_levels[weapon.resource_path] = level_of(weapon) + 1
	GameState.changed.emit()
	changed.emit()
	return true


## A +0 damage number turned into the current weapon's upgraded value.
func scaled(base_damage: float) -> float:
	var w := current()
	return base_damage * (1.0 + w.damage_per_level * level_of(w))
