extends SceneTree
## Draws the knight's lance, pixel by pixel, in our palette (docs/ops/sprite-prompts.md).
## Run: Godot --headless --path . -s res://tools/make_lance.gd
## Points right. The hand holds it at GRIP (Player.LANCE_GRIP must match).

const OUT := "res://assets/sprites/knight/lance.png"
const LENGTH := 46
const GRIP := Vector2i(11, 2)  # where the fist goes (x along the shaft, y = shaft middle)

const OUTLINE := Color("#0e0c12")
const WOOD_DARK := Color("#2b1b14")
const WOOD := Color("#4e3324")
const STEEL_DARK := Color("#4a4957")
const STEEL := Color("#6d6c7a")
const STEEL_LIGHT := Color("#9a99a6")
const GOLD := Color("#8a6a2e")


func _initialize() -> void:
	var img := Image.create(LENGTH, 5, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Shaft: two pixels thick (rows 2 and 3 of 5), light on top.
	for x in range(0, 36):
		img.set_pixel(x, 2, WOOD)
		img.set_pixel(x, 3, WOOD_DARK)
	# Iron butt cap and a gold band under the grip.
	for y in [2, 3]:
		img.set_pixel(0, y, STEEL_DARK)
		img.set_pixel(1, y, STEEL)
		img.set_pixel(14, y, GOLD)
	# Leaf-shaped steel head: for each column, its top and bottom row (widest in the middle,
	# narrowing to a 1-px point). Light edge on top, dark edge below.
	var head := {36: [1, 4], 37: [1, 4], 38: [0, 4], 39: [0, 4], 40: [0, 4], 41: [1, 4],
		42: [1, 3], 43: [2, 3], 44: [2, 3], 45: [2, 2]}
	for x in head:
		var top: int = head[x][0]
		var bottom: int = head[x][1]
		for y in range(top, bottom + 1):
			var c := STEEL
			if y == top: c = STEEL_LIGHT
			elif y == bottom: c = STEEL_DARK
			img.set_pixel(x, y, c)
	for y in range(1, 5):
		img.set_pixel(36, y, OUTLINE)  # dark collar where the head meets the shaft
	img.save_png(OUT)
	print("lance: ", img.get_size(), " grip ", GRIP)
	quit()
