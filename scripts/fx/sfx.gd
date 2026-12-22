class_name Sfx
## One-shot sound effects. Call without making an object:  Sfx.play(self, Sfx.JUMP)
## Each sound plays on the "SFX" audio bus, so its volume is set in one place
## (the Audio panel at the bottom of the editor).
## To change a sound, replace the file (or point the constant at a new one).

const ATTACK := preload("res://assets/audio/sfx/attack.ogg")
const HURT := preload("res://assets/audio/sfx/hurt.ogg")
const JUMP := preload("res://assets/audio/sfx/jump.ogg")
const KILL := preload("res://assets/audio/sfx/kill.ogg")
const RISE := preload("res://assets/audio/sfx/rise.ogg")
# Made by tools/make_sfx.py (simple tones and noise). Replace a .wav to change a sound.
const BLOCK := preload("res://assets/audio/sfx/block.wav")
const PARRY := preload("res://assets/audio/sfx/parry.wav")
const ROLL := preload("res://assets/audio/sfx/roll.wav")
const PICKUP := preload("res://assets/audio/sfx/pickup.wav")
const FOUND := preload("res://assets/audio/sfx/found.wav")
const DRINK := preload("res://assets/audio/sfx/drink.wav")
const STEP := preload("res://assets/audio/sfx/step.wav")
const DEATH := preload("res://assets/audio/sfx/death.wav")
const MENU_MOVE := preload("res://assets/audio/sfx/menu_move.wav")
const MENU_SELECT := preload("res://assets/audio/sfx/menu_select.wav")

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
