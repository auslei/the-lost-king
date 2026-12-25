class_name MapScreen
extends CanvasLayer
## The full-screen map, with the quest log as its second page. The game is paused while it's open.
## It is drawn from the level's real Ground tiles, and stays dark where you haven't been
## (Level marks the places, GameState remembers them).
##
## Keys: Tab / Select or Esc / B closes, Q / LB switches the page, arrows / stick look around.
## On phones: tap the page names and Close, drag to look around.
## Level opens it with MapScreen.open(level).

const GOLD := Color(1.0, 0.85, 0.4)
const FRAME := Color(0.62, 0.58, 0.48)  # like the HUD's thin frames
const GREY := Color(0.65, 0.65, 0.7)
const DARK := Color(0.035, 0.035, 0.055)
## How many world pixels one map pixel stands for (a 16 px tile = 2 map pixels).
const SCALE := 8
## The one tile without collision that is still rock: the inside of thick ground.
const HOLLOW_ROCK := Vector2i(8, 5)
## Dark cells added around the level on every side (more on top, for the sky over a peak).
const MARGIN := 1
const SKY_MARGIN := 6
## What the ground picture's colours mean (see scenes/fx/map.gdshader).
const ROCK := Color.RED
const LEDGE := Color.GREEN
const LADDER := Color.BLUE
## ...and how each is painted.
const COLORS := {
	"dark": DARK,
	"air": Color(0.13, 0.14, 0.19),
	"rock": Color(0.25, 0.23, 0.23),
	"edge": FRAME,
	"ledge": Color(0.5, 0.62, 0.42),
	"ladder": Color(0.6, 0.42, 0.27),
}
## Goal and arrow keep this far (map pixels) from the edge of the view.
const EDGE := 10.0

## How fast the arrows / stick move the map (screen pixels per second).
@export var scroll_speed := 240.0

var level: Level
## The part of the world the picture covers, in world pixels (whole explored cells).
var _area: Rect2
var _center: Vector2  # the world position in the middle of the view
var _closing := false
var _page: Control  # the framed box; holds _view, or the quest log
var _view: Control
var _ground: TextureRect
var _marks: Control
var _log: QuestLog  # null while the map page shows
var _legend: Control
var _map_tab: Button
var _log_tab: Button
var _quest_line: Label
var _hints: Label


## The knight must be in your hands: not in a scene, not dead. (Menus and the end screen
## pause the game, and a paused Level doesn't hear the button at all.)
static func can_open(on_level: Level) -> bool:
	var machine := on_level.player.machine
	return not CutsceneDirector.is_playing(on_level.get_tree()) \
			and not machine.is_in(&"Scripted") and not machine.is_in(&"Dead")


static func open(on_level: Level) -> MapScreen:
	var map := MapScreen.new()
	map.level = on_level
	on_level.add_child(map)
	return map


func _ready() -> void:
	add_to_group("map_screen")
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps working while the game is paused
	get_tree().paused = true
	_build()
	_ground.texture = ImageTexture.create_from_image(_bake_ground())
	(_ground.material as ShaderMaterial).set_shader_parameter("seen", ImageTexture.create_from_image(_bake_seen()))
	_look_at(level.player.global_position)
	_refresh()
	GameState.changed.connect(_refresh)  # another quest was chosen in the log
	Sfx.play_ui(self, Sfx.MENU_SELECT)


# ---------- What the map knows ----------

## Has the knight been near this place?
func is_seen(world_position: Vector2) -> bool:
	return GameState.explored.get(level.scene_file_path, {}).has(Level.cell_of(world_position))


## Where the followed quest leads (Vector2.INF = nowhere in this level).
func goal_position() -> Vector2:
	var marker_name := Quests.goal_marker(Quests.followed())
	if marker_name == "":
		return Vector2.INF
	var marker := level.get_node_or_null("Markers/" + marker_name) as Node2D
	return marker.global_position if marker else Vector2.INF


## True when the goal is outside the view, so an arrow points to it.
func goal_is_off_view() -> bool:
	var goal := goal_position()
	return goal != Vector2.INF and not _inner_view().has_point(_to_view(goal))


