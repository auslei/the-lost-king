extends Orb
## A thrown dagger (the Twin Daggers' skill). Flies straight, hurts the first
## mob it touches, and vanishes on a mob, on a wall, or after `max_range`.
## Moving and hitting come from Orb; this adds the range and the look.

## How far it flies before it vanishes (px). Set by the thrower (Player.knife_range).
var max_range := 240.0
var _flown := 0.0


func _ready() -> void:
	super()
	add_to_group("player_knife")


func _physics_process(delta: float) -> void:
	_flown += velocity.length() * delta
	# Gone at the end of its range, and when a cutscene starts (nothing gets hurt mid-scene).
	if _flown >= max_range or CutsceneDirector.is_playing(get_tree()):
		queue_free()
		return
	super(delta)


func _draw() -> void:
	var dir := signf(velocity.x) if velocity.x != 0.0 else 1.0
	draw_line(Vector2(-6 * dir, 0), Vector2(-2 * dir, 0), Color(0.45, 0.3, 0.2), 2.0)  # handle
	draw_line(Vector2(-2 * dir, 0), Vector2(5 * dir, 0), color, 2.0)                    # blade
	draw_line(Vector2(3 * dir, 0), Vector2(7 * dir, 0), Color.WHITE, 1.0)               # bright tip
