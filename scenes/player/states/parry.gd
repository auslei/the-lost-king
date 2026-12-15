extends State
## Parry. For the first `parry_window` seconds a hit from the front is cancelled
## and the attacker is stunned (open for a critical hit). After the window the
## knight is still recovering — a mistimed parry gets punished with a full hit.

const GOLD := Color(1.6, 1.4, 0.6)
## After a SUCCESSFUL parry you can act again this quickly.
const SUCCESS_RECOVERY := 0.08

var _time := 0.0


func enter(_msg := {}) -> void:
	var p: Player = actor
	_time = 0.0
	p.velocity.x = 0.0
	p.play_anim(&"parry")
	p.sprite.modulate = GOLD


func exit() -> void:
	var p: Player = actor
	p.sprite.modulate = Color.WHITE


func physics_update(delta: float) -> void:
	var p: Player = actor
	_time += delta
	if _time >= p.parry_window:
		p.sprite.modulate = Color.WHITE  # window over
	p.apply_gravity(delta)
	p.apply_friction(delta)
	p.move_and_slide()
	if _time >= p.parry_time:
		machine.change_to(&"Move")


func in_window() -> bool:
	var p: Player = actor
	return _time < p.parry_window


func on_hit(hit: Hitbox) -> bool:
	var p: Player = actor
	if not in_window() or not p.is_facing(hit.global_position):
		return false  # too late (or from behind): take the hit
	hit.deactivate()
	if hit.owner and hit.owner.has_method("on_parried"):
		hit.owner.on_parried()
	PopupText.spawn(p, "PARRY", Color(1, 0.85, 0.3))
	_time = maxf(_time, p.parry_time - SUCCESS_RECOVERY)  # reward: recover fast, go for the riposte
	return true
