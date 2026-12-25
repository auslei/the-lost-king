class_name Boulder
extends Rock
## The Horned Giant's rocks: the Rock Hurler's rock, only drawn as a rough, faceted
## stone, because it is shown two or three times bigger (its `scale`).

## Drawn at the size of the small rock (about 5 px from the middle to the edge).
const OUTLINE: PackedVector2Array = [Vector2(-5.2, -0.6), Vector2(-3.8, -3.6), Vector2(-0.8, -4.8),
	Vector2(2.6, -4.2), Vector2(5, -1.4), Vector2(4.6, 2), Vector2(2, 4.4), Vector2(-2, 4.2), Vector2(-4.6, 2.2)]
const LIT: PackedVector2Array = [Vector2(-4.7, -0.7), Vector2(-3.4, -3.2), Vector2(-0.8, -4.3), Vector2(2.3, -3.8), Vector2(0.4, -1.4)]
const SHADE: PackedVector2Array = [Vector2(4.5, -1.2), Vector2(4.1, 1.8), Vector2(1.8, 3.9), Vector2(-1.8, 3.7), Vector2(1, 1.2)]


func _draw() -> void:
	draw_colored_polygon(OUTLINE, STONE_DARK.darkened(0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 0.9)
	draw_colored_polygon(OUTLINE, STONE)
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(LIT, STONE_LIGHT.darkened(0.15))
	draw_colored_polygon(SHADE, STONE_DARK)
	draw_line(Vector2(0.4, -1.4), Vector2(1, 1.2), STONE_DARK, 0.4)  # cracks
	draw_line(Vector2(0.4, -1.4), Vector2(-3.2, 1.6), STONE_DARK, 0.4)
