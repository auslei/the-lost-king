extends SceneTree
## Turns Nano Banana sprite sheets (made by tools/nb_gen.py) into game-ready knight strips.
## Run: Godot --headless --path . -s res://tools/nb_strips.gd
##
## For each sheet: cut the grid into frames, remove the flat background, shrink every frame
## by the same amount (so the sheet's tallest pose is the height set in STRIPS), snap colours to the knight
## palette (crisp pixels, no blur or pink fringe), then line the frames up on the old hero's
## anchor like tools/knight_strips.gd does: cells of 100 x 80, feet on row 58, legs centred on x = 52.

const RAW := "res://assets/sprites/knight/nb_raw/"
const OUT := "res://assets/sprites/knight/"
const CELL := Vector2i(100, 80)
const FEET_ROW := 58
const CENTRE_X := 52
const LEG_ROWS := 16  # rows above the feet that count as "legs and hips"
## Strip name -> [raw sheet file, columns, rows, frame order (0-based, read left to right,
## top to bottom), height in px of the sheet's tallest pose (feet to helm top, lance not
## counted), optional "each"].
## Heights are set by eye so he looks the same size in every animation: idle stands 48 px
## (like the old hero; the hitbox fits that); a run leans and bends its knees, so its
## tallest pose is lower (45 looked bigger than idle, 41 smaller).
## A frame can be listed twice: the run sheet only has 4 real poses, so they play twice
## to fill the 8 slots the scene expects. Keep each strip's frame count as in player.tscn.
## "each" lines up every frame on its own: for air poses, where the game's physics moves the knight.
const STRIPS := {
	"knight_run": ["run_2.jpg", 4, 2, [0, 1, 2, 3, 0, 1, 2, 3], 43],
	"knight_idle": ["idle_2.jpg", 4, 1, [0, 1, 2, 3], 48],
	"knight_hurt": ["hurt_1.jpg", 4, 1, [0, 1], 46],
	"knight_drink": ["drink_2.jpg", 4, 2, [1, 2, 4, 5, 6, 7], 48],
	"knight_jump": ["jump_1.jpg", 4, 1, [0, 1], 46, "each"],
	"knight_fall": ["jump_1.jpg", 4, 1, [2, 2], 46, "each"],
	"knight_roll": ["jump_1.jpg", 4, 1, [3], 46, "each"],  # tucked ball; roll.gd spins it
	"knight_death": ["death_1.jpg", 4, 2, [0, 1, 2, 4, 5, 6, 7], 47],  # 3 repeats 2
	"knight_attack_light": ["attack_light_1.jpg", 4, 1, [0, 1, 2], 48],
	"knight_attack_heavy": ["attack_heavy_1.jpg", 4, 2, [0, 1, 2, 3, 4, 5, 6, 7], 58],  # tallest pose counts the raised fists
	"knight_block": ["block_2.jpg", 4, 1, [0, 1], 48],  # shield; ends holding the guard
	"knight_parry": ["parry_3.jpg", 4, 1, [0, 1, 2, 3], 48],  # shield bash
	"knight_climb": ["climb_1.jpg", 4, 1, [0, 1, 2, 3], 52],  # tallest pose counts the raised fist
	"knight_attack_light_swing": ["attack_light_swing_1.jpg", 4, 1, [0, 1, 2, 3], 48],  # greatsword, scythe: wide slash
	"knight_attack_light_quick": ["attack_light_quick_1.jpg", 4, 1, [0, 1, 2, 3], 48],  # daggers: quick cut
	"knight_attack_heavy_quick": ["attack_heavy_quick_1.jpg", 4, 1, [0, 1, 2, 3], 48],  # daggers: leaping double stab
	"knight_block_walk": ["block_walk_1.jpg", 4, 1, [0, 1, 2, 3], 48],  # shield up, shuffling forward
}

## The knight palette from docs/ops/sprite-prompts.md.
const PALETTE := [
	"0e0c12", "1d1c24", "2e2d38", "4a4957", "6d6c7a", "9a99a6",  # outline + steel
	"1f2219", "353a2a", "545a43", "7a7f63",  # cloak
	"4d3b1c", "8a6a2e", "c39a4a",  # gold trim
	"2b1b14", "4e3324",  # leather
	"e0662a", "ffb04a",  # ember
]


func _initialize() -> void:
	var palette: Array[Color] = []
	for hex in PALETTE:
		palette.append(Color(hex))
	for strip_name in STRIPS:
		var spec: Array = STRIPS[strip_name]
		var sheet := Image.load_from_file(RAW + spec[0])
		sheet.convert(Image.FORMAT_RGBA8)
		var cells := _cut(sheet, spec[1], spec[2])
		# One scale for the whole sheet, from its tallest pose (a death sheet ends lying flat).
		var body := 0
		for c in cells:
			body = maxi(body, _body_height(c))
		var scale: float = spec[4] / float(body)
		var small: Array[Image] = []
		for c in cells:
			small.append(_shrink(c, scale, palette))
		var frames: Array[Image] = []
		for i in spec[3]:
			frames.append(small[i])
		_save_strip(strip_name, frames, spec.size() > 5 and spec[5] == "each")
		print("  offset %s, scale %.4f, sheet cell %d x %d" % [last_offset, scale, sheet.get_width() / spec[1], sheet.get_height() / spec[2]])
	quit()


