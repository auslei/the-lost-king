extends State
## A weapon swing. Speed, damage, reach and colour come from the weapon in hand
## (p.weapon()); all weapons reuse the lance frames until they get their own art.
## Three phases, driven by the animation frames:
##   wind-up (frame 0)  →  strike (frames 1-2, hitbox ON)  →  recovery (frames 3-4)
## You are committed once you swing: no turning, no running. That's the soulslike trade.
## Pressing attack again during the strike or recovery queues the next swing.

const STRIKE_START := 1
const STRIKE_END := 3  # hitbox switches off when this frame begins

var _heavy := false
var _queued := ""  # "", "light" or "heavy"


func enter(msg := {}) -> void:
	var p: Player = actor
	_heavy = msg.get("heavy", false)
	_queued = ""
	p.sprite.frame_changed.connect(_on_frame_changed)
	p.sprite.animation_finished.connect(_on_animation_finished)
	var w := p.weapon()
	p.play_anim(&"attack", w.heavy_speed if _heavy else w.light_speed)
	p.sprite.modulate = w.tint
	Sfx.play(p, Sfx.ATTACK, 0.8 if _heavy else 1.0)  # heavy = deeper whoosh


func exit() -> void:
	var p: Player = actor
	p.sprite.frame_changed.disconnect(_on_frame_changed)
	p.sprite.animation_finished.disconnect(_on_animation_finished)
	p.hitbox.deactivate()
	p.sprite.speed_scale = 1.0
	p.sprite.modulate = Color.WHITE


func physics_update(delta: float) -> void:
	var p: Player = actor
	p.apply_gravity(delta)
	if p.is_on_floor():
		p.apply_friction(delta)
	p.move_and_slide()

	if p.sprite.frame >= STRIKE_START and _queued == "":
		if p.buffered("attack_light"):
			p.consume("attack_light")
			_queued = "light"
		elif p.buffered("attack_heavy"):
			p.consume("attack_heavy")
			_queued = "heavy"


func _on_frame_changed() -> void:
	var p: Player = actor
	if p.sprite.frame == STRIKE_START:
		p.hitbox.activate(p.heavy_damage if _heavy else p.light_damage)
		if _heavy and p.is_on_floor():
			p.velocity.x = p.facing() * p.weapon().heavy_lunge_speed
	elif p.sprite.frame == STRIKE_END:
		p.hitbox.deactivate()


func _on_animation_finished() -> void:
	var p: Player = actor
	var cost := p.heavy_stamina if _queued == "heavy" else p.light_stamina
	if _queued != "" and p.stamina.try_spend(cost):
		machine.change_to(&"Attack", {"heavy": _queued == "heavy"})
	else:
		machine.change_to(&"Move")
