extends State
## Drinking a potion (already taken from your bag by Move). You can only walk
## slowly; after `drink_time` it works. If you're hit first, the Hurt state takes
## over and the potion is wasted — drinking mid-fight is a risk you choose.
## Stopped by anything else (a cutscene starting), you get the potion back.

const TINTS := {"health": Color(1.4, 0.7, 0.7), "mana": Color(0.7, 0.8, 1.5)}

var _kind := "health"
var _time := 0.0
var _done := false
var _wasted := false
var _sound: AudioStreamPlayer2D


func enter(msg := {}) -> void:
	var p: Player = actor
	_kind = msg.get("kind", "health")
	_time = 0.0
	_done = false
	_wasted = false
	p.play_anim(&"drink")
	_sound = Sfx.play(p, Sfx.DRINK)


func exit() -> void:
	var p: Player = actor
	p.sprite.modulate = Color.WHITE
	if not _done and is_instance_valid(_sound):
		_sound.queue_free()  # interrupted: the gulping stops too
	if not _done and not _wasted:
		GameState.refund_potion(_kind)


## Player asks the current state about each hit first. We don't stop it (false),
## we just note that the potion is spilled.
func on_hit(_hit) -> bool:
	_wasted = true
	return false


func physics_update(delta: float) -> void:
	var p: Player = actor
	_time += delta
	var direction := p.input_direction()
	p.velocity.x = direction * p.drink_walk_speed
	p.apply_gravity(delta)
	p.move_and_slide()
	p.update_facing(direction)
	# A soft glow that pulses in the potion's color while you drink.
	p.sprite.modulate = Color.WHITE.lerp(TINTS[_kind], 0.5 + 0.5 * sin(_time * 20.0))
	if _time >= p.drink_time:
		_done = true
		p.apply_potion(_kind)
		machine.change_to(&"Move")
