extends SceneTree
## Redraws the enemies in our own style, keeping every frame's pose, size and place.
##   Godot --headless --path . -s res://tools/enemy_sheets.gd -- grid   (1) current frames -> raw/<job>_in.png
##   python3 tools/nb_restyle.py <job> <try>                            (2) the AI redraws that picture
##   Godot --headless --path . -s res://tools/enemy_sheets.gd -- cut    (3) raw/<job>_<pick>.jpg -> <job>.png strips
## Jobs (source files, frame count and size, grid columns, which try to use) are in tools/enemy_jobs.json.
## A strip is the frames side by side, each exactly as big as the old frame, so scenes only swap the picture.
##
## The same three steps redraw the highland props, buildings and villagers: jobs in
## tools/scenery_jobs.json, pictures in assets/sprites/highland/. A scenery job may list
## several different things ("split": their names): each is saved as its own file, at its old size.

## Each set of jobs: the list, where the AI's tries are kept, where the finished pictures go.
const SETS := [
	{"jobs": "res://tools/enemy_jobs.json", "raw": "res://assets/sprites/enemies/raw/", "out": "res://assets/sprites/enemies/"},
	{"jobs": "res://tools/scenery_jobs.json", "raw": "res://assets/sprites/highland/raw/", "out": "res://assets/sprites/highland/"},
]
## Folders of the set being worked on.
var RAW := ""
var OUT := ""
## The picture we send. 16:9, like the one that comes back.
const CANVAS := Vector2i(1344, 756)
const MAGENTA := Color(1, 0, 1)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else ""
	if mode != "grid" and mode != "cut":
		print("say what to do:  -- grid   or   -- cut   (then job names, or none for all)")
		quit()
		return
	var known: Array = []
	for job_set in SETS:
		var jobs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(job_set.jobs))
		known.append_array(jobs.keys())
		RAW = job_set.raw
		OUT = job_set.out
		for job_name in jobs:
			if args.size() > 1 and not job_name in args.slice(1):
				continue  # only the jobs named after the mode
			if mode == "grid":
				_make_grid(job_name, jobs[job_name])
			else:
				_cut(job_name, jobs[job_name])
	for wanted in args.slice(1):
		if not wanted in known:
			print("!! no job called '%s' (jobs: %s)" % [wanted, ", ".join(known)])
	quit()


## The old frames, one Image each (from separate files, or cut from a strip).
func _old_frames(job: Dictionary) -> Array[Image]:
	var frames: Array[Image] = []
	if job.src is Array:
		for path in job.src:
			var img := _load(path)
			if img.get_size() != Vector2i(int(job.w), int(job.h)):
				# A smaller thing in a shared cell: stand it bottom-middle.
				var cell := Image.create(int(job.w), int(job.h), false, Image.FORMAT_RGBA8)
				cell.fill(Color(0, 0, 0, 0))
				cell.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((int(job.w) - img.get_width()) / 2, int(job.h) - img.get_height()))
				img = cell
			frames.append(img)
	else:
		var strip := _load(job.src)
		for i in int(job.frames):
			frames.append(strip.get_region(Rect2i(i * int(job.w), 0, int(job.w), int(job.h))))
	return frames


func _load(path: String) -> Image:
	var img := Image.load_from_file(path)
	img.convert(Image.FORMAT_RGBA8)
	return img


## Where frame i sits on the canvas: its cell, and how many times it is blown up.
func _layout(job: Dictionary) -> Dictionary:
	var cols := int(job.cols)
	var rows := ceili(job.frames / float(cols))
	var cell := Vector2i(CANVAS.x / cols, CANVAS.y / rows)
	var zoom := maxi(mini(int(cell.x * 0.86 / job.w), int(cell.y * 0.86 / job.h)), 1)
	return {"cols": cols, "cell": cell, "zoom": zoom}


func _frame_rect(job: Dictionary, lay: Dictionary, i: int) -> Rect2i:
	var size := Vector2i(int(job.w), int(job.h)) * int(lay.zoom)
	var corner := Vector2i(i % int(lay.cols), i / int(lay.cols)) * (lay.cell as Vector2i)
	return Rect2i(corner + ((lay.cell as Vector2i) - size) / 2, size)


