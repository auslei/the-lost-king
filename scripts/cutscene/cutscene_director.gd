class_name CutsceneDirector
extends Node
## Plays a Cutscene on the real level with the real knight.
## While it runs, the player is in the "Scripted" state: buttons do nothing,
## the director walks and poses the knight. When the scene ends it sets the
## cutscene's flag, saves, and hands control back once E / accept is let go
## (so the press that closed the last line doesn't also start something).
##
## Steps (use with `await`): say, wait, walk, pose, face, fade_in.
## If the cutscene has a `partner` (an NPC), the knight first steps beside them.

signal finished

var level: Level
var player: Player
var cutscene: Cutscene
var _box: DialogueBox
var _black: ColorRect


## Starts `scene` unless another one is already playing. Returns the director (or null).
static func run(on_level: Level, scene: Cutscene) -> CutsceneDirector:
	if on_level.get_tree().get_first_node_in_group("cutscene") != null:
		return null
	var d := CutsceneDirector.new()
	d.level = on_level
	d.player = on_level.player
	d.cutscene = scene
	on_level.add_child(d)
	return d


static func is_playing(tree: SceneTree) -> bool:
	return tree.get_first_node_in_group("cutscene") != null


func _ready() -> void:
	add_to_group("cutscene")
	player.machine.change_to(&"Scripted")
	_play.call_deferred()


## A walk that makes no progress for this many frames gives up (something is in the way).
const STUCK_FRAMES := 15


func _play() -> void:
	if cutscene.partner:
		var px := cutscene.partner.global_position.x
		var side := signf(player.global_position.x - px)
		var distance: float = cutscene.partner.get("talk_distance") if "talk_distance" in cutscene.partner else 28.0
		await walk(player, px + (side if side != 0.0 else 1.0) * distance)
		face(player, px)
	await cutscene.play(self)
	if cutscene.once_flag != "":
		GameState.set_flag(cutscene.once_flag)
		GameState.save()
	if _box:
		_box.queue_free()
	while Input.is_action_pressed("interact") or Input.is_action_pressed("ui_accept"):
		await get_tree().process_frame
	if player.machine.is_in(&"Scripted"):
		player.machine.change_to(&"Move")
	finished.emit()
	queue_free()


# ---------- Steps ----------

## Show a line and wait until the player presses on.
func say(speaker: String, text: String) -> void:
	if _box == null:
		_box = DialogueBox.new()
		add_child(_box)
	_box.show_line(speaker, text)
	await _box.advanced


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## Walk the knight to x (world position) and stop. Gives up if blocked,
## so a wall or an enemy in the way can never freeze the game.
func walk(actor: Player, x: float) -> void:
	var s := _scripted(actor)
	var stuck := 0
	while absf(actor.global_position.x - x) > 3.0 and stuck < STUCK_FRAMES:
		var before := actor.global_position.x
		s.direction = signf(x - actor.global_position.x)
		await get_tree().physics_frame
		stuck = stuck + 1 if absf(actor.global_position.x - before) < 0.5 else 0
	s.direction = 0.0


## Hold one of the knight's animations (e.g. &"block"), or &"" to go back to idle/run.
func pose(actor: Player, anim: StringName) -> void:
	_scripted(actor).anim = anim


## Turn the knight towards x.
func face(actor: Player, x: float) -> void:
	actor.update_facing(signf(x - actor.global_position.x))


## Start from a black screen and fade the world in.
func fade_in(seconds: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_black)
	var tween := create_tween()
	tween.tween_property(_black, "modulate:a", 0.0, seconds)
	await tween.finished
	layer.queue_free()


func box() -> DialogueBox:
	return _box


func _scripted(actor: Player) -> State:
	return actor.machine.get_node("Scripted")
