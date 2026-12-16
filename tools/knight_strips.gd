extends SceneTree
## Turns PixelLab's downloaded knight frames into game-ready strips.
## Run: Godot --headless --path . -s res://tools/knight_strips.gd
##
## Every strip uses the old hero's anchor, so the sprite offset in player.tscn fits
## all animations: cells of 100 x 80, feet on row FEET_ROW, body centred on CENTRE_X.
## "Body centre" = the middle of the legs and hips (the lowest rows), not the head:
## a hunched or leaning pose would otherwise stand behind its own hitbox.

const RAW := "res://assets/sprites/knight/pixellab_test/raw/Idle/animations/"
const OUT := "res://assets/sprites/knight/"
const CELL := Vector2i(100, 80)
const FEET_ROW := 58  # last row of the old hero's feet
const CENTRE_X := 52  # the old hero's body centre
const LEG_ROWS := 16  # rows above the feet that count as "legs and hips"

## Strip name -> [PixelLab animation folder, direction, frames to use (0-based; [] = all),
## optional "each"]. One clip can feed several strips (the jump clip has take-off, air and landing).
## "each" lines up every frame on its own: for air poses, where the clip itself moves the knight
## up and forward, but in the game the physics does that.
const STRIPS := {
	"knight_idle": ["idle_skel", "east", []],
	"knight_run": ["run_skel", "east", []],
	"knight_jump": ["jump_skel", "east", [3, 4], "each"],
	"knight_fall": ["jump_skel", "east", [5, 6], "each"],
	"knight_roll": ["jump_skel", "east", [4], "each"],  # tucked in the air; roll.gd spins it
	"knight_hurt": ["hurt_skel", "east", [2, 3]],
	"knight_death": ["death_skel", "east", []],
	"knight_drink": ["drink_skel", "east", []],
	"knight_block": ["block", "east", [2, 3]],
	"knight_parry": ["parry", "east", []],
	"knight_climb": ["climb", "north", []],
	"knight_attack_light": ["attack_light_skel", "east", []],
	"knight_attack_heavy": ["attack_heavy", "east", []],
}


func _initialize() -> void:
	for strip_name in STRIPS:
		var spec: Array = STRIPS[strip_name]
		var frames := _load_frames(spec[0], spec[1], spec[2])
		if frames.is_empty():
			push_error("no frames for " + strip_name)
			continue
		var each: bool = spec.size() > 3 and spec[3] == "each"
		var feet := 0
		for img in frames:
			feet = maxi(feet, _bottom(img))
		# One shift for the whole animation, so movement inside it (a run's lean,
		# breathing) is kept: the average leg centre lands on CENTRE_X.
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
		print("%s: %d frames, shift %d" % [strip_name, frames.size(), shift_x])
	quit()


func _load_frames(anim: String, direction: String, pick: Array) -> Array[Image]:
	var frames: Array[Image] = []
	var i := 0
	while FileAccess.file_exists(RAW + "%s/%s/frame_%03d.png" % [anim, direction, i]):
		if pick.is_empty() or i in pick:
			var img := Image.load_from_file(RAW + "%s/%s/frame_%03d.png" % [anim, direction, i])
			img.convert(Image.FORMAT_RGBA8)
			frames.append(img)
		i += 1
	return frames


## Lowest row with a visible pixel (the feet).
func _bottom(img: Image) -> int:
	for y in range(img.get_height() - 1, -1, -1):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				return y
	return 0


## Average x of the visible pixels between rows y0 and y1, skipping the cape
## (olive green: more green than blue), which trails behind and would pull it back.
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
