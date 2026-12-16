extends State
## Dark Ghost at rest ("Idle"): floats in place, visible — this is when you can
## hit it. After `idle_time` seconds, if it can see you, it vanishes ("Blink").

## Seconds it stays visible between attacks — your window to hit it.
@export var idle_time := 1.2

var _time := 0.0
var _bob := 0.0
var _y := 0.0  # the height it bobs around


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_time = 0.0
	_y = e.global_position.y
	e.sprite.visible = true
	e.hurtbox.invincible = false
	e.set_color(e.normal_color())
	e.sprite.play(&"idle")


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	_bob += delta
	e.face_player()
	var target_y := _y + sin(_bob * 2.5) * 3.0
	e.velocity = Vector2(0.0, (target_y - e.global_position.y) * 10.0)
	e.move_and_slide()
	if _time >= idle_time and e.can_see_player():
		machine.change_to(&"Blink")
