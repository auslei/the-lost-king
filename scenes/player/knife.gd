extends Orb
## A thrown dagger (the Twin Daggers' skill). Flies straight, hurts the first
## mob it touches, and vanishes on a mob or a wall. Everything else (moving,
## hitting, the lifetime) comes from Orb; this only changes the look.

func _ready() -> void:
	super()
	add_to_group("player_knife")


func _draw() -> void:
	var dir := signf(velocity.x) if velocity.x != 0.0 else 1.0
	draw_line(Vector2(-6 * dir, 0), Vector2(-2 * dir, 0), Color(0.45, 0.3, 0.2), 2.0)  # handle
	draw_line(Vector2(-2 * dir, 0), Vector2(5 * dir, 0), color, 2.0)                    # blade
	draw_line(Vector2(3 * dir, 0), Vector2(7 * dir, 0), Color.WHITE, 1.0)               # bright tip