func _cell_rect(lay: Dictionary, i: int) -> Rect2i:
	return Rect2i(Vector2i(i % int(lay.cols), i / int(lay.cols)) * (lay.cell as Vector2i), lay.cell)


func _make_grid(job_name: String, job: Dictionary) -> void:
	var lay := _layout(job)
	var canvas := Image.create(CANVAS.x, CANVAS.y, false, Image.FORMAT_RGBA8)
	canvas.fill(MAGENTA)
	var frames := _old_frames(job)
	for i in frames.size():
		var big := frames[i]
		var rect := _frame_rect(job, lay, i)
		big.resize(rect.size.x, rect.size.y, Image.INTERPOLATE_NEAREST)
		canvas.blend_rect(big, Rect2i(Vector2i.ZERO, rect.size), rect.position)
	canvas.convert(Image.FORMAT_RGB8)
	canvas.save_png(RAW + job_name + "_in.png")
	print("%s_in.png: %d frames, zoom x%d" % [job_name, frames.size(), lay.zoom])


func _cut(job_name: String, job: Dictionary) -> void:
	var path := ""
	for ext in ["jpg", "png"]:
		var p := "%s%s_%d.%s" % [RAW, job_name, int(job.pick), ext]
		if FileAccess.file_exists(p):
			path = p
			break  # a .jpg wins over a .png of the same try
	if path == "":
		print("%s: no try %d in raw/ yet" % [job_name, int(job.pick)])
		return
	var sheet := _load(path)
	var shape := sheet.get_width() / float(sheet.get_height())
	if absf(shape - CANVAS.x / float(CANVAS.y)) > 0.05:
		print("!! %s: the picture is %d x %d, not 16:9 like the one we sent. Frames will be cut wrong: redo this sheet" % [job_name, sheet.get_width(), sheet.get_height()])
	sheet.resize(CANVAS.x, CANVAS.y, Image.INTERPOLATE_BILINEAR)  # same size as the picture we sent
	var lay := _layout(job)
	var old := _old_frames(job)
	var w := int(job.w)
	var h := int(job.h)
	var strip := Image.create(w * old.size(), h, false, Image.FORMAT_RGBA8)
	strip.fill(Color(0, 0, 0, 0))
	# Pass 1: cut each cell out and remove the background (still at the big size).
	var cells: Array[Image] = []
	var ratios: Array[float] = []
	for i in old.size():
		# The whole cell, not just the frame: the AI may draw a little outside the old outline.
		var art := sheet.get_region(_cell_rect(lay, i))
		for y in art.get_height():
			for x in art.get_width():
				if _is_background(art.get_pixel(x, y)):
					art.set_pixel(x, y, Color(0, 0, 0, 0))
		cells.append(art)
		var was := old[i].get_used_rect().size * int(lay.zoom)
		var now := art.get_used_rect().size
		if was.x > 0 and now.x > 0:  # compare the longer side: old size / new size
			ratios.append(was.y / float(now.y) if was.y >= was.x else was.x / float(now.x))
	# The AI sometimes draws the creature bigger or smaller than it was. One correction
	# for the whole animation (the middle value), so frames don't change size among themselves.
	ratios.sort()
	var fix: float = ratios[ratios.size() / 2] if not ratios.is_empty() else 1.0
	if absf(fix - 1.0) < 0.08:
		fix = 1.0  # close enough: leave it as drawn
	var split: Array = job.get("split", [])
	var worst := 0
	for i in old.size():
		var art := cells[i]
		if not split.is_empty():  # different things, not frames of one animation: each gets its own size fix
			_drop_specks(art, 6 * int(lay.zoom) * int(lay.zoom))  # first (the cell is still blown up), or a stray dot would count as part of the thing
			var was_size := old[i].get_used_rect().size * int(lay.zoom)
			var now_size := art.get_used_rect().size
			fix = 1.0
			if now_size.x > 0 and now_size.y > 0:
				fix = minf(was_size.x / float(now_size.x), was_size.y / float(now_size.y))  # fit inside the old outline
		var shrink := fix / float(lay.zoom)
		art.fix_alpha_edges()  # give see-through pixels their neighbour's colour, so shrinking leaves no dark rim
		art.resize(maxi(roundi(art.get_width() * shrink), 1), maxi(roundi(art.get_height() * shrink), 1), Image.INTERPOLATE_LANCZOS)
		for y in art.get_height():
			for x in art.get_width():
				var p := art.get_pixel(x, y)
				art.set_pixel(x, y, Color(p.r, p.g, p.b, 1.0) if p.a >= 0.5 else Color(0, 0, 0, 0))
		_drop_specks(art)
		# Line the new figure up on the old one: same lowest row, same middle. That keeps
		# feet on the floor and stops the animation from jittering.
		var was := old[i].get_used_rect()
		var now := art.get_used_rect()
		if now.size == Vector2i.ZERO or was.size == Vector2i.ZERO:
			if was.size != Vector2i.ZERO:
				print("!! %s frame %d came out EMPTY (the old frame had art): redo this sheet" % [job_name, i])
			continue  # an empty frame stays empty
		var at := Vector2i(was.position.x + was.size.x / 2 - (now.position.x + now.size.x / 2), was.end.y - now.end.y)
		# How far it had to move from where the AI drew it (big = the AI did not keep the layout).
		var natural := (_frame_rect(job, lay, i).position - _cell_rect(lay, i).position) / int(lay.zoom)
		worst = maxi(worst, maxi(absi(at.x + natural.x), absi(at.y + natural.y)))
		var frame := Image.create(w, h, false, Image.FORMAT_RGBA8)
		frame.fill(Color(0, 0, 0, 0))
		frame.blit_rect(art, Rect2i(Vector2i.ZERO, art.get_size()), at)  # clipped to the old frame size
		strip.blit_rect(frame, Rect2i(0, 0, w, h), Vector2i(i * w, 0))
	if split.is_empty():
		strip.save_png(OUT + job_name + ".png")
		print("%s.png: %d frames of %d x %d, size fix x%.2f, biggest nudge %d px" % [job_name, old.size(), w, h, fix, worst])
		return
	# Separate things: cut each back out at the size of its old picture (it stood bottom-middle in its cell).
	for i in split.size():
		var size := _load(job.src[i]).get_size()
		var piece := strip.get_region(Rect2i(i * w + (w - size.x) / 2, h - size.y, size.x, size.y))
		piece.save_png(OUT + str(split[i]) + ".png")
		print("%s.png: %d x %d (from %s)" % [split[i], size.x, size.y, job_name])


