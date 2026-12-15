class_name Afterimage
## A fading "ghost" copy of a sprite's current frame, left behind during a roll.
## Use: Afterimage.spawn_from(animated_sprite)


static func spawn_from(sprite: AnimatedSprite2D, tint := Color(0.6, 0.7, 1.0, 0.5)) -> void:
	var ghost := Sprite2D.new()
	ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	ghost.centered = sprite.centered
	ghost.offset = sprite.offset
	ghost.flip_h = sprite.flip_h
	ghost.modulate = tint
	# Put it in the level (not on the player), so it stays where it was made.
	var level := sprite.get_tree().current_scene if sprite.get_tree().current_scene else sprite.get_tree().root
	level.add_child(ghost)
	ghost.global_transform = sprite.global_transform
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.2)
	tween.tween_callback(ghost.queue_free)
