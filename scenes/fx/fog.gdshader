shader_type canvas_item;
// Ground fog: see-through at the top of its band, thicker towards the bottom of the
// screen, in slow rolling waves. Used by scenes/fx/fog.gd, which sets the two "view" values.

uniform vec4 fog_color : source_color = vec4(0.62, 0.68, 0.72, 1.0);
/** How thick the fog is at the very bottom (0 = none, 1 = solid). */
uniform float strength : hint_range(0.0, 1.0) = 0.5;
/** Where the fog starts, as a part of the screen height (0 = top, 1 = bottom). */
uniform float fog_top : hint_range(0.0, 1.0) = 0.5;
/** How fast it drifts sideways (pixels per second). */
uniform float speed = 6.0;
// Set every frame by fog.gd: the top of the screen in level pixels, and the screen's height.
uniform float view_top = 0.0;
uniform float view_height = 270.0;

varying vec2 world;  // where this pixel is in the level

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float down = (world.y - view_top) / view_height;  // 0 at the top of the screen, 1 at the bottom
	float x = world.x + TIME * speed;
	// Waves tied to the level (not the screen), so the fog stays put when the camera moves.
	float waves = 0.65 + 0.2 * sin(x * 0.035 + down * 4.0) + 0.15 * sin((world.x - TIME * speed * 0.6) * 0.09);
	float band = smoothstep(fog_top, 1.0, down);
	COLOR = vec4(fog_color.rgb, clamp(strength * band * waves, 0.0, 1.0));
}
