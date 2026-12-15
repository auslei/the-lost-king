class_name TrainingDummy
extends Node2D
## A practice target. Takes hits, shows damage numbers, never stays dead.
## With `attacks` on, it swings every few seconds after a red warning flash
## (the "telegraph"). Practise rolling through it, blocking it, or parrying it.
## A parried dummy is stunned (purple): the next hit is a critical.

@export var attacks := false
@export var attack_interval := 2.5
## How long the red warning shows before the swing lands.
@export var telegraph_time := 0.6
@export var attack_damage := 20.0
## How long the swing's hitbox stays on.
@export var strike_time := 0.15
## Health refills after this many seconds without being hit.
@export var reset_after := 3.0
## How long a parry stuns it.
@export var stagger_time := 1.5
## Damage multiplier for the first hit on a stunned dummy (the "riposte").
@export var critical_multiplier := 3.0
## 1 = faces right, -1 = faces left.
@export_enum("Left:-1", "Right:1") var facing := -1

@onready var body: Node2D = $Body
@onready var sprite: Sprite2D = $Body/Sprite
@onready var hitbox: Hitbox = $Body/Hitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var health: Health = $Health

var _attack_timer := 0.0
var _strike_left := 0.0
var _stagger_left := 0.0
var _since_hit := 0.0
var _flash_tween: Tween

const BASE_COLOR := Color(0.75, 0.75, 0.85)
const WARN_COLOR := Color(1.0, 0.3, 0.3)
const STAGGER_COLOR := Color(0.7, 0.4, 1.0)


func _ready() -> void:
	body.scale.x = facing
	sprite.modulate = BASE_COLOR
	hurtbox.hurt.connect(_on_hurt)
	_attack_timer = attack_interval


func _physics_process(delta: float) -> void:
	_since_hit += delta
	if _since_hit >= reset_after and health.current < health.max_health:
		health.restore_full()
	if _stagger_left > 0.0:
		_stagger_left -= delta
	elif attacks:
		_update_attack(delta)
	if not (_flash_tween and _flash_tween.is_running()):
		sprite.modulate = rest_color()


func is_staggered() -> bool:
	return _stagger_left > 0.0


func is_warning() -> bool:
	return attacks and not is_staggered() and _strike_left <= 0.0 and _attack_timer <= telegraph_time


## The colour the dummy shows when it isn't flashing from a hit.
func rest_color() -> Color:
	if is_staggered():
		return STAGGER_COLOR
	if is_warning():
		return WARN_COLOR
	return BASE_COLOR


func _update_attack(delta: float) -> void:
	if _strike_left > 0.0:
		_strike_left -= delta
		if _strike_left <= 0.0:
			hitbox.deactivate()
		return
	_attack_timer -= delta
	if _attack_timer <= 0.0:
		hitbox.activate(attack_damage)
		_strike_left = strike_time
		_attack_timer = attack_interval


## Called by the player's Parry state when it catches our swing.
func on_parried() -> void:
	hitbox.deactivate()
	_strike_left = 0.0
	_attack_timer = attack_interval
	_stagger_left = stagger_time


func _on_hurt(hit: Hitbox) -> void:
	_since_hit = 0.0
	var damage := hit.damage
	var critical := is_staggered()
	if critical:
		damage *= critical_multiplier
		_stagger_left = 0.0  # one riposte per parry
	var dealt := health.take_damage(damage)
	if health.is_dead():
		health.restore_full()  # dummies don't die
	_flash()
	if critical:
		PopupText.spawn(self, "CRITICAL %d" % roundi(dealt), Color(1, 0.5, 0.2), Vector2(-24, -60))
	else:
		PopupText.spawn(self, str(roundi(dealt)))


func _flash() -> void:
	if _flash_tween:
		_flash_tween.kill()  # a new hit restarts the flash instead of stacking
	sprite.modulate = Color(3, 3, 3)  # over-bright = white flash
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", rest_color(), 0.12)
