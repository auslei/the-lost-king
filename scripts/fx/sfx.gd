class_name Sfx
## One-shot sound effects. Call without making an object:  Sfx.play(self, Sfx.JUMP)
## Each sound plays on the "SFX" audio bus, so its volume is set in one place
## (the Audio panel at the bottom of the editor).
## To change a sound, replace the file (or point the constant at a new one).

# Recorded sounds, mixed by tools/sfx_build.py from public-domain packs (docs/ops/credits.md).
# To change one: edit its recipe there and run the tool, or replace the .wav.
# The knight.
const ATTACK := preload("res://assets/audio/sfx/attack.wav")
const ATTACK_SWING := preload("res://assets/audio/sfx/attack_swing.wav")
const ATTACK_QUICK := preload("res://assets/audio/sfx/attack_quick.wav")
const HURT := preload("res://assets/audio/sfx/hurt.wav")
const JUMP := preload("res://assets/audio/sfx/jump.wav")
const ROLL := preload("res://assets/audio/sfx/roll.wav")
const STEP := preload("res://assets/audio/sfx/step.wav")
const BLOCK := preload("res://assets/audio/sfx/block.wav")
const PARRY := preload("res://assets/audio/sfx/parry.wav")
const DEATH := preload("res://assets/audio/sfx/death.wav")
const DRINK := preload("res://assets/audio/sfx/drink.wav")
# Things you find.
const PICKUP := preload("res://assets/audio/sfx/pickup.wav")
const FOUND := preload("res://assets/audio/sfx/found.wav")
const CHEST := preload("res://assets/audio/sfx/chest.wav")
const PORTAL := preload("res://assets/audio/sfx/portal.wav")
const CRUMBLE := preload("res://assets/audio/sfx/crumble.wav")
# Menus.
const MENU_MOVE := preload("res://assets/audio/sfx/menu_move.wav")
const MENU_SELECT := preload("res://assets/audio/sfx/menu_select.wav")
# Monsters.
const KILL := preload("res://assets/audio/sfx/kill.wav")
const RISE := preload("res://assets/audio/sfx/rise.wav")
const SHRIEK := preload("res://assets/audio/sfx/shriek.wav")
const CAW := preload("res://assets/audio/sfx/caw.wav")
const GROWL := preload("res://assets/audio/sfx/growl.wav")
const SPIT := preload("res://assets/audio/sfx/spit.wav")
const SWOOP := preload("res://assets/audio/sfx/swoop.wav")
const THROW := preload("res://assets/audio/sfx/throw.wav")
const SNORT := preload("res://assets/audio/sfx/snort.wav")
const IMPACT := preload("res://assets/audio/sfx/impact.wav")
const ROAR := preload("res://assets/audio/sfx/roar.wav")
const BELL := preload("res://assets/audio/sfx/bell.wav")


## The swing sound for a weapon type ("thrust", "swing", "quick"; see Weapon.type).
static func swing_for(type: String) -> AudioStream:
	match type:
		"swing":
			return ATTACK_SWING
		"quick":
			return ATTACK_QUICK
	return ATTACK

## How much the pitch wobbles at random (0.08 = ±8 %), so a sound played over
## and over doesn't sound robotic.
const PITCH_WOBBLE := 0.08


## Plays `sound` where `at` stands. `pitch` < 1 is deeper (heavy attack), > 1 higher.
## The player node goes on `at`'s parent, so the sound keeps playing even if `at`
## is freed right away (an enemy dying).
## Returns the player node, in case you need to cut the sound short (null if nothing played).
static func play(at: Node2D, sound: AudioStream, pitch := 1.0) -> AudioStreamPlayer2D:
	var parent := at.get_parent()
	if parent == null:
		return null
	var p := AudioStreamPlayer2D.new()
	p.stream = sound
	p.bus = &"SFX"
	p.pitch_scale = pitch * randf_range(1.0 - PITCH_WOBBLE, 1.0 + PITCH_WOBBLE)
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.global_position = at.global_position
	p.play()
	return p


## The frame a menu button was last pressed (see wire_button).
static var _select_frame := -1


## A menu sound: not at a place in the world, and it plays even while the game is
## paused (the shrine menu pauses it).  Sfx.play_ui(self, Sfx.MENU_MOVE)
## The player sits on the tree root, so it still plays if `_from` (a button, a
## menu) is removed the moment it is pressed.
static func play_ui(_from: Node, sound: AudioStream) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = sound
	p.bus = &"SFX"
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.autoplay = true  # starts once it has joined the tree
	p.finished.connect(p.queue_free)
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(p)


## Gives a menu button its sounds: a tick when it becomes the selected one, a click when pressed.
## Call it AFTER the menu's first grab_focus, so opening a menu is silent.
static func wire_button(button: BaseButton) -> void:
	button.focus_entered.connect(func(): Sfx._tick.call_deferred())
	button.pressed.connect(func():
		Sfx._select_frame = Engine.get_process_frames()
		Sfx.play_ui(null, Sfx.MENU_SELECT))


## The tick waits until the end of the frame: if a press moved the selection
## (a new page opened), only the click plays.
static func _tick() -> void:
	# No tick either while a finger / mouse button is down: that tap is about to press the button.
	if Engine.get_process_frames() != _select_frame and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		play_ui(null, MENU_MOVE)
