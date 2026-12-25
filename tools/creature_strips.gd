extends SceneTree
## Turns the AI's sheets of NEW creatures (made by tools/nb_scene.py, prompts scene_<name>.txt
## with "folder: enemies") into game-ready strips.
## Run: Godot --headless --path . -s res://tools/creature_strips.gd
##
## For each creature: find every figure on its sheets (pieces of picture that hang together),
## remove the flat background, shrink all of them by the amount that makes the body BODY px
## tall, and line them up in equal cells with the feet (or, for flyers, the middle) on one
## anchor point. Every strip of one creature has the same cell size and the same anchor, so
## a scene sets the sprite's `offset` once. The sizes are printed at the end.
## (Old creatures that were only redrawn use tools/enemy_sheets.gd instead.)

const RAW := "res://assets/sprites/enemies/raw/"
const OUT := "res://assets/sprites/enemies/"
const CLEAR := Color(0, 0, 0, 0)

## Creature -> {body: height in the game (px) of the standing body, flyer: line up on the
## middle instead of the feet, sheets: {strip name: [raw file, columns, rows, how tall the
## standing body is on that sheet as a part of the sheet's width (measured by eye), and
## optionally {column line: where to cut two touching figures apart, as a part of the width}]}}.
const CREATURES := {
	"deserter": {"body": 46, "sheets": {
		"deserter_walk": ["deserter_walk_1.jpg", 3, 2, 0.224],
		"deserter_attack": ["deserter_attack_1.jpg", 4, 1, 0.240]}},
	"crow": {"body": 20, "flyer": true, "sheets": {
		"crow_fly": ["crow_fly_1.jpg", 4, 1, 0.130],
		"crow_dive": ["crow_dive_1.jpg", 4, 1, 0.150]}},
	"ram": {"body": 38, "sheets": {
		"ram_run": ["ram_run_1.jpg", 3, 2, 0.214],
		"ram_charge": ["ram_charge_1.jpg", 4, 1, 0.207]}},
	"hurler": {"body": 66, "sheets": {
		"hurler_idle": ["hurler_idle_1.jpg", 4, 1, 0.343],
		"hurler_throw": ["hurler_throw_1.jpg", 4, 1, 0.336]}},
	"warden": {"body": 90, "sheets": {
		"warden_walk": ["warden_walk_1.jpg", 4, 1, 0.364],
		"warden_swing": ["warden_swing_1.jpg", 4, 1, 0.333, {3: 0.783}],
		"warden_slam": ["warden_slam_1.jpg", 4, 1, 0.307]}},
	"giant": {"body": 98, "sheets": {
		"giant_walk": ["giant_walk_1.jpg", 4, 1, 0.370],
		"giant_charge": ["giant_charge_2.jpg", 4, 1, 0.352],
		"giant_slam": ["giant_slam_1.jpg", 5, 1, 0.331]}},
	"corin": {"body": 42, "sheets": {
		"corin": ["corin_1.jpg", 2, 1, 0.467]}},
	"elsbeth": {"body": 40, "sheets": {
		"elsbeth": ["elsbeth_1.jpg", 3, 1, 0.443]}},
}


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for creature in CREATURES:
		if not only.is_empty() and not creature in only:
			continue
		var spec: Dictionary = CREATURES[creature]
		var strips := {}  # strip name -> Array of [Image, anchor in that image]
		for strip in spec.sheets:
			strips[strip] = _frames(spec.sheets[strip], spec.body, spec.get("flyer", false))
		# One cell size for the whole creature: big enough for every frame around the anchor.
		var left := 0
		var right := 0
		var up := 0
		var down := 0
		for strip in strips:
			for f in strips[strip]:
				var img: Image = f[0]
				var a: Vector2i = f[1]
				left = maxi(left, a.x)
				right = maxi(right, img.get_width() - a.x)
				up = maxi(up, a.y)
				down = maxi(down, img.get_height() - a.y)
		var cell := Vector2i(left + right + 2, up + down + 2)
		var anchor := Vector2i(left + 1, up + 1)
		for strip in strips:
			var frames: Array = strips[strip]
			var sheet := Image.create(cell.x * frames.size(), cell.y, false, Image.FORMAT_RGBA8)
			sheet.fill(CLEAR)
			for i in frames.size():
				var img: Image = frames[i][0]
				sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(i * cell.x, 0) + anchor - frames[i][1])
			sheet.save_png(OUT + strip + ".png")
			print("%s.png: %d frames, cell %s, anchor %s" % [strip, frames.size(), cell, anchor])
	quit()


