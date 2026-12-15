class_name FireTrail
extends Hitbox
## A patch of fire left by the Hellcat's charge. Burns anyone standing in it
## every `tick` seconds, then dies down. Made in code: FireTrail.spawn(level, pos, damage, life)

const WIDTH := 20.0

var life := 3.0
var _age := 0.0
var _tick_left := 0.0
var _burn_damage := 8.0
var _tick := 0.5


static func spawn(level: Node, pos: Vector2, damage: float, seconds: float, tick := 0.5) -> FireTrail:
	var fire := FireTrail.new()
	fire.unblockable = true
	fire._tick = tick
	fire._burn_damage = damage
	fire.life = seconds
	fire.collision_layer = 0
	fire.collision_mask = 8  # the player's hurtbox
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(WIDTH, 14)
	shape.shape = rect
	shape.position = Vector2(0, -7)
	fire.add_child(shape)
	fire.position = pos
	level.add_child(fire)
	return fire


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	_tick_left -= delta
	if _tick_left <= 0.0:
		_tick_left = _tick
		activate(_burn_damage)  # switching on again lets it burn the same target again
	super(delta)
	queue_redraw()


## Flickering flames that shrink as the fire dies.
func _draw() -> void:
	var strength := 1.0 - _age / life
	for i in 3:
		var x := (i - 1) * 6.0
		var h := (8.0 + 4.0 * sin(_age * 18.0 + i * 2.0)) * strength
		draw_rect(Rect2(x - 3, -h, 6, h), Color(1.0, 0.45, 0.1, 0.8 * strength))
		draw_rect(Rect2(x - 1.5, -h * 0.6, 3, h * 0.6), Color(1.0, 0.85, 0.3, strength))
