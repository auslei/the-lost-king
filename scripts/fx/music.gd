class_name Music
## Background music on the "Music" audio bus:  Music.play(self, some_track)
## The music player lives on the tree root, outside the level, so it keeps playing
## when the level reloads (after dying or resting) instead of starting over.
## Asking for the track that's already playing does nothing.
## Changing track crossfades: the old one fades out while the new one fades in.

const NODE_NAME := "Music"
## Seconds a change of track takes.
const FADE_TIME := 1.0
## How quiet "silent" is, in decibels (the fade starts / ends here).
const SILENT_DB := -40.0

## The one music player. Remembered here (not searched for) so two calls in the
## same frame can't make two players.
static var _player: AudioStreamPlayer
static var _fade: Tween


static func play(from: Node, track: AudioStream) -> void:
	if not is_instance_valid(_player):
		_player = AudioStreamPlayer.new()
		_player.name = NODE_NAME
		_player.bus = &"Music"
		_player.process_mode = Node.PROCESS_MODE_ALWAYS  # keep playing while the game is paused (shrine menu)
		_player.stream = track
		_player.autoplay = true  # starts as soon as it joins the tree
		from.get_tree().root.add_child.call_deferred(_player)  # deferred: the root may be busy adding the level
		return
	if _player.stream == track and (_player.playing or not _player.is_inside_tree()):
		return
	var was_playing := _player.is_inside_tree() and _player.playing
	if was_playing:
		_fade_out_copy()
	_player.stream = track
	if _player.is_inside_tree():
		_player.play()
		if _fade:
			_fade.kill()
		_player.volume_db = 0.0
		if was_playing:  # fade the new track in under the old one going out
			_player.volume_db = SILENT_DB
			_fade = _player.create_tween()
			_fade.tween_property(_player, "volume_db", 0.0, FADE_TIME)


## The old track carries on in a throwaway player from where it was, fading to silence.
static func _fade_out_copy() -> void:
	var old := AudioStreamPlayer.new()
	old.name = "OldTrackFading"
	old.bus = &"Music"
	old.process_mode = Node.PROCESS_MODE_ALWAYS
	old.stream = _player.stream
	old.volume_db = _player.volume_db
	var at := _player.get_playback_position()
	_player.get_parent().add_child(old)
	old.play(at)
	var tween := old.create_tween()
	tween.tween_property(old, "volume_db", SILENT_DB, FADE_TIME)
	tween.tween_callback(old.queue_free)


## Silence (a level without music).
static func stop() -> void:
	if is_instance_valid(_player):
		_player.stop()


## The music player, or null if nothing has played yet (for tests).
static func current(_from: Node = null) -> AudioStreamPlayer:
	return _player if is_instance_valid(_player) else null
