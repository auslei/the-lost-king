class_name PopupText
## Little floating text: damage numbers, "PARRY", "GUARD BREAK", "CRITICAL".
## `static` means you call it without making an object: PopupText.spawn(self, "12")


static func spawn(parent: Node2D, text: String, color := Color(1, 0.9, 0.5), offset := Vector2(-8, -60)) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.position = offset
	parent.add_child(label)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", offset.y - 16, 0.6)
	tween.tween_property(label, "modulate:a", 0.0, 0.6).set_delay(0.2)
	tween.chain().tween_callback(label.queue_free)