## The world position in the middle of the view.
func view_center() -> Vector2:
	return _center


## The ids of the shrines on the map: the ones you have been near.
func shown_shrines() -> Array:
	return _seen_shrines().map(func(s): return s.shrine_id)


func showing_log() -> bool:
	return _log != null


func _seen_shrines() -> Array:
	return get_tree().get_nodes_in_group("shrine").filter(
			func(s): return level.is_ancestor_of(s) and is_seen(s.global_position))


# ---------- Buttons ----------

## Hides the map. The game goes on once every button is let go, so the press that
## closed it doesn't also make the knight roll or switch weapon.
func close() -> void:
	_closing = true
	visible = false
	GameState.save()  # keeps the places explored so far


func show_log(on: bool) -> void:
	if on == showing_log():
		return
	if on:
		_log = QuestLog.new()  # a new one each time: it lists the quests of this moment
		_page.add_child(_log)
	else:
		_log.queue_free()
		_log = null
	Sfx.play_ui(self, Sfx.MENU_SELECT)
	_refresh()


## `_input` hears a button before Godot's own menu keys do. Tab would otherwise jump to
## the next button of the quest log instead of closing the map.
func _input(event: InputEvent) -> void:
	if _closing:
		return
	if event.is_action_pressed("open_map") or event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("map_page"):
		show_log(not showing_log())
	elif event is InputEventScreenDrag and not showing_log():
		_look_at(_center - event.relative * SCALE)  # the map follows the finger
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _closing:
		if not Input.is_anything_pressed():
			get_tree().paused = false
			queue_free()
		return
	var push := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if push != Vector2.ZERO and not showing_log():
		_look_at(_center + push * scroll_speed * SCALE * delta)


# ---------- Pictures (made once, when the map opens) ----------

## The level's ground: 2 x 2 pixels per tile. The colours are orders for the map shader.
func _bake_ground() -> Image:
	var b := level.bounds
	var first := Level.cell_of(b.position) - Vector2i(MARGIN, SKY_MARGIN)
	var last := Level.cell_of(b.end) + Vector2i(MARGIN, MARGIN)
	_area = Rect2(first * Level.EXPLORE_CELL, (last - first + Vector2i.ONE) * Level.EXPLORE_CELL)
	var picture := Image.create_empty(int(_area.size.x) / SCALE, int(_area.size.y) / SCALE, false, Image.FORMAT_RGB8)
	var ground := level.ground
	var corner := Vector2i(_to_picture(ground.global_position))
	var shapes := {}  # which tile of the sheet -> the parts of its 2 x 2 pixels that are rock
	for cell in ground.get_used_cells():
		var tile := ground.get_cell_atlas_coords(cell)
		if not shapes.has(tile):
			shapes[tile] = _rock_in(ground.get_cell_tile_data(cell), tile)
		for part: Rect2i in shapes[tile]:
			picture.fill_rect(Rect2i(corner + cell * 2 + part.position, part.size), ROCK)
	for piece in level.get_children():
		if piece is OneWayPlatform:
			_fill(picture, Rect2(piece.global_position, Vector2(piece.width_tiles * 16, SCALE)), LEDGE)
		elif piece is Ladder:
			for y in range(0, int(piece.height()), SCALE * 2):  # every other line: rungs
				_fill(picture, Rect2(piece.global_position + Vector2(-8, y), Vector2(16, SCALE)), LADDER)
	# Last, over everything: secrets that are still closed look like plain rock.
	for piece in level.get_children():
		if piece is SecretCover and not piece._lifting:
			_fill(picture, Rect2(piece.global_position, piece.size), ROCK)
		elif piece is BreakableWall:
			_fill(picture, Rect2(piece.global_position, piece.size_tiles * 16), ROCK)
		elif piece is Rockfall and not piece.is_queued_for_deletion():
			_fill(picture, Rect2(piece.global_position, piece.size_tiles * Rockfall.TILE), ROCK)
		elif piece is GuardGate and not piece.is_opening():
			_fill(picture, Rect2(piece.global_position - Vector2(GuardGate.WIDTH / 2.0, piece.gate_height), Vector2(GuardGate.WIDTH, piece.gate_height)), ROCK)
		elif piece is Barricade:
			_fill(picture, Rect2(piece.global_position - Vector2(piece.size.x / 2.0, piece.size.y), piece.size), ROCK)
	return picture


