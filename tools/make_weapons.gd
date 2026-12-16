extends SceneTree
## Draws every weapon the knight holds, pixel by pixel, into assets/sprites/weapons/.
## Run: Godot --headless --path . -s res://tools/make_weapons.gd
##
## Each picture points RIGHT (the way the knight faces). GRIPS says where the fist goes;
## the same number is the weapon's `grip` in data/weapons/<name>.tres.
## Colours: the knight palette (docs/ops/sprite-prompts.md) plus one accent per weapon.

const OUT := "res://assets/sprites/weapons/"

const OUTLINE := Color("#0e0c12")
const IRON_DARK := Color("#1d1c24")
const IRON := Color("#2e2d38")
const STEEL_DARK := Color("#4a4957")
const STEEL := Color("#6d6c7a")
const STEEL_LIGHT := Color("#9a99a6")
const WOOD_DARK := Color("#2b1b14")
const WOOD := Color("#4e3324")
const GOLD_DARK := Color("#8a6a2e")
const GOLD := Color("#c39a4a")
const EMBER := Color("#e0662a")
const MOSS := Color("#7a7f63")
const HELL := Color("#b45ac8")  # Hellfang's purple glow

const GRIPS := {
	"lance": Vector2i(11, 2),
	"greatsword": Vector2i(5, 3),
	"daggers": Vector2i(3, 2),
	"hellfang_scythe": Vector2i(12, 2),
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("lance", _lance())
	_save("greatsword", _greatsword())
	_save("daggers", _daggers())
	_save("hellfang_scythe", _scythe())
	quit()


func _save(name: String, img: Image) -> void:
	img.save_png(OUT + name + ".png")
	print("%s: %s, grip %s" % [name, img.get_size(), GRIPS[name]])


func _blank(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


## A blade or shaft along x0..x1: one row per colour, from the top row y0 down.
func _band(img: Image, x0: int, x1: int, y0: int, colors: Array) -> void:
	for x in range(x0, x1 + 1):
		for i in colors.size():
			img.set_pixel(x, y0 + i, colors[i])


## The lance: long wooden shaft, leaf-shaped steel head. 46 px.
func _lance() -> Image:
	var img := _blank(46, 5)
	_band(img, 0, 35, 2, [WOOD, WOOD_DARK])
	_band(img, 0, 0, 2, [STEEL_DARK, STEEL_DARK])  # iron butt cap
	_band(img, 1, 1, 2, [STEEL, STEEL])
	_band(img, 14, 14, 2, [GOLD_DARK, GOLD_DARK])  # band under the grip
	# Head: per column its top and bottom row, widest in the middle, a 1-px point.
	var head := {36: [1, 4], 37: [1, 4], 38: [0, 4], 39: [0, 4], 40: [0, 4], 41: [1, 4],
		42: [1, 3], 43: [2, 3], 44: [2, 3], 45: [2, 2]}
	_shaped_blade(img, head)
	for y in range(1, 5):
		img.set_pixel(36, y, OUTLINE)  # collar where head meets shaft
	return img


## The greatsword: two-handed grip, gold crossguard, broad 3-px blade. 42 px.
func _greatsword() -> Image:
	var img := _blank(42, 7)
	_band(img, 0, 1, 2, [GOLD, EMBER, GOLD_DARK])  # pommel with an ember gem
	_band(img, 2, 7, 3, [WOOD_DARK])  # leather grip
	for y in range(0, 7):
		img.set_pixel(8, y, GOLD if y < 3 else GOLD_DARK)  # crossguard
	_band(img, 9, 37, 2, [STEEL_LIGHT, STEEL, STEEL_DARK])
	_band(img, 12, 30, 3, [STEEL_DARK])  # fuller (groove) down the middle
	_shaped_blade(img, {38: [2, 4], 39: [2, 4], 40: [2, 3], 41: [3, 3]})
	return img


## One of the twin daggers: short leaf blade, small guard, moss-green gem. 18 px.
func _daggers() -> Image:
	var img := _blank(18, 5)
	img.set_pixel(0, 2, MOSS)  # gem pommel
	_band(img, 1, 4, 2, [WOOD_DARK])
	for y in range(1, 4):
		img.set_pixel(5, y, GOLD_DARK)
	_band(img, 6, 14, 1, [STEEL_LIGHT, STEEL, STEEL_DARK])
	_shaped_blade(img, {15: [1, 3], 16: [2, 3], 17: [2, 2]})
	return img


## The Hellfang scythe: long blackened shaft; a curved blade hooks down and back from
## the top end, its edge glowing purple. 50 x 16 px.
func _scythe() -> Image:
	var img := _blank(50, 16)
	_band(img, 0, 46, 2, [IRON, IRON_DARK])
	_band(img, 12 + 3, 12 + 3, 2, [HELL, HELL])  # a purple ring above the grip
	_band(img, 45, 47, 1, [GOLD_DARK, GOLD, GOLD_DARK])  # collar holding the blade
	# Blade: a thick arc from the shaft's end, down and back towards the knight.
	var centre := Vector2(34.0, 1.0)
	for step in 60:
		var a := deg_to_rad(lerpf(-10.0, 120.0, step / 59.0))
		for r in [12.0, 13.0, 14.0]:
			var p: Vector2 = centre + Vector2(cos(a), sin(a)) * r
			var c: Color = STEEL if r == 13.0 else (HELL if r == 14.0 else STEEL_DARK)  # outer edge glows
			_plot(img, p, c)
	return img


## Columns of a blade tip: {x: [top row, bottom row]}; light top edge, dark bottom edge.
func _shaped_blade(img: Image, columns: Dictionary) -> void:
	for x in columns:
		var top: int = columns[x][0]
		var bottom: int = columns[x][1]
		for y in range(top, bottom + 1):
			var c := STEEL
			if y == top:
				c = STEEL_LIGHT
			elif y == bottom:
				c = STEEL_DARK
			img.set_pixel(x, y, c)


func _plot(img: Image, p: Vector2, c: Color) -> void:
	var x := roundi(p.x)
	var y := roundi(p.y)
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)
