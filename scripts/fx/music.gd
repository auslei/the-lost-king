class_name Music
## Background music on the "Music" audio bus:  Music.play(self, some_track)
## The music player lives on the tree root, outside the level, so it keeps playing
## when the level reloads (after dying or resting) instead of starting over.
## Asking for the track that's already playing does nothing.

const NODE_NAME := "Music"

## The one music player. Remembered here (not searched for) so two calls in the
## same frame can't make two players.
static var _player: AudioStreamPlayer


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
	_player.stream = track
	if _player.is_inside_tree():
		_player.play()


## Silence (a level without music).
static func stop() -> void:
	if is_instance_valid(_player):
		_player.stop()


## The music player, or null if nothing has played yet (for tests).
static func current(_from: Node = null) -> AudioStreamPlayer:
	return _player if is_instance_valid(_player) else null
