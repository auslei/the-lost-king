shader_type canvas_item;
// The back wall of a secret room: the same rock as the ground (scenes/fx/ground.gdshader),
// placed by level position, but in deep shadow. Put it on a ColorRect.

uniform sampler2D rock : repeat_enable, filter_nearest;
/** How bright the back wall is (0 = black, 1 = like the ground outside). */
uniform float brightness : hint_range(0.0, 1.0) = 0.3;

varying vec2 level_pixel;

void vertex() {
	level_pixel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 at = floor(level_pixel) + 0.5;
	COLOR = vec4(texture(rock, at / vec2(textureSize(rock, 0))).rgb * brightness, 1.0);
}
