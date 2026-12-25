extends SceneTree
## Turns the AI pictures in assets/sprites/highland/raw/ into the game's scenery files.
##   python3 tools/nb_scene.py <name> <try>                          (1) draw sky / hills / keep / near / rock / grass
##   Godot --headless --path . -s res://tools/scenery.gd             (2) raw pictures -> assets/sprites/highland/*.png
## Which try of each picture is used: PICK below. Props, buildings and villagers are redrawn from the
## old art by the enemy tools instead (tools/enemy_sheets.gd, jobs in tools/scenery_jobs.json).

const RAW := "res://assets/sprites/highland/raw/"
const OUT := "res://assets/sprites/highland/"
const PICK := {"sky": 1, "hills": 1, "keep": 1, "near": 1, "rock": 1, "grass": 1, "chest": 1}
## The game screen. Backdrop pictures are shrunk to this width, then mirrored so they repeat with no seam.
const SCREEN := Vector2i(480, 270)
## Extra rows under the sky (pale air) and under the near layer (dark earth, seen in pits).
const SKY_BELOW := 1400  # enough for a very tall phone held upright
const NEAR_BELOW := 160
const TILE := 16
const CLEAR := Color(0, 0, 0, 0)
const HAZE := Color(0.72, 0.78, 0.74)


func _initialize() -> void:
	_backdrop("sky", false, 0.0, SKY_BELOW, 0.0)
	_backdrop("hills", true, 0.0, 0, 0.0)
	_backdrop("near", true, 0.32, NEAR_BELOW, 0.7)
	_keep()
	_rock()
	_grass()
	_tileset()
	_chest()
	quit()


func _raw(name: String) -> Image:
	for ext in ["jpg", "png"]:
		var path := "%s%s_%d.%s" % [RAW, name, PICK[name], ext]
		if FileAccess.file_exists(path):
			var img := Image.load_from_file(path)
			img.convert(Image.FORMAT_RGBA8)
			return img
	push_error("no picture %s%s_%d" % [RAW, name, PICK[name]])
	return null


## Magenta, or a pink blend of it with the art (JPEG fringe). Scenery is drawn without pink or purple.
func _is_background(p: Color) -> bool:
	return Vector3(p.r - 1.0, p.g, p.b - 1.0).length() < 0.35 or (p.r > p.g + 0.25 and p.b > p.g + 0.25)


## Shrinks a picture and, if it is a cut-out, removes the magenta (before shrinking, so no pink rim).
func _shrunk(img: Image, size: Vector2i, cut_out: bool) -> Image:
	if cut_out:
		for y in img.get_height():
			for x in img.get_width():
				if _is_background(img.get_pixel(x, y)):
					img.set_pixel(x, y, CLEAR)
		img.fix_alpha_edges()
	img.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	if cut_out:  # hard edges: a pixel is either there or not
		for y in img.get_height():
			for x in img.get_width():
				var p := img.get_pixel(x, y)
				img.set_pixel(x, y, Color(p.r, p.g, p.b, 1.0) if p.a >= 0.5 else CLEAR)
	return img


## Makes a picture taller by smearing its bottom row downwards, getting darker by
## `darken` (0 = same colour, 1 = black) at the very bottom. So a layer has something to
## show below its picture: pale air under the sky, dark earth in a pit.
func _extended(img: Image, below: int, darken: float) -> Image:
	if below <= 0:
		return img
	var out := Image.create(img.get_width(), img.get_height() + below, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	for x in img.get_width():
		# The average of a few pixels around, so the smear is not stripy.
		var base := Color(0, 0, 0, 1)
		for dx in range(-4, 5):
			var p := img.get_pixel(posmod(x + dx, img.get_width()), img.get_height() - 1)
			base.r += p.r / 9.0
			base.g += p.g / 9.0
			base.b += p.b / 9.0
		for y in below:
			out.set_pixel(x, img.get_height() + y, base.darkened(darken * (y + 1.0) / below))
	return out


## A backdrop layer (`haze`: how far it is pushed back into the air, 0 to 1): screen-wide, then the same picture again mirrored beside it. The left and
## right ends of the result match, so the layer can repeat for ever.
func _backdrop(name: String, cut_out: bool, haze: float, below: int, darken: float) -> void:
	var img := _shrunk(_raw(name), SCREEN, cut_out)
	if cut_out:  # drop the empty rows above the scenery
		var used := img.get_used_rect()
		img = img.get_region(Rect2i(0, used.position.y, SCREEN.x, SCREEN.y - used.position.y))
		_haze(img, haze)
	img = _extended(img, below, darken)
	var both := Image.create(img.get_width() * 2, img.get_height(), false, Image.FORMAT_RGBA8)
	both.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	img.flip_x()
	both.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(img.get_width(), 0))
	both.save_png(OUT + name + ".png")
	print("%s.png %s" % [name, both.get_size()])


## Far things take the colour of the air: mixes a cut-out towards a pale haze (0 = not at all).
func _haze(img: Image, amount: float) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.5:
				img.set_pixel(x, y, p.lerp(HAZE, amount))


