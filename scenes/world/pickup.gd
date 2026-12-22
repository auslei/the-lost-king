class_name Pickup
extends Area2D
## Something an enemy dropped: Ashes, a shard, a rare shard or a sapphire. It falls to the
## floor and waits there; walk into it to collect it (that also saves).
## Not saved itself: leave, die or reload and uncollected drops are gone.
## Made in code (no scene file): Pickup.spawn(level, position, Pickup.Kind.ASHES, 30)

enum Kind { ASHES, SHARD, RARE_SHARD, RED_SAPPHIRE, BLUE_SAPPHIRE }

const RADIUS := 8.0
const FALL_GRAVITY := 900.0
## How far down we look for a floor. Nothing there = the enemy died over a pit.
const FLOOR_SEARCH := 800.0
const COLORS := {
	Kind.ASHES: Color(1.0, 0.55, 0.2),
	Kind.SHARD: Color(0.5, 0.8, 1.0),
	Kind.RARE_SHARD: Color(0.85, 0.5, 1.0),
	Kind.RED_SAPPHIRE: Color(1.0, 0.25, 0.3),
	Kind.BLUE_SAPPHIRE: Color(0.25, 0.4, 1.0),
}

## Picked up (Treasure listens, to remember it was taken).
signal collected

var kind := Kind.ASHES
var amount := 1
## Set = this pickup is a weapon lying on the ground (kind and amount are then ignored).
var weapon: Weapon
const WEAPON_GLOW := Color(1.0, 0.85, 0.4)
var _floor_y := 0.0
var _fall_speed := 0.0
var _time := 0.0


## Drops a pickup at `pos` (world position), moved `spread` px sideways unless a
## wall is in the way. It falls to the floor below. If there's no floor (a pit),
## the reward is given straight away instead and this returns null.
static func spawn(level: Node2D, pos: Vector2, what: Kind, how_many: int, spread := 0.0) -> Pickup:
	var space := level.get_world_2d().direct_space_state
	var side := pos + Vector2(spread, -8)
	if spread != 0.0 and not space.intersect_ray(PhysicsRayQueryParameters2D.create(pos + Vector2(0, -8), side, 1)).is_empty():
		side.x = pos.x  # a wall right there: drop under the body instead
	var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(side, side + Vector2(0, FLOOR_SEARCH), 1 | 32))  # world + platforms
	if hit.is_empty():
		give(what, how_many)
		return null
	var p := Pickup.new()
	p.kind = what
	p.amount = how_many
	p._floor_y = hit.position.y
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	shape.position = Vector2(0, -RADIUS)
	p.add_child(shape)
	p.collision_layer = 0
	p.collision_mask = 2  # only the player's body
	level.add_child(p)
	p.global_position = Vector2(side.x, pos.y)
	return p


## Puts the reward in your wallet (no saving: the caller decides when).
static func give(what: Kind, how_many: int) -> void:
	match what:
		Kind.ASHES: GameState.add_ashes(how_many)
		Kind.SHARD: GameState.shards += how_many
		Kind.RARE_SHARD: GameState.rare_shards += how_many
		Kind.RED_SAPPHIRE: GameState.sapphires["health"] += how_many
		Kind.BLUE_SAPPHIRE: GameState.sapphires["mana"] += how_many
	GameState.changed.emit()

## The physics frame the pickup chime last played (shared by all pickups).
static var _sound_frame := -1


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if global_position.y < _floor_y:  # still falling to the floor
		_fall_speed += FALL_GRAVITY * delta
		global_position.y = minf(global_position.y + _fall_speed * delta, _floor_y)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Ashes = a pulsing ember (like your death pile, smaller); shards = a glowing crystal;
## sapphires = a bigger cut gem.
func _draw() -> void:
	var pulse := 0.75 + 0.25 * sin(_time * 5.0)
	if weapon:
		# The weapon stands point-up in a soft gold glow.
		draw_circle(Vector2(0, -12), 13.0 * pulse, Color(WEAPON_GLOW, 0.18))
		draw_circle(Vector2(0, -12), 7.0 * pulse, Color(WEAPON_GLOW, 0.22))
		if weapon.sprite:
			draw_set_transform(Vector2(0, -2), -PI / 2.0)  # turned to point straight up
			draw_texture(weapon.sprite, Vector2(0, -weapon.sprite.get_height() / 2.0))
			draw_set_transform(Vector2.ZERO)
		return
	var c: Color = COLORS[kind]
	draw_circle(Vector2(0, -5), 7.0 * pulse, Color(c, 0.25))
	if kind == Kind.ASHES:
		draw_circle(Vector2(0, -5), 3.5 * pulse, Color(c, 0.7))
		draw_circle(Vector2(0, -5), 1.5, Color(1, 0.9, 0.6))
	elif kind == Kind.RED_SAPPHIRE or kind == Kind.BLUE_SAPPHIRE:
		draw_circle(Vector2(0, -6), 9.0 * pulse, Color(c, 0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(-4, -10), Vector2(4, -10), Vector2(6, -7),
				Vector2(0, 0), Vector2(-6, -7)]), c)
		draw_line(Vector2(-4, -7), Vector2(4, -7), Color(1, 1, 1, 0.6))
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(0, -11), Vector2(3, -5), Vector2(0, 0), Vector2(-3, -5)]), c)
		draw_line(Vector2(0, -10), Vector2(0, -1), Color(1, 1, 1, 0.7))


## The popup text, e.g. "+30 ashes" or "+2 rare shards".
static func text(what: Kind, how_many: int) -> String:
	var s := "s" if how_many > 1 else ""
	match what:
		Kind.SHARD: return "+%d shard%s" % [how_many, s]
		Kind.RARE_SHARD: return "+%d rare shard%s" % [how_many, s]
		Kind.RED_SAPPHIRE: return "+%d red sapphire%s" % [how_many, s]
		Kind.BLUE_SAPPHIRE: return "+%d blue sapphire%s" % [how_many, s]
	return "+%d ashes" % how_many


func _on_body_entered(body: Node) -> void:
	if not body is Player or body.health.is_dead():
		return
	if weapon:
		GameState.find_weapon(weapon.resource_path)
		collected.emit()
		GameState.save()
		queue_free()
		return
	give(kind, amount)
	collected.emit()  # before saving, so a listener's flags are saved too
	GameState.save()
	if Engine.get_physics_frames() != _sound_frame:  # several collected at once: one chime, not a pile
		_sound_frame = Engine.get_physics_frames()
		Sfx.play(body, Sfx.PICKUP)
	PopupText.spawn(body, text(kind, amount), COLORS[kind].lightened(0.3), Vector2(-24, -60 - 12 * kind))  # stacked by kind
	queue_free()
