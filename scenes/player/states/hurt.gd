extends State
## Staggered after taking a hit: knocked back, can't act for `hurt_time` seconds
## (or msg["time"], e.g. the longer stun of a guard break).

var _time_left := 0.0


func enter(msg := {}) -> void:
	var p: Player = actor
	_time_left = msg.get("time", p.hurt_time)
	var from: Vector2 = msg.get("from", p.global_position)
	var away := signf(p.global_position.x - from.x)
	if away == 0.0:
		away = -p.facing()
	p.velocity = Vector2(away * p.knockback_speed, -80.0)
	p.play_anim(&"hurt")
	p.sprite.modulate = Color(1, 0.4, 0.4)  # red flash


func exit() -> void:
	var p: Player = actor
	p.sprite.modulate = Color.WHITE


func physics_update(delta: float) -> void:
	var p: Player = actor
	p.apply_gravity(delta)
	if p.is_on_floor():
		p.apply_friction(delta)
	p.move_and_slide()
	_time_left -= delta
	if _time_left <= 0.0:
		machine.change_to(&"Move")