## The ruined keep on the horizon: one cut-out, pushed back into the haze.
func _keep() -> void:
	var img := _raw("keep")
	var scale := 150.0 / img.get_height()
	img = _shrunk(img, Vector2i(roundi(img.get_width() * scale), 150), true)
	img = img.get_region(img.get_used_rect())
	_haze(img, 0.45)
	img.save_png(OUT + "keep.png")
	print("keep.png %s" % img.get_size())


## Makes a picture repeat with no seam: the last `blend` pixels fade into the first ones.
func _tileable(img: Image, blend: int, both_ways: bool) -> Image:
	var w := img.get_width() - blend
	var h := img.get_height() - (blend if both_ways else 0)
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var p := img.get_pixel(x, y)
			if x < blend:
				p = img.get_pixel(x + w, y).lerp(p, (x + 0.5) / blend)
			if both_ways and y < blend:
				var q := img.get_pixel(x, y + h)
				if x < blend:
					q = img.get_pixel(x + w, y + h).lerp(q, (x + 0.5) / blend)
				p = q.lerp(p, (y + 0.5) / blend)
			out.set_pixel(x, y, p)
	return out


## The inside of the ground. The ground shader lays it by world position, so it never
## repeats every tile.
func _rock() -> void:
	var img := _raw("rock")
	img.resize(288, 288, Image.INTERPOLATE_LANCZOS)
	img = _tileable(img, 32, true)
	img.save_png(OUT + "rock.png")
	print("rock.png %s" % img.get_size())


## The grass on top of the ground: a strip 2 tiles high. The upper tile is blades over
## thin air, the lower tile is grass and roots over the rock.
func _grass() -> void:
	var img := _raw("grass")
	for y in img.get_height():
		for x in img.get_width():
			if _is_background(img.get_pixel(x, y)):
				img.set_pixel(x, y, CLEAR)
	var band := img.get_used_rect()
	img = img.get_region(Rect2i(0, band.position.y, img.get_width(), band.size.y))
	img.fix_alpha_edges()
	img.resize(288, TILE * 2, Image.INTERPOLATE_LANCZOS)
	img = _tileable(img, 32, false)
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(p.r, p.g, p.b, 1.0) if p.a >= 0.5 else CLEAR)
	img.save_png(OUT + "grass.png")
	print("grass.png %s (band was %d px high)" % [img.get_size(), band.size.y])


## The treasure chest: the picture has it closed (left half) and open (right half). Both are
## shrunk by the same amount (the closed one ends up CHEST_WIDTH px wide) and stood on the
## bottom-middle of their frame, side by side: chest.png = [closed][open].
func _chest() -> void:
	const CHEST_WIDTH := 30.0
	const FRAME := Vector2i(44, 44)
	var img := _raw("chest")
	for y in img.get_height():
		for x in img.get_width():
			if _is_background(img.get_pixel(x, y)):
				img.set_pixel(x, y, CLEAR)
	img.fix_alpha_edges()
	var half := img.get_width() / 2
	var sheet := Image.create(FRAME.x * 2, FRAME.y, false, Image.FORMAT_RGBA8)
	sheet.fill(CLEAR)
	var scale := 0.0
	for i in 2:
		var part := img.get_region(Rect2i(i * half, 0, half, img.get_height()))
		part = part.get_region(part.get_used_rect())
		if i == 0:
			scale = CHEST_WIDTH / part.get_width()
		part.resize(roundi(part.get_width() * scale), roundi(part.get_height() * scale), Image.INTERPOLATE_LANCZOS)
		for y in part.get_height():
			for x in part.get_width():
				var p := part.get_pixel(x, y)
				part.set_pixel(x, y, Color(p.r, p.g, p.b, 1.0) if p.a >= 0.5 else CLEAR)
		sheet.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(i * FRAME.x + (FRAME.x - part.get_width()) / 2, FRAME.y - part.get_height()))
	sheet.save_png(OUT + "chest.png")
	print("chest.png %s" % sheet.get_size())


# ---------- The tile sheet ----------
# Same cells as the old cemetery sheet, so the level's tile map needs no repainting.
# The pixels are not art but ORDERS for the ground shader (scenes/fx/ground.gdshader),
# all with blue = 1 and green under 0.2. (So real art drawn with the ground material must avoid
# blue = 1 with little green: magenta, violet, pure blue. And the grass strip can be at most 50 rows high.)
#   (shade, 0, 1)          rock from rock.png, darkened by `shade` (1 = as it is)
#   (1, (row + 1)/255, 1)  that row of grass.png; where the grass has a gap, rock
#   (0, (row + 1)/255, 1)  that row of grass.png; where the grass has a gap, nothing
# The one piece of real art is the timber plank (village attic floors).

func _rock_order(shade: float) -> Color:
	return Color(shade, 0, 1)


func _grass_order(row: int, over_rock: bool) -> Color:
	return Color(1.0 if over_rock else 0.0, (row + 1) / 255.0, 1)


## How far the cliff face is cut in on this row (a ragged edge instead of a ruler line).
func _ragged(y: int) -> int:
	return [0, 0, 1, 1, 1, 2, 2, 2, 1, 1, 0, 0, 0, 1, 1, 0][y % TILE]


