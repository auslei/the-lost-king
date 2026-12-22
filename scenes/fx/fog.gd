class_name Fog
extends Node2D
## Ground fog over the bottom of the screen. Every Level adds one (Level._add_fog),
## drawn over the scenery but BEHIND the knight, the enemies and effects.
## The look (colour, thickness, height, drift) is set on the material: open
## scenes/fx/fog.tscn and change the Shader Parameters.

## Extra pixels around the screen, so no edge shows while the camera moves.
const MARGIN := 64.0

@onready var mist: ColorRect = $Mist


func _ready() -> void:
	process_priority = 100  # after the camera has moved this frame
	_process(0.0)  # in place from the first frame


func _process(_delta: float) -> void:
	# Keep the fog sheet over the part of the level the camera shows.
	var view := get_viewport().get_visible_rect().size
	var top_left := get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO
	mist.global_position = top_left - Vector2(MARGIN, MARGIN)
	mist.size = view + Vector2(MARGIN, MARGIN) * 2.0
	var m := mist.material as ShaderMaterial
	m.set_shader_parameter("view_top", top_left.y)
	m.set_shader_parameter("view_height", view.y)
