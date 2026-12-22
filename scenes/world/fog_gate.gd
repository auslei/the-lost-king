class_name FogGate
extends Node2D
## A wall of fog in front of a boss. Stand at it and press E to walk through
## (one way: from its left side, or from its right if `from_right` is on). That wakes the boss. You can't go back until
## the boss is dead; once it's beaten the gate is gone for good.

## The boss behind this gate.
@export var boss: Boss
## How far past the gate you appear when walking through.
@export var step_through := 32.0
## On = you come to this gate from its right side and the boss is on its left.
@export var from_right := false
## How tall the unseen wall in the fog is (px, up from the floor). Keep it inside the room:
## a wall taller than the room pokes into the floor above.
@export var wall_height := 400.0
## The look of the veil of mist.
@export var veil_color := Color(1.0, 0.92, 0.7, 0.9)
@export var veil_width := 28.0
@export var veil_height := 192.0

@onready var zone: Area2D = $Zone
@onready var prompt: Label = $Prompt

var _player: Player
var _time := 0.0


func _ready() -> void:
	prompt.text = TouchControls.prompt(prompt.text)  # "Stick up" on phones
	if boss == null or not is_instance_valid(boss) or boss.boss_id in GameState.defeated_bosses:
		queue_free()  # boss already beaten: no fog
		return
	# The wall is as tall as asked; the spot where you press the button is on the side you come from.
	var wall: CollisionShape2D = $Wall/Shape
	wall.shape = wall.shape.duplicate()
	wall.shape.size.y = wall_height
	wall.position.y = -wall_height / 2.0
	if from_right:
		$Zone/Shape.position.x = absf($Zone/Shape.position.x)
	prompt.visible = false
	zone.body_entered.connect(_on_body_entered)
	zone.body_exited.connect(_on_body_exited)
	boss.died.connect(queue_free)


func _physics_process(_delta: float) -> void:
	prompt.visible = _player != null and _player.machine.is_in(&"Move")
	if _player and _player.machine.is_in(&"Move") and Input.is_action_just_pressed("interact"):
		enter()


## Move the player through and start the fight.
func enter() -> void:
	var p := _player if _player else get_tree().get_first_node_in_group("player")
	p.global_position.x = global_position.x + (-step_through if from_right else step_through)
	prompt.visible = false
	_player = null
	boss.wake()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## A veil of slowly rising golden mist: thick in the middle, fading out to the sides
## and towards the top. Drawn as small see-through squares that brighten and dim in waves.
func _draw() -> void:
	var half := veil_width / 2.0
	for x in range(-int(half), int(half), 2):
		var from_middle := 1.0 - absf(x + 1.0) / half  # 1 in the middle, 0 at the edge
		for y in range(0, int(veil_height), 4):
			var wave := sin(y * 0.09 - _time * 2.0 + x * 0.6) * 0.5 + 0.5
			var up := 1.0 - y / veil_height  # fades out towards the top
			var alpha := from_middle * (0.4 + 0.45 * wave) * (0.35 + 0.65 * up)
			draw_rect(Rect2(x + sin(_time * 1.5 + y * 0.05) * 2.0, -y - 4, 2, 4), Color(veil_color, alpha * veil_color.a))


func _on_body_entered(body: Node) -> void:
	if body is Player:
		_player = body
		prompt.visible = true


func _on_body_exited(body: Node) -> void:
	if body == _player:
		_player = null
		prompt.visible = false
