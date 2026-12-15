class_name TrainingDummy
extends Node2D
## A practice target. Takes hits, shows damage numbers, never stays dead.
## With `attacks` on, it swings every few seconds after a red warning flash
## (the "telegraph") — practice for getting hit now, and block/parry/dodge in M3.

@export var attacks := false
@export var attack_interval := 2.5
## How long the red warning shows before the swing lands.
@export var telegraph_time := 0.6
@export var attack_damage := 20.0
## How long the swing's hitbox stays on.
@export var strike_time := 0.15
## Health refills after this many seconds without being hit.
@export var reset_after := 3.0
## 1 = faces right, -1 = faces left.
@export_enum("Left:-1", "Right:1") var facing := -1

@onready var body: Node2D = $Body
@onready var sprite: Sprite2D = $Body/Sprite
@onready var hitbox: Hitbox = $Body/Hitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var health: Health = $Health

var _attack_timer := 0.0
var _strike_left := 0.0
var _since_hit := 0.0
var _flash_tween: Tween

const BASE_COLOR := Color(0.75, 0.75, 0.85)
const WARN_COLOR := Color(1.0, 0.3, 0.3)


func _ready() -> void:
	body.scale.x = facing
	sprite.modulate = BASE_COLOR
	hurtbox.hurt.connect(_on_hurt)
	_attack_timer = attack_interval


func _physics_process(delta: float) -> void:
	_since_hit += delta
	if _since_hit >= reset_after and health.current < health.max_health:
		health.restore_full()
	if attacks:
		_update_attack(delta)


func _update_attack(delta: float) -> void:
	if _strike_left > 0.0:
		_strike_left -= delta
		if _strike_left <= 0.0:
			hitbox.deactivate()
		return
	_attack_timer -= delta
	if _attack_timer <= telegraph_time:
		sprite.modulate = WARN_COLOR
	if _attack_timer <= 0.0:
		if _flash_tween:
			_flash_tween.kill()
		sprite.modulate = BASE_COLOR
		hitbox.activate(attack_damage)
		_strike_left = strike_time
		_attack_timer = attack_interval


func _on_hurt(damage: float, _from: Vector2) -> void:
	_since_hit = 0.0
	var dealt := health.take_damage(damage)
	if health.is_dead():
		health.restore_full()  # dummies don't die
	_flash()
	_show_number(dealt)


func _is_warning() -> bool:
	return attacks and _strike_left <= 0.0 and _attack_timer <= telegraph_time


func _flash() -> void:
	if _flash_tween:
		_flash_tween.kill()  # a new hit restarts the flash instead of stacking
	sprite.modulate = Color(3, 3, 3)  # over-bright = white flash
	var rest := WARN_COLOR if _is_warning() else BASE_COLOR
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", rest, 0.12)


func _show_number(amount: float) -> void:
	var label := Label.new()
	label.text = str(roundi(amount))
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.position = Vector2(-6, -60)
	add_child(label)
	var tween := create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 16, 0.6)
	tween.tween_property(label, "modulate:a", 0.0, 0.6).set_delay(0.2)
	tween.chain().tween_callback(label.queue_free)
