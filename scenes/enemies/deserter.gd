extends Enemy
## Deserter: a runaway soldier with a long spear and a round shield.
## He walks and fights like the Skeleton (Patrol → Chase → Attack), with one twist:
## while he walks, his shield stops every hit that comes from the side he faces.
##
## How to get past the shield:
##   - hit him in the back (roll through him, or jump over),
##   - hit him while he attacks: the shield is down from the wind-up to the end of his recovery,
##   - or break his guard with one strong hit (`guard_break_damage` or more, e.g. the
##     Lance's heavy attack). That hit does no damage, but it stuns him ("Stagger"),
##     so your next hit is a critical.
##
## What not to do: keep hitting the shield. A light hit he has just blocked makes him ready
## (the shield flashes, then glows until `parry_memory` runs out). Another light hit from the
## front in that time is PARRIED: you are stunned for `parry_stun` and he strikes back.
## Wait until the glow is gone, and it is a plain block again.

@export_group("Shield")
## A hit this strong (or stronger) on the shield breaks his guard and stuns him.
## The Lance hits for 12 (light) and 30 (heavy): only the heavy one breaks it.
@export var guard_break_damage := 25.0
## Where the block spark appears: this far in front of him, this high above his feet.
@export var shield_spot := Vector2(12, -26)

@export_group("Parry")
## After blocking a light hit he is ready to parry the next one for this long (s).
@export var parry_memory := 1.0
## How long a parried knight is stunned (s). Must be well under `riposte_step_in` +
## `telegraph_time`, so that he can still block or roll away from the strike back.
@export var parry_stun := 0.5
## The strike back starts with a step up to the knight, this long (s), on top of the wind-up.
@export var riposte_step_in := 0.25
## After blocking a hit he stands behind his shield this long (s) before he comes on again.
@export var guard_time := 0.5

const BLOCK_COLOR := Color(0.6, 0.8, 1.0)
const BREAK_COLOR := Color(1.0, 0.4, 0.3)
const PARRY_COLOR := Color(1.0, 0.85, 0.3)
## The bright flash right after a block lasts this long (s); then only the glowing rim stays.
const FLASH_TIME := 0.15
const SHIELD_RADIUS := 9.0

## Counts down after a block; above 0 = the next light hit on the shield is parried.
var parry_left := 0.0
var _guard_left := 0.0
var _glow: Node2D  # the flash and glow on the shield


func _ready() -> void:
	super()
	_glow = Node2D.new()
	_glow.position = shield_spot
	_glow.draw.connect(_draw_glow)
	body.add_child(_glow)


func _physics_process(delta: float) -> void:
	parry_left = maxf(parry_left - delta, 0.0)
	_guard_left = maxf(_guard_left - delta, 0.0)
	_glow.queue_redraw()
	super(delta)


func holds_back() -> bool:
	return _guard_left > 0.0


func _draw_glow() -> void:
	if parry_left <= 0.0 or not _shield_up():
		return
	var flash := 1.0 - (parry_memory - parry_left) / FLASH_TIME  # 1 at the block, 0 when the flash is over
	if flash > 0.0:
		_glow.draw_circle(Vector2.ZERO, SHIELD_RADIUS + 3.0 * flash, Color(1, 1, 1, 0.85 * flash))
	_glow.draw_arc(Vector2.ZERO, SHIELD_RADIUS, 0.0, TAU, 20, Color(PARRY_COLOR, 0.9 * parry_left / parry_memory), 1.5)


func _shield_up() -> bool:
	return machine.is_in(&"Patrol") or machine.is_in(&"Chase")


## True if his shield is in the way of this hit: he is walking (not attacking,
## stunned or dead) and the hit comes from the side he faces.
func guards(hit: Hitbox) -> bool:
	var from_front := signf(hit.global_position.x - global_position.x) == facing()
	return _shield_up() and from_front


func _on_hurt(hit: Hitbox) -> void:
	if not guards(hit):
		super(hit)  # no shield in the way: a normal hit (see Enemy._on_hurt)
		return
	var spot := Vector2(facing() * shield_spot.x, shield_spot.y)
	if hit.damage >= guard_break_damage:  # the Daggers' thrown knife is this strong too
		Sfx.play(self, Sfx.PARRY, 0.8)
		Spark.spawn(self, spot, BREAK_COLOR, 16.0)
		PopupText.spawn(self, "GUARD BREAK", BREAK_COLOR, Vector2(-24, -60))
		machine.change_to(&"Stagger")
	elif hit.owner is Player and parry_left > 0.0:  # (a thrown weapon's owner is the knife, so it is never parried)
		_parry(hit.owner, spot)
	else:
		if hit.owner is Player:
			parry_left = parry_memory
			_guard_left = guard_time
		Sfx.play(self, Sfx.BLOCK)
		Spark.spawn(self, spot, BLOCK_COLOR, 8.0)
		if machine.is_in(&"Patrol"):
			machine.change_to(engage_state)  # hit from afar: now he is angry (as Enemy._on_hurt does)


## The knight's own trick, turned on him: no damage, but he is stunned while we strike back.
func _parry(knight: Player, spot: Vector2) -> void:
	parry_left = 0.0
	_guard_left = 0.0
	Sfx.play(self, Sfx.PARRY)
	Spark.spawn(self, spot, PARRY_COLOR, 16.0)
	PopupText.spawn(self, "PARRY", PARRY_COLOR)
	knight.machine.change_to(&"Hurt", {"from": global_position, "time": parry_stun})
	machine.change_to(&"Attack", {"step_in": riposte_step_in})