## Which of a tile's four map pixels are rock (slopes: only some).
func _rock_in(tile: TileData, sheet_position: Vector2i) -> Array[Rect2i]:
	if sheet_position == HOLLOW_ROCK:
		return [Rect2i(0, 0, 2, 2)]
	var parts: Array[Rect2i] = []
	for i in tile.get_collision_polygons_count(0):  # a tile without collision (grass blades) has none
		var shape := tile.get_collision_polygon_points(0, i)
		for x in 2:
			for y in 2:
				# Tile shapes are measured from the tile's middle.
				if Geometry2D.is_point_in_polygon(Vector2(x * 8 - 4, y * 8 - 4), shape):
					parts.append(Rect2i(x, y, 1, 1))
	return [Rect2i(0, 0, 2, 2)] if parts.size() == 4 else parts


## The explored cells, one pixel each: white = seen.
func _bake_seen() -> Image:
	var first := Level.cell_of(_area.position)
	var size := Vector2i(_area.size) / Level.EXPLORE_CELL
	var picture := Image.create_empty(size.x, size.y, false, Image.FORMAT_L8)
	for cell: Vector2i in GameState.explored.get(level.scene_file_path, {}):
		if Rect2i(first, size).has_point(cell):
			picture.set_pixelv(cell - first, Color.WHITE)
	return picture


func _fill(picture: Image, world: Rect2, color: Color) -> void:
	picture.fill_rect(Rect2i(_to_picture(world.position), world.size / SCALE), color)


func _to_picture(world: Vector2) -> Vector2:
	return ((world - _area.position) / SCALE).floor()


# ---------- The view ----------

## Moves the middle of the view, but never out of the level.
func _look_at(world: Vector2) -> void:
	_center = world.clamp(level.bounds.position, level.bounds.end - Vector2.ONE)
	_place()


func _place() -> void:
	_ground.position = _to_view(_area.position)
	_marks.queue_redraw()


## World position -> pixels from the view's top-left corner.
func _to_view(world: Vector2) -> Vector2:
	return ((world - _center) / SCALE + _view.size / 2.0).round()


## The view without its rim: the goal's `!` fits inside it whole.
func _inner_view() -> Rect2:
	return Rect2(Vector2.ZERO, _view.size).grow(-EDGE)


## Shows the right page, and what the followed quest asks.
func _refresh() -> void:
	var on_log := showing_log()
	_view.visible = not on_log
	_legend.modulate.a = 0.0 if on_log else 1.0  # keeps its place, so nothing jumps
	_map_tab.add_theme_color_override("font_color", GREY if on_log else GOLD)
	_log_tab.add_theme_color_override("font_color", GOLD if on_log else GREY)
	var id := Quests.followed()
	_quest_line.text = "" if id == "" else "%s   %s" % [Quests.find(id).title, Quests.step_text(id)]
	if TouchControls.touch_screen():
		_hints.text = "Tap a quest to follow it" if on_log else "Drag to look around"
	elif on_log:
		_hints.text = "Up/Down  Choose     Enter/A  Follow     Q/LB  Map     Tab/Select  Close"
	else:
		_hints.text = "Arrows/Stick  Look around     Q/LB  Quests     Tab/Select  Close"
	_marks.queue_redraw()


func _draw_marks() -> void:
	for shrine in _seen_shrines():
		draw_icon(_marks, "shrine", _to_view(shrine.global_position))
	var goal := goal_position()
	if goal_is_off_view():
		var inner := _inner_view()
		var at := _to_view(goal).clamp(inner.position, inner.end)
		# Turned so that the arrow's "right" is the way to the goal.
		_marks.draw_set_transform(at, (_to_view(goal) - at).angle())
		_marks.draw_colored_polygon([Vector2(8, 0), Vector2(-5, -7), Vector2(-5, 7)], Color.BLACK)
		_marks.draw_colored_polygon([Vector2(6, 0), Vector2(-4, -5), Vector2(-4, 5)], GOLD)
		_marks.draw_set_transform(Vector2.ZERO)
	elif goal != Vector2.INF:
		draw_icon(_marks, "goal", _to_view(goal))
	draw_icon(_marks, "you", _to_view(level.player.global_position))


