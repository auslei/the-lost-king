class_name Arsenal
extends Node
## The weapons the player carries, which one is in hand, how upgraded each one is,
## and the shards (upgrade material) in the bag.
##
## Weapon files hold the fixed numbers; the Arsenal holds YOUR progress.
## (In M6 the save file will store this progress.)

## Something changed: weapon switched, upgraded, or shards gained/spent. The HUD listens.
signal changed

## Drag weapon .tres files here in the Inspector. The first one starts in hand.
@export var weapons: Array[Weapon] = []
@export var shards := 0

var current_index := 0
## Weapon → level (0 to 5). Missing = level 0.
var _levels := {}


func current() -> Weapon:
	assert(not weapons.is_empty(), "Arsenal has no weapons: drag some .tres files into its Weapons list")
	return weapons[current_index]


## Next weapon in the list (wraps around to the first).
func switch_next() -> void:
	if weapons.size() < 2:
		return
	current_index = (current_index + 1) % weapons.size()
	changed.emit()


func level_of(weapon: Weapon) -> int:
	return _levels.get(weapon, 0)


func max_level(weapon: Weapon) -> int:
	return weapon.upgrade_costs.size()


## Shards needed for the next level, or -1 if the weapon is already at max.
func upgrade_cost(weapon: Weapon) -> int:
	var level := level_of(weapon)
	if level >= max_level(weapon):
		return -1
	return weapon.upgrade_costs[level]


## Pays shards and raises the level. Returns false (and changes nothing)
## if the weapon is maxed out or you can't afford it.
func try_upgrade(weapon: Weapon) -> bool:
	var cost := upgrade_cost(weapon)
	if cost < 0 or shards < cost:
		return false
	shards -= cost
	_levels[weapon] = level_of(weapon) + 1
	changed.emit()
	return true


func add_shards(amount: int) -> void:
	shards += amount
	changed.emit()


## A +0 damage number turned into the current weapon's upgraded value.
func scaled(base_damage: float) -> float:
	var w := current()
	return base_damage * (1.0 + w.damage_per_level * level_of(w))
