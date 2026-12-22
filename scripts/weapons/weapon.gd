class_name Weapon
extends Resource
## One weapon's numbers. A Resource is a data file: each weapon is a .tres file in
## data/weapons/ that you open and edit in the Inspector. Adding a weapon = making a
## new .tres file, no new code (unless it needs a new kind of skill).
##
## Damage here is the +0 value. Upgrades multiply it (see Arsenal.scaled).

@export var display_name := "Weapon"

## How it is swung. Picks the knight's attack animations (attack_light_<type>,
## attack_heavy_<type>); a type without its own animation uses the thrust ones.
@export_enum("thrust", "swing", "quick") var type := "thrust"

@export_group("Light attack")
@export var light_damage := 12.0
@export var light_stamina := 18.0
## How fast the swing animation plays (1 = normal, 2 = twice as fast).
@export var light_speed := 1.0

## How tall the light attack's hit zone is (px). It is centred on the body, so a taller
## zone also reaches low mobs (hounds) and ones just above you. A wide slash gets a tall one.
@export var light_zone_height := 32.0

@export_group("Heavy attack")
@export var heavy_damage := 30.0
@export var heavy_stamina := 32.0
@export var heavy_speed := 0.6
## Small forward step on the strike frame of a heavy attack.
@export var heavy_lunge_speed := 90.0

@export_group("Look and reach")
## How far in front of the knight's body the weapon hits, in pixels.
@export var reach := 46.0
## The weapon's colour: its heavy-attack slash arc is drawn in it.
@export var tint := Color.WHITE
## The weapon in the knight's hand, pointing right (drawn by tools/make_weapons.gd).
@export var sprite: Texture2D
## The pixel of `sprite` the knight's fist holds.
@export var grip := Vector2.ZERO

@export_group("Skill")
## What the skill button (O / F / pad Y) does with this weapon.
@export_enum("charge", "slam", "throw") var skill := "charge"
## Focus spent per use. The Focus bar holds 100.
@export var skill_focus_cost := 30.0
## Damage of one skill hit.
@export var skill_damage := 25.0

@export_group("Upgrades")
## Cost of each level: first number = +0 → +1, and so on. Five numbers = up to +5.
@export var upgrade_costs: Array[int] = [1, 2, 3, 1, 2]
## From this level on, upgrades cost RARE shards (3 = +3 → +4 and +4 → +5).
@export var rare_from_level := 3
## Extra damage per level (0.1 = +10% per level, so +5 deals 150%).
@export var damage_per_level := 0.1
