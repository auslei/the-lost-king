class_name Orb
extends Node2D
## A slow glowing projectile. Hurts the player; vanishes on walls/floor.
## Parried (perfect block) → flies back at double damage and hurts enemies instead.

const LIFETIME := 5.0
const ENEMY_HURTBOX := 16
const WORLD := 1
## Its colour once the knight has parried it.
const PARRIED := Color(1.0, 0.85, 0.3)

var velocity := Vector2.ZERO
var color := Color(0.6, 0.9, 1.0)
var _damage := 0.0
var _age := 0.0
## True between being parried and flying back (that "landing" must not destroy us).
var _parried := false

@onready var hitbox: Hitbox = $Hitbox


func setup(start: Vector2, start_velocity: Vector2, damage: float) -> void:
	position = start
	velocity = start_velocity
	_damage = damage


func _ready() -> void:
	hitbox.landed.connect(_on_landed)
	hitbox.body_entered.connect(func(_body): queue_free())  # hit a wall or the floor
	hitbox.activate(_damage)


func _on_landed(_hurtbox: Hurtbox) -> void:
	if not _parried:
		queue_free()


func _physics_process(delta: float) -> void:
	position += velocity * delta
	_age += delta
	if _age >= LIFETIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 5.0, Color(color, 0.35))
	draw_circle(Vector2.ZERO, 3.0, color)
	draw_circle(Vector2.ZERO, 1.5, Color.WHITE)


## Called by the player's parry: fly back, now hurting enemies, at double damage.
## (The parry switches our hitbox off first, so we switch it on again next frame.)
func on_parried() -> void:
	_parried = true
	velocity = -velocity * 1.5
	color = PARRIED
	_age = 0.0
	hitbox.collision_mask = ENEMY_HURTBOX | WORLD
	_reflect.call_deferred()


func _reflect() -> void:
	_parried = false
	hitbox.activate(_damage * 2.0)
