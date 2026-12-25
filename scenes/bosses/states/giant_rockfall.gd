extends "res://scenes/bosses/states/giant_slam.gd"
## Phase 2 only: a slam that shakes rocks loose. Red marks show where they will land:
## the first right where the knight stands, the others spread out to both sides of him.


## The size of a rock at scale 1 (px, from the middle to the edge): see boulder.tscn.
const ROCK_RADIUS := 5.0


func enter(msg := {}) -> void:
	super(msg)
	var e: HornedGiant = actor
	e.rockfall_wait = e.rockfall_cooldown / e.tempo()


func _landed(e: HornedGiant) -> void:
	var p := e.player()
	if p == null:
		return
	Sfx.play(e, Sfx.CRUMBLE, 0.8)
	var marks := 0
	# 0, then one step right, one left, two right, two left... A spot inside or behind a wall, or
	# past an edge, is skipped, so beside a wall the rocks simply reach further the other way.
	for i in e.rock_count * 2:
		if marks >= e.rock_count:
			return
		var steps := ceili(i / 2.0) * (1 if i % 2 == 1 else -1)
		var spot := _floor_at(e, p.global_position.x + steps * e.rock_spacing)
		if spot == Vector2.INF:
			continue
		marks += 1
		var mark := RockWarning.spawn(e.get_parent(), spot, e.rock_warning_time, e.rock_height, e.rock_damage, e.rock_scale)
		e.died.connect(mark.cancel)


## The floor of the arena at this x, or Vector2.INF if there is a wall in between or no floor.
func _floor_at(e: HornedGiant, x: float) -> Vector2:
	var space := e.get_world_2d().direct_space_state
	var from := Vector2(e.global_position.x, e.global_position.y - 20.0)
	var above := Vector2(x, from.y)
	if not space.intersect_ray(PhysicsRayQueryParameters2D.create(from, above, 1)).is_empty():
		return Vector2.INF  # a wall
	# Close beside a wall, move off it by the rock's width: a rock that touches the wall breaks high up.
	var room := ROCK_RADIUS * e.rock_scale + 2.0
	for side: float in [-1.0, 1.0]:
		var wall := space.intersect_ray(PhysicsRayQueryParameters2D.create(above, above + Vector2(side * room, 0), 1))
		if not wall.is_empty():
			above.x = wall.position.x - side * room
	var down := space.intersect_ray(PhysicsRayQueryParameters2D.create(above, above + Vector2(0, 40), 1))
	return down.get("position", Vector2.INF)
