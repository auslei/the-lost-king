@tool
class_name Chest
extends Node2D
## A treasure chest. Stand at it and press interact (Up / E, pad Y) to open it:
## the loot spills out onto the floor as pickups (scenes/world/pickup.gd).
## Its position is its BOTTOM-MIDDLE: put it on the floor.
## Opening sets the GameState flag "chest:<once_id>" and saves, so it stays open
## and empty for good. Loot you leave lying there is gone after a reload.

## Unique name, e.g. "crypt_chest". Required: without it the chest is not placed.
@export var once_id := ""
## What is inside. Anything left at 0 is not in the chest.
@export var ashes := 0
@export var shards := 0
@export var rare_shards := 0
@export var red_sapphires := 0
@export var blue_sapphires := 0
## A weapon file (.tres) inside, if any. Already carried? Then it is left out.
@export var weapon: Weapon
## The picture: 2 frames side by side (closed, then open). Empty = drawn in code.
@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
## How far apart (px) the pickups land, so they don't lie on top of each other.
@export var spill_spread := 14.0

## Has it been opened (now, or in an earlier play session)?
var opened := false

var _player: Player


func _ready() -> void:
	if Engine.is_editor_hint():
		return  # in the editor it is only a picture
	var prompt: Label = $Prompt
	prompt.text = TouchControls.prompt(prompt.text)  # "Stick up" on phones
	prompt.visible = false
	if once_id == "":
		# Without an id it can't be remembered, so it would pay out again on every load.
		push_error("Chest '%s' has no once_id: not placed" % name)
		queue_free()
		return
	opened = GameState.has_flag(flag())
	$Zone.body_entered.connect(_on_body_entered)
	$Zone.body_exited.connect(_on_body_exited)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var can := _player != null and _can_open()
	$Prompt.visible = can
	if can and Input.is_action_just_pressed("interact"):
		open()


## Only a closed chest, and only when the knight is free (not mid-swing, rolling or hurt).
func _can_open() -> bool:
	return not opened and _player.machine.is_in(&"Move") and _player.is_on_floor()


func flag() -> String:
	return "chest:" + once_id


## Opens the lid and spills the loot. Does nothing if it is already open.
func open() -> void:
	if opened:
		return
	opened = true
	queue_redraw()
	Sfx.play(self, Sfx.FOUND)
	GameState.set_flag(flag())
	# A weapon goes straight into the knight's hands (the HUD shows the "found" banner).
	# It is not left on the floor: a pickup is lost if the game is closed before it is
	# touched, and the chest would stay open and empty.
	if weapon and not weapon.resource_path in GameState.found_weapons:
		GameState.find_weapon(weapon.resource_path)
	# One pickup per kind of loot that is really in here, landing left, right, further left...
	# (No floor below? Then Pickup.spawn pays it straight away.)
	var count := 0
	for entry in [[Pickup.Kind.ASHES, ashes], [Pickup.Kind.SHARD, shards], [Pickup.Kind.RARE_SHARD, rare_shards],
			[Pickup.Kind.RED_SAPPHIRE, red_sapphires], [Pickup.Kind.BLUE_SAPPHIRE, blue_sapphires]]:
		if entry[1] > 0:
			var side := -1 if count % 2 == 0 else 1
			Pickup.spawn(get_parent(), global_position, entry[0], entry[1], side * (count / 2 + 1) * spill_spread)
			count += 1
	GameState.save()  # the chest is open for good, even if you quit right now


## Closed: a wooden box with iron bands and a lock. Open: the lid stands up
## behind it and you see the dark inside.
func _draw() -> void:
	if texture:
		var w := texture.get_width() / 2.0
		var h := float(texture.get_height())
		draw_texture_rect_region(texture, Rect2(-w / 2.0, -h, w, h), Rect2(w if opened else 0.0, 0, w, h))
		return
	var wood := Color(0.36, 0.25, 0.16)
	var dark_wood := Color(0.24, 0.16, 0.1)
	var iron := Color(0.32, 0.33, 0.36)
	draw_rect(Rect2(-14, -12, 28, 12), wood)  # the box
	if opened:
		draw_rect(Rect2(-13, -20, 26, 7), dark_wood)  # inside of the raised lid
		draw_rect(Rect2(-14, -21, 28, 2), iron)  # the lid's top edge
		draw_rect(Rect2(-12, -13, 24, 3), Color(0.06, 0.05, 0.05))  # the dark inside
	else:
		draw_rect(Rect2(-14, -20, 28, 8), dark_wood)  # the lid, shut
		draw_rect(Rect2(-14, -13, 28, 2), iron)  # band where lid meets box
		draw_rect(Rect2(-2, -14, 4, 5), Color(0.62, 0.52, 0.28))  # the lock
	for x in [-11, 8]:
		draw_rect(Rect2(x, -20 if not opened else -12, 3, 20 if not opened else 12), iron)  # upright bands
	draw_rect(Rect2(-14, -1, 28, 1), dark_wood)  # shadow line at the floor


func _on_body_entered(body: Node) -> void:
	if body is Player:
		_player = body


func _on_body_exited(body: Node) -> void:
	if body == _player:
		_player = null
