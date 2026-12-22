class_name HitStop
## "Hit-stop": the whole game freezes for a few hundredths of a second when a hit
## lands. It is what makes a hit feel heavy.   HitStop.freeze(get_tree(), 0.06)
## Works by setting Engine.time_scale to 0 (time stands still) and back to 1.

## Counts freezes, so an older freeze ending doesn't cut a newer one short.
static var _latest := 0


static func freeze(tree: SceneTree, seconds: float) -> void:
	if seconds <= 0.0:
		return
	_latest += 1
	var mine := _latest
	Engine.time_scale = 0.0
	# This timer ignores time_scale (the last `true`), or it would never finish.
	await tree.create_timer(seconds, true, false, true).timeout
	if mine == _latest:
		Engine.time_scale = 1.0
