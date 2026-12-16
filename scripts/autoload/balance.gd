class_name Balance
extends Resource
## Tuning numbers for character levels and attributes, in one data file
## (data/balance.tres) so you can tweak them in the Inspector.

@export_group("Levels")
## Ashes needed to go from level 1 to level 2.
@export var level_base_cost := 100
## Each level costs this much more than the last (1.2 = +20%).
@export var level_cost_growth := 1.2

@export_group("Per attribute point")
## Strength: light/heavy attack damage (0.05 = +5% per point).
@export var strength_damage := 0.05
## Endurance: max health and max stamina.
@export var endurance_health := 8.0
@export var endurance_stamina := 6.0
## Intelligence: skill damage (0.06 = +6%) and max Focus.
@export var intelligence_skill := 0.06
@export var intelligence_focus := 5.0
## Luck: more Ashes from kills (0.05 = +5%) and better shard chances (0.03 = +3 points of %).
@export var luck_ashes := 0.05
@export var luck_shard_chance := 0.03
## Luck: sapphire chance per point (0.005 = +0.5 points of %; kept small, sapphires are rare).
@export var luck_sapphire_chance := 0.005

@export_group("Potions")
## Health and mana potions you start with (each).
@export var potion_start_count := 1
## Most potions of one kind you can carry (start + upgrades).
@export var potion_max_count := 6
## Sapphires per potion upgrade (red → health potion, blue → mana potion).
@export var potion_upgrade_cost := 1
