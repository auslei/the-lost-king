class_name Music
## Background music on the "Music" audio bus:  Music.play(self, some_track)
## The music player lives on the tree root, outside the level, so it keeps playing
## when the level reloads (after dying or resting) instead of starting over.
## Asking for the track that's already playing does nothing.

const NODE_NAME := "Music"


static func play(from: Node, track: AudioStream) -> void:
	var root := from.get_tree().root
	var player := root.get_node_or_null(NODE_NAME) as AudioStreamPlayer
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = NODE_NAME
		player.bus = &"Music"
		player.stream = track
		player.autoplay = true  # starts as soon as it joins the tree
		root.add_child.call_deferred(player)  # deferred: the root may be busy adding the level
		return
	if player.stream == track and player.playing:
		return
	player.stream = track
	player.play()


## The music player, or null if nothing has played yet (for tests).
static func current(from: Node) -> AudioStreamPlayer:
	return from.get_tree().root.get_node_or_null(NODE_NAME) as AudioStreamPlayer
