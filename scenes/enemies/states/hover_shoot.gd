extends State
## Ghost behaviour. Drifts gently in place until it sees the player, then
## keeps its distance (`keep_distance`) and fires a slow orb every
## `shot_interval` seconds, after glowing as a warning.

@export var keep_distance := 110.0
@export var hover_height := 36.0  # floats this far above the player's feet
@export var shot_interval := 2.4
@export var shot_telegraph := 0.6
@export var shot_damage := 14.0
@export var shot_speed := 90.0

const GLOW := Color(1.6, 1.3, 2.2)
const ORB := preload("res://scenes/enemies/orb.tscn")
## Where the lantern is, relative to the ghost's centre (facing right).
const LANTERN := Vector2(12, 2)

var _shot_timer := 0.0
var _bob := 0.0


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_shot_timer = shot_interval
	e.set_color(e.normal_color())
	e.sprite.play(&"float")


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_bob += delta
	var target := Vector2(e.home_x, e.global_position.y)
	var engaged := e.can_see_player() or (e.player_alive() and e.distance_to_player() < e.lose_range and _shot_timer < shot_interval)
	if engaged:
		var p := e.player()
		e.face_player()
		target = Vector2(p.global_position.x - e.facing() * keep_distance, p.global_position.y - hover_height)
		_update_shooting(e, delta)
	else:
		_shot_timer = shot_interval
		e.set_color(e.normal_color())
	target.y += sin(_bob * 3.0) * 4.0  # gentle bobbing
	e.velocity = (target - e.global_position).limit_length(e.chase_speed)
	e.move_and_slide()


func _update_shooting(e: Enemy, delta: float) -> void:
	_shot_timer -= delta
	e.set_color(GLOW if _shot_timer <= shot_telegraph else e.normal_color())
	if _shot_timer <= 0.0:
		_shot_timer = shot_interval
		var orb: Orb = ORB.instantiate()
		var from := e.global_position + Vector2(LANTERN.x * e.facing(), LANTERN.y)
		var aim := (e.player().global_position + Vector2(0, -20) - from).normalized()
		orb.setup(from, aim * shot_speed, shot_damage)
		e.get_parent().add_child(orb)