## Magenta, or a pink blend of it with the art (JPEG fringe). Enemies are drawn without pink or purple.
func _is_background(p: Color) -> bool:
	var d := Vector3(p.r - 1.0, p.g, p.b - 1.0).length()
	return d < 0.35 or (p.r > p.g + 0.25 and p.b > p.g + 0.25)


## Removes leftovers around the figure: tiny islands (under `tiny` pixels; 6 at game size), and small pieces
## touching the edge of the cell (a neighbouring frame's flames poking in).
func _drop_specks(img: Image, tiny := 6) -> void:
	var seen := {}
	var islands: Array = []  # each: [pixels, touches the edge?]
	var biggest := 0
	for y in img.get_height():
		for x in img.get_width():
			if seen.has(Vector2i(x, y)) or img.get_pixel(x, y).a < 0.5:
				continue
			var island: Array[Vector2i] = []
			var at_edge := false
			var todo: Array[Vector2i] = [Vector2i(x, y)]
			seen[Vector2i(x, y)] = true
			while not todo.is_empty():
				var p: Vector2i = todo.pop_back()
				island.append(p)
				if p.x == 0 or p.y == 0 or p.x == img.get_width() - 1 or p.y == img.get_height() - 1:
					at_edge = true
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var q := p + Vector2i(dx, dy)
						if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() \
								and not seen.has(q) and img.get_pixel(q.x, q.y).a > 0.5:
							seen[q] = true
							todo.append(q)
			islands.append([island, at_edge])
			biggest = maxi(biggest, island.size())
	for entry in islands:
		var island: Array[Vector2i] = entry[0]
		if island.size() < tiny or (entry[1] and island.size() < biggest / 4):
			for p in island:
				img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))
