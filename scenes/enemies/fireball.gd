extends Orb
## The Hell Beast's fireball. Works exactly like the ghost's Orb (hurts the
## player, blockable, a parry sends it back at double damage), but shows the
## fire-ball sprite instead of a drawn glow.

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	color = Color.WHITE  # Orb turns this gold when parried; we tint the sprite with it
	super._ready()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	sprite.flip_h = velocity.x > 0.0  # the art flies left; flip it when going right
	sprite.modulate = color


func _draw() -> void:
	pass  # the sprite is the picture; skip the Orb's drawn circles