## One small map sign, standing on the point `at`. The legend uses the same ones.
static func draw_icon(on: CanvasItem, kind: String, at: Vector2) -> void:
	match kind:
		"you":  # a white diamond
			for r in [[4.5, Color.BLACK], [3.0, Color.WHITE]]:
				var mid := at + Vector2(0, -3)
				on.draw_colored_polygon([mid + Vector2(0, -r[0]), mid + Vector2(r[0], 0), mid + Vector2(0, r[0]), mid + Vector2(-r[0], 0)], r[1])
		"shrine":  # a pale blue flame
			on.draw_colored_polygon([at + Vector2(0, -10), at + Vector2(4.5, -3), at + Vector2(2.5, 1), at + Vector2(-2.5, 1), at + Vector2(-4.5, -3)], Color.BLACK)
			on.draw_colored_polygon([at + Vector2(0, -8), at + Vector2(3, -3), at + Vector2(1.5, 0), at + Vector2(-1.5, 0), at + Vector2(-3, -3)], Color(0.5, 0.8, 1.0))
		"goal":  # the gold "!" of the quest givers, smaller
			on.draw_rect(Rect2(at + Vector2(-2, -11), Vector2(4, 12)), Color.BLACK)
			on.draw_rect(Rect2(at + Vector2(-1, -10), Vector2(2, 6)), GOLD)
			on.draw_rect(Rect2(at + Vector2(-1, -2), Vector2(2, 2)), GOLD)


# ---------- Building the screen ----------

func _build() -> void:
	var back := ColorRect.new()  # hides the game and the HUD
	back.color = DARK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var column := VBoxContainer.new()  # page names, page, quest, keys
	column.theme = Theme.new()
	column.theme.default_font_size = 8
	column.add_theme_constant_override("separation", 3)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	add_child(column)

	var top := HBoxContainer.new()
	column.add_child(top)
	_map_tab = _add_button(top, "Map", show_log.bind(false))
	_log_tab = _add_button(top, "Quests", show_log.bind(true))
	_legend = HBoxContainer.new()
	_legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_legend.alignment = BoxContainer.ALIGNMENT_END
	top.add_child(_legend)
	for sign_and_name in [["you", "You"], ["shrine", "Shrine"], ["goal", "Quest"]]:
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(12, 12)
		icon.draw.connect(func(): draw_icon(icon, sign_and_name[0], Vector2(6, icon.size.y / 2.0 + 4)))
		_legend.add_child(icon)
		_add_label(_legend, sign_and_name[1] + "  ", GREY)
	if TouchControls.touch_screen():
		_add_button(top, "Close", close)

	_page = Control.new()
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_page)
	_view = Control.new()
	_view.clip_contents = true
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.resized.connect(_place)
	_page.add_child(_view)
	_ground = TextureRect.new()
	var colors := ShaderMaterial.new()
	colors.shader = preload("res://scenes/fx/map.gdshader")
	for part in COLORS:
		colors.set_shader_parameter(part, COLORS[part])
	_ground.material = colors
	_view.add_child(_ground)
	_marks = Control.new()
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.draw.connect(_draw_marks)
	_view.add_child(_marks)
	var frame := ReferenceRect.new()  # a thin line around the page
	frame.editor_only = false
	frame.border_color = FRAME
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.add_child(frame)

	_quest_line = _add_label(column, "", GOLD)
	_quest_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hints = _add_label(column, "", GREY)


## A button to tap (or click). Keys never select it: the arrows move the map instead.
func _add_button(box: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(48, 20)
	b.pressed.connect(action)
	box.add_child(b)
	return b


func _add_label(box: Control, text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l
