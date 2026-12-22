extends State
## A weapon swing. Speed, damage, reach and colour come from the weapon in hand
## (p.weapon()). Its `type` picks the animations: a lance thrusts (attack_light),
## a greatsword slashes (attack_light_swing), daggers cut (attack_light_quick)...
## Three phases, driven by the animation frames (see STRIKE):
##   wind-up  →  strike (hitbox ON)  →  recovery
## Light is a quick thrust (attack_light). Heavy is an overhead chop (attack_heavy):
## a taller, longer hit zone (head to feet) and a slash arc.
## You are committed once you swing: no turning, no running. That's the soulslike trade.
## Pressing attack again during the strike or recovery queues the next swing.
## COMBO: a heavy that follows a light (queued during it, or pressed within
## p.combo_window after it ends) deals p.combo_multiplier × damage, with a gold arc.

## Per animation: [first strike frame, frame where the hitbox switches off again].
const STRIKE := {
	&"attack_light": [1, 2],  # frame 1: arm fully out
	&"attack_heavy": [4, 6],  # frames 4-5: the chop comes down
	&"attack_light_swing": [2, 3],  # frame 2: both arms swept out in front
	&"attack_light_quick": [1, 2],  # frame 1: the cut
	&"attack_heavy_quick": [2, 3],  # frame 2: both daggers thrust out
}

var _heavy := false
var _queued := ""  # "", "light" or "heavy"
var _anim_name := &"attack_light"  # the animation this swing plays
var _combo := false  # this heavy follows a light swing: extra damage

const COMBO_COLOR := Color(1.0, 0.85, 0.3)


func enter(msg := {}) -> void:
	var p: Player = actor
	_heavy = msg.get("heavy", false)
	_queued = ""
	_combo = _heavy and p.combo_time_left > 0.0
	p.combo_time_left = 0.0  # used up (or a new light swing restarts the count when it ends)
	p.sprite.frame_changed.connect(_on_frame_changed)
	p.sprite.animation_finished.connect(_on_animation_finished)
	var w := p.weapon()
	_anim_name = _pick_anim(p)
	p.set_swing_zone(_heavy)  # the heavy chop covers more ground
	p.play_anim(_anim(), w.heavy_speed if _heavy else w.light_speed)
	Sfx.play(p, Sfx.swing_for(w.type), p.heavy_swing_pitch if _heavy else 1.0)


func _anim() -> StringName:
	return _anim_name


func is_heavy() -> bool:
	return _heavy


## The weapon type's own animation if the knight has one, else the thrust set.
func _pick_anim(p: Player) -> StringName:
	var base := "attack_heavy" if _heavy else "attack_light"
	var typed := StringName("%s_%s" % [base, p.weapon().type])
	return typed if p.sprite.sprite_frames.has_animation(typed) else StringName(base)


func exit() -> void:
	var p: Player = actor
	p.sprite.frame_changed.disconnect(_on_frame_changed)
	p.sprite.animation_finished.disconnect(_on_animation_finished)
	p.hitbox.deactivate()
	p.set_swing_zone(false)
	p.sprite.speed_scale = 1.0
	p.sprite.modulate = Color.WHITE


func physics_update(delta: float) -> void:
	var p: Player = actor
	p.apply_gravity(delta)
	if p.is_on_floor():
		p.apply_friction(delta)
	p.move_and_slide()

	if p.sprite.frame >= STRIKE[_anim()][0] and _queued == "":
		if p.buffered("attack_light"):
			p.consume("attack_light")
			_queued = "light"
		elif p.buffered("attack_heavy"):
			p.consume("attack_heavy")
			_queued = "heavy"


func _on_frame_changed() -> void:
	var p: Player = actor
	if p.sprite.frame == STRIKE[_anim()][0]:
		var damage := p.heavy_damage if _heavy else p.light_damage
		if _combo:
			damage *= p.combo_multiplier
		p.hitbox.activate(damage, p.heavy_knockback if _heavy else p.light_knockback)
		if _heavy:
			# Show the chop: an arc from over your head down to the ground (gold = combo).
			SlashArc.spawn(p.body, p.weapon().reach * p.heavy_reach_bonus,
				COMBO_COLOR if _combo else p.weapon().tint)
			if p.is_on_floor():
				p.velocity.x = p.facing() * p.weapon().heavy_lunge_speed
	elif p.sprite.frame == STRIKE[_anim()][1]:
		p.hitbox.deactivate()


func _on_animation_finished() -> void:
	var p: Player = actor
	if not _heavy:
		p.combo_time_left = p.combo_window  # a finished light swing opens the combo window
	var cost := p.heavy_stamina if _queued == "heavy" else p.light_stamina
	if _queued != "" and p.stamina.try_spend(cost):
		machine.change_to(&"Attack", {"heavy": _queued == "heavy"})
	else:
		machine.change_to(&"Move")