func _tileset() -> void:
	var sheet := Image.create(448, 160, false, Image.FORMAT_RGBA8)
	sheet.fill(CLEAR)
	for col in [4, 5, 6, 7]:
		for y in TILE:
			for x in TILE:
				sheet.set_pixel(col * TILE + x, 3 * TILE + y, _grass_order(y, false))   # blades above the ground
				sheet.set_pixel(col * TILE + x, 4 * TILE + y, _grass_order(TILE + y, true))  # grass and roots over rock
				sheet.set_pixel(col * TILE + x, 5 * TILE + y, _rock_order(1.0))
	# Cliff faces: column 1 is a left end, column 12 a right end.
	for side in [[1, false], [12, true]]:
		for row in [4, 5]:
			for y in TILE:
				for x in TILE:
					var from_face: int = (TILE - 1 - x if side[1] else x) - _ragged(y)
					if from_face < 0:
						continue  # cut away
					var shade := 0.45 if from_face == 0 else (0.75 if from_face < 3 else 1.0)
					var order := _rock_order(shade)
					if row == 4 and y < 12:  # the grass hangs over the top of the face
						order = _grass_order(TILE + y, true)
					sheet.set_pixel(int(side[0]) * TILE + x, row * TILE + y, order)
	_plank(sheet, Vector2i(320, 80))
	# Slopes, row 4. Each entry: [column, how far below the top of the cell the surface is
	# at the left edge (px), the same at the right edge]. 16 = the bottom of the cell.
	for slope in [[14, 16, 0], [15, 0, 16],                     # 45 degrees: / and \
			[16, 16, 8], [17, 8, 0], [18, 0, 8], [19, 8, 16],  # gentle: / low, / high, \ high, \ low
			[24, 0, 4], [25, 4, 8], [26, 8, 12], [27, 12, 16]]:  # low ramp (1 down per 4 along): \, high to low
		_slope(sheet, slope[0], slope[1], slope[2])
	# Plain rock, twice: (8,5) is the inside of thick ground (no collision, see the TileSet),
	# (9,5) is for ceilings and cave walls (solid, a little darker), and (10,5) is a cave
	# floor (solid): the same dark rock with a worn, lighter top edge so the floor line shows.
	sheet.fill_rect(Rect2i(8 * TILE, 5 * TILE, TILE, TILE), _rock_order(1.0))
	sheet.fill_rect(Rect2i(9 * TILE, 5 * TILE, TILE, TILE), _rock_order(0.8))
	sheet.fill_rect(Rect2i(10 * TILE, 5 * TILE, TILE, TILE), _rock_order(0.8))
	sheet.fill_rect(Rect2i(10 * TILE, 5 * TILE, TILE, 2), _rock_order(1.0))
	sheet.fill_rect(Rect2i(10 * TILE, 5 * TILE + 2, TILE, 1), _rock_order(0.55))
	sheet.save_png(OUT + "tileset.png")
	print("tileset.png %s" % sheet.get_size())


## One slope, as three cells in a column of the sheet: row 4 is the slope itself, row 3 the
## cell above it (only blades of grass poking up into it; no collision) and row 5 the cell
## below it (solid: the grass roots carry on down into it, so there is no step in the grass).
## The surface runs in a straight line from `left` px below the top of the row-4 cell (at its
## left edge) to `right` px (at its right edge). Blades stand up to `BLADES` px above it.
func _slope(sheet: Image, col: int, left: float, right: float) -> void:
	const BLADES := 8
	for x in TILE:
		# The surface under the middle of this pixel column, rounded down to a whole pixel.
		var surface := int(floor(lerpf(left, right, (x + 0.5) / TILE)))
		for y in range(surface - BLADES, TILE * 2):  # y counts from the top of the row-4 cell
			var depth := y - surface  # 0 = the top pixel of the ground; under 0 = above the ground
			var order := _rock_order(1.0)
			if depth < 0:
				order = _grass_order(TILE + depth, false)  # blades over thin air
			elif depth < TILE:
				order = _grass_order(TILE + depth, true)   # grass and roots over rock
			sheet.set_pixel(col * TILE + x, 4 * TILE + y, order)


## A weathered timber plank, 16 x 16, drawn by hand (same place as the old town sheet's floor piece).
func _plank(sheet: Image, at: Vector2i) -> void:
	var wood := [Color("6b5238"), Color("59432e"), Color("4a3726"), Color("372819")]
	for y in TILE:
		for x in TILE:
			var c: Color
			if y == 0:
				c = Color("8a6d48")  # sunlit top edge
			elif y < 6:
				c = wood[(x * 7 + y * 3) % 11 / 4 % 3]
			elif y == 6:
				c = wood[3]  # underside shadow line
			elif y < 9 and (x % TILE == 2 or x % TILE == 13):
				c = wood[2]  # the ends of the joists under the plank
			else:
				continue
			sheet.set_pixel(at.x + x, at.y + y, c)
	for x in [4, 11]:
		sheet.set_pixel(at.x + x, at.y + 2, wood[3])  # nail heads