## Cuts the sheet into cols x rows cells and makes the background see-through.
## The background colour is read from the top-left corner.
func _cut(sheet: Image, cols: int, rows: int) -> Array[Image]:
	var bg := sheet.get_pixel(2, 2)
	var cw := sheet.get_width() / cols
	var ch := sheet.get_height() / rows
	var cells: Array[Image] = []
	for row in rows:
		for col in cols:
			# A small inset skips any divider lines between cells.
			var c := sheet.get_region(Rect2i(col * cw + 6, row * ch + 6, cw - 12, ch - 12))
			for y in c.get_height():
				for x in c.get_width():
					if _is_background(c.get_pixel(x, y), bg):
						c.set_pixel(x, y, Color(0, 0, 0, 0))
			cells.append(c)  # not cropped: where the knight sits in his cell is the animation's bob
	return cells


## Close to the background colour, or a blend of it with the art (the pink fringe
## JPEG leaves around magenta). Nothing in the knight is that pink.
func _is_background(p: Color, bg: Color) -> bool:
	var d := Vector3(p.r - bg.r, p.g - bg.g, p.b - bg.b).length()
	var pinkish := p.r > p.g + 0.25 and p.b > p.g + 0.25
	return d < 0.35 or pinkish


## Helm-to-feet height. From the top down, the first wide row is the helm: the lance
## point above it is much narrower, so the lance doesn't count.
func _body_height(c: Image) -> int:
	var min_px := c.get_width() / 12
	for y in c.get_height():
		var n := 0
		for x in c.get_width():
			if c.get_pixel(x, y).a > 0.5:
				n += 1
		if n >= min_px:
			return _bottom(c) - y
	return _bottom(c)


## Shrinks smoothly, then makes edges hard and every colour one from the palette.
func _shrink(c: Image, scale: float, palette: Array[Color]) -> Image:
	var img := c.duplicate() as Image
	img.resize(maxi(roundi(c.get_width() * scale), 1), maxi(roundi(c.get_height() * scale), 1), Image.INTERPOLATE_LANCZOS)
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a < 0.5:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				img.set_pixel(x, y, _nearest(p, palette))
	_drop_specks(img)
	return img


## Removes tiny islands (fewer than 8 pixels touching nothing else): leftover background
## specks the AI or the shrinking leaves around the knight.
func _drop_specks(img: Image) -> void:
	var seen := {}
	for y in img.get_height():
		for x in img.get_width():
			if seen.has(Vector2i(x, y)) or img.get_pixel(x, y).a < 0.5:
				continue
			var island: Array[Vector2i] = []
			var todo: Array[Vector2i] = [Vector2i(x, y)]
			seen[Vector2i(x, y)] = true
			while not todo.is_empty():
				var p: Vector2i = todo.pop_back()
				island.append(p)
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var q := p + Vector2i(dx, dy)
						if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() \
								and not seen.has(q) and img.get_pixel(q.x, q.y).a > 0.5:
							seen[q] = true
							todo.append(q)
			if island.size() < 8:
				for p in island:
					img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))


func _nearest(p: Color, palette: Array[Color]) -> Color:
	var best := palette[0]
	var best_d := INF
	for q in palette:
		# Weighted RGB distance: the eye is most sensitive to green, least to blue.
		var d := 2.0 * pow(p.r - q.r, 2) + 4.0 * pow(p.g - q.g, 2) + 3.0 * pow(p.b - q.b, 2)
		if d < best_d:
			best_d = d
			best = q
	return best


## Lines the frames up on the old hero's anchor and saves the strip. One shift for
## the whole animation, so movement inside it (a run's bob) is kept.
var last_offset := Vector2i.ZERO


func _save_strip(strip_name: String, frames: Array[Image], each: bool) -> void:
	var feet := 0
	for img in frames:
		feet = maxi(feet, _bottom(img))
	var legs := 0.0
	for img in frames:
		legs += _centre_x(img, feet - LEG_ROWS, feet)
	var shift_x := CENTRE_X - roundi(legs / frames.size())
	var strip := Image.create(CELL.x * frames.size(), CELL.y, false, Image.FORMAT_RGBA8)
	strip.fill(Color(0, 0, 0, 0))
	for i in frames.size():
		var img: Image = frames[i]
		var at := Vector2i(i * CELL.x + shift_x, FEET_ROW - feet)
		if each:  # this frame's own bottom on the feet row, its own body centred
			var b := _bottom(img)
			at = Vector2i(i * CELL.x + CENTRE_X - roundi(_centre_x(img, 0, b)), FEET_ROW - b)
		strip.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)
	strip.save_png(OUT + strip_name + ".png")
	# How a point in a sheet cell maps into this strip's cell (for Player.HAND):
	# strip = (sheet point - cell corner - 6 px inset) * scale + offset
	last_offset = Vector2i(shift_x, FEET_ROW - feet)
	print("%s: %d frames, %d x %d px each" % [strip_name, frames.size(), frames[0].get_width(), frames[0].get_height()])


## Lowest row with a visible pixel (the feet).
func _bottom(img: Image) -> int:
	for y in range(img.get_height() - 1, -1, -1):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				return y
	return 0


## Average x of the visible pixels between rows y0 and y1, skipping the cape
## (olive green), which trails behind and would pull the centre back.
func _centre_x(img: Image, y0: int, y1: int) -> float:
	var sum := 0.0
	var count := 0
	for y in range(maxi(y0, 0), y1 + 1):
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and not (c.g > c.b and c.g >= c.r):
				sum += x
				count += 1
	return sum / maxi(count, 1)
