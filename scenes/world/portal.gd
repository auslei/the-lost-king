@tool
class_name Portal
extends Area2D
## The gate at the end of a stage: a stone arch filled with slowly turning light.
## Stand in it and press interact (Up / E, pad Y, stick up). It asks first; "yes" ends the
## stage and shows the end screen. For now that screen says the next stage is coming soon.
##
## With a `keeper`, the gate only works once he has given you his quest: until then, trying it
## makes him speak. The question also names the quests you would leave unfinished.
##
## Its position is the BOTTOM-MIDDLE (where the knight stands). Drawn in code, so it shows
## in the editor too.

## The flag saved when the knight steps through.
@export var done_flag := "stage1_done"
## Who guards the gate (an Npc with a `quest`). Empty = the gate always works.
@export var keeper: Npc
## The arch: how wide and tall the opening is (px).
@export var opening := Vector2(34, 62):
	set(value):
		opening = value
		queue_redraw()
@export var stone_color := Color(0.33, 0.31, 0.3)
@export var stone_light := Color(0.52, 0.49, 0.44)
@export var glow_color := Color(1.0, 0.86, 0.5)

@onready var prompt: Label = $Prompt

var _player: Player
var _time := 0.0
## Tells us whether the portal is on screen: the light is only redrawn while it can be seen.
var _seen: VisibleOnScreenNotifier2D


func _ready() -> void:
	if Engine.is_editor_hint():
		return  # a still picture in the editor
	_seen = VisibleOnScreenNotifier2D.new()
	_seen.rect = Rect2(-opening.x, -opening.y - 24.0, opening.x * 2.0, opening.y + 24.0)
	add_child(_seen)
	prompt.text = TouchControls.prompt(prompt.text)  # "Stick up" on phones
	prompt.visible = false
	body_entered.connect(func(b): if b is Player: _player = b)
	body_exited.connect(func(b): if b == _player: _player = null)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var free := _player != null and _player.machine.is_in(&"Move") and _player.is_on_floor() \
			and not get_tree().paused and not CutsceneDirector.is_playing(get_tree())
	prompt.visible = free
	if free and Input.is_action_just_pressed("interact"):
		enter()


## Asks "step through?". Yes ends the stage; no changes nothing.
## Returns null, and lets the keeper speak, while his quest is still waiting.
func enter() -> ConfirmMenu:
	var level := _find_level()
	if level == null:
		return null
	if keeper and Quests.is_waiting(keeper.quest):
		keeper.talk()
		return null
	var ask := ConfirmMenu.open(level, _question(), StoryText.PORTAL_YES, StoryText.PORTAL_NO)
	ask.chosen.connect(func(yes: bool):
		if yes:
			ask.keep_paused = true  # the end screen pauses the game itself
			Sfx.play_ui(self, Sfx.PORTAL)  # a menu-style sound: it plays while the game is paused
			GameState.set_flag(done_flag)  # the end screen saves
			EndScreen.open(level, StoryText.STAGE_END))
	return ask


## The usual question, plus the open quests. The keeper's own quest is left out: it goes on
## beyond the gate.
func _question() -> String:
	var open := Quests.active()
	if keeper:
		open.erase(keeper.quest)
	if open.is_empty():
		return StoryText.PORTAL_QUESTION
	var text := StoryText.PORTAL_QUESTION + "\n\n" + StoryText.PORTAL_UNFINISHED
	for id in open:
		text += "\n- " + Quests.find(id).title
	return text


func _find_level() -> Level:
	var n: Node = get_parent()
	while n and not n is Level:
		n = n.get_parent()
	return n


func _process(delta: float) -> void:
	if _seen == null or not _seen.is_on_screen():
		return
	_time += delta
	queue_redraw()


## Two stone posts and a round top, with a pool of light inside that turns and breathes.
func _draw() -> void:
	var w := opening.x
	var h := opening.y
	var half := w / 2.0
	var post := 7.0
	# The light: rows of see-through strips, brightest in the middle, in slow waves.
	for y in range(0, int(h), 2):
		var up := y / h  # 0 at the floor, 1 at the top
		# The opening narrows into a round top over its last third.
		var narrow := 1.0 if up < 0.66 else sqrt(maxf(1.0 - pow((up - 0.66) / 0.34, 2.0), 0.0))
		var reach := half * narrow
		for x in range(-int(reach), int(reach), 2):
			var from_middle := 1.0 - absf(x + 1.0) / maxf(half, 1.0)
			var wave := sin(y * 0.22 + _time * 2.2 + sin(x * 0.35 + _time * 1.3) * 1.8) * 0.5 + 0.5
			var alpha := 0.25 + 0.5 * wave * from_middle + 0.2 * from_middle
			draw_rect(Rect2(x, -y - 2, 2, 2), Color(glow_color, alpha))
	# The posts.
	for side: float in [-1.0, 1.0]:
		var x0: float = side * half - (post if side < 0.0 else 0.0)
		draw_rect(Rect2(x0, -h * 0.7, post, h * 0.7), stone_color)
		draw_rect(Rect2(x0 if side < 0.0 else x0 + post - 2.0, -h * 0.7, 2, h * 0.7), stone_light)
		draw_rect(Rect2(x0 - 1.0, -4, post + 2.0, 4), stone_light)  # foot stone
	# The round top: blocks along a half ring.
	var steps := 14
	for i in steps + 1:
		var a := PI * i / steps
		var centre := Vector2(-cos(a) * (half + post / 2.0), -h * 0.68 - sin(a) * (h * 0.32 + post / 2.0))
		draw_rect(Rect2(centre - Vector2(4, 4), Vector2(8, 8)), stone_color if i % 2 == 0 else stone_light)
	draw_rect(Rect2(-4, -h - post - 5.0, 8, 8), stone_light)  # keystone
