extends State
## The player during a cutscene: your buttons do nothing, a CutsceneDirector
## moves the knight instead. Invincible, so nothing can interrupt the scene.
## The director sets `direction` (walk left/right/stop) and `anim` (a pose, or "" for idle/run).

## After a scene you stay invincible this long, so a waiting enemy can't hit you instantly.
const GRACE_TIME := 0.4

var direction := 0.0
var anim: StringName = &""


func enter(_msg := {}) -> void:
	var p: Player = actor
	direction = 0.0
	anim = &""
	p.hurtbox.invincible = true


func exit() -> void:
	var p: Player = actor
	p.get_tree().create_timer(GRACE_TIME).timeout.connect(_end_grace.bind(p))
	for action in Player.BUFFERED_ACTIONS:
		p.consume(action)  # forget presses made during the scene


func physics_update(delta: float) -> void:
	var p: Player = actor
	p.apply_gravity(delta)
	p.handle_run(direction, delta)
	p.move_and_slide()
	p.update_facing(direction)
	var want := anim
	if want == &"":
		if not p.is_on_floor():
			want = &"jump" if p.velocity.y < 0.0 else &"fall"
		else:
			want = &"run" if absf(p.velocity.x) > 10.0 else &"idle"
	if p.sprite.animation != want:
		p.play_anim(want)


func _end_grace(p: Player) -> void:
	if is_instance_valid(p) and not p.machine.is_in(&"Scripted") and not p.machine.is_in(&"Dead"):
		p.hurtbox.invincible = false