## The figures of one sheet, in reading order: each [picture at game size, its anchor point].
func _frames(sheet_spec: Array, body: int, flyer: bool) -> Array:
	var img := Image.load_from_file(RAW + sheet_spec[0])
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var cols: int = sheet_spec[1]
	var rows: int = sheet_spec[2]
	var scale: float = body / (float(sheet_spec[3]) * w)
	for y in h:
		for x in w:
			if _is_background(img.get_pixel(x, y)):
				img.set_pixel(x, y, CLEAR)
	# Which cell each pixel belongs to: pieces that hang together go, whole, to the cell their
	# middle is in (a spear may poke into the next cell). -1 = nothing there.
	var owner := PackedInt32Array()
	owner.resize(w * h)
	owner.fill(-1)
	var seen := PackedByteArray()
	seen.resize(w * h)
	var cell_w := float(w) / cols
	var cell_h := float(h) / rows
	for y0 in h:
		for x0 in w:
			if seen[y0 * w + x0] or img.get_pixel(x0, y0).a < 0.5:
				continue
			var piece := PackedInt32Array()
			var todo := PackedInt32Array([y0 * w + x0])
			seen[y0 * w + x0] = 1
			var sum := Vector2.ZERO
			var lo := x0
			var hi := x0
			while not todo.is_empty():
				var p := todo[todo.size() - 1]
				todo.resize(todo.size() - 1)
				piece.append(p)
				var px := p % w
				var py := p / w
				sum += Vector2(px, py)
				lo = mini(lo, px)
				hi = maxi(hi, px)
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var qx: int = px + d.x
					var qy: int = py + d.y
					if qx < 0 or qy < 0 or qx >= w or qy >= h or seen[qy * w + qx] or img.get_pixel(qx, qy).a < 0.5:
						continue
					seen[qy * w + qx] = 1
					todo.append(qy * w + qx)
			if piece.size() < 30:
				continue  # a speck
			var mid := sum / piece.size()
			var whole := int(mid.y / cell_h) * cols + int(mid.x / cell_w)
			if hi - lo <= cell_w * 1.5:
				for p in piece:
					owner[p] = whole
				continue
			# Two figures touch. Cut between them where the piece is thinnest, near each cell line.
			var thick := PackedInt32Array()
			thick.resize(w)
			for p in piece:
				thick[p % w] += 1
			var cuts: Array[int] = []
			for c in range(1, cols):
				# Look near the cell line, or near the place given by hand for this sheet.
				var near: Dictionary = sheet_spec[4] if sheet_spec.size() > 4 else {}
				var from := int((c - 0.3) * cell_w)
				var to := int((c + 0.3) * cell_w)
				if near.has(c):
					from = int((near[c] - 0.012) * w)
					to = int((near[c] + 0.012) * w)
				var best := (from + to) / 2
				for x in range(from, to):
					if thick[x] < thick[best]:
						best = x
				cuts.append(best)
			for p in piece:
				var col := 0
				for cut in cuts:
					if p % w >= cut:
						col += 1
				owner[p] = int((p / w) / cell_h) * cols + col
	var out := []
	for i in cols * rows:
		var box := Rect2i()
		for y in h:
			for x in w:
				if owner[y * w + x] == i:
					box = Rect2i(x, y, 1, 1) if box.size == Vector2i.ZERO else box.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
		var part := Image.create(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
		part.fill(CLEAR)
		for y in box.size.y:
			for x in box.size.x:
				if owner[(box.position.y + y) * w + box.position.x + x] == i:
					part.set_pixel(x, y, img.get_pixel(box.position.x + x, box.position.y + y))
		part.fix_alpha_edges()
		part.resize(maxi(roundi(box.size.x * scale), 1), maxi(roundi(box.size.y * scale), 1), Image.INTERPOLATE_LANCZOS)
		for y in part.get_height():
			for x in part.get_width():
				var c := part.get_pixel(x, y)
				part.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0) if c.a >= 0.5 else CLEAR)
		out.append([part, _anchor(part, body, flyer)])
	return out


## The point of a figure that goes on the cell's anchor. Flyers: the middle. Walkers: the
## bottom (feet), under the middle of the body's weight between knee and shoulder height
## (so a spear or an outstretched arm does not push the figure sideways).
func _anchor(img: Image, body: int, flyer: bool) -> Vector2i:
	if flyer:
		return img.get_size() / 2
	var total := 0.0
	var count := 0
	for y in range(maxi(img.get_height() - int(body * 0.7), 0), img.get_height() - int(body * 0.25)):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				total += x
				count += 1
	return Vector2i(roundi(total / count) if count > 0 else img.get_width() / 2, img.get_height())


## Magenta, or a pink blend of it with the art (JPEG fringe). Creatures are drawn without pink or purple.
func _is_background(p: Color) -> bool:
	return Vector3(p.r - 1.0, p.g, p.b - 1.0).length() < 0.35 or (p.r > p.g + 0.25 and p.b > p.g + 0.25)
