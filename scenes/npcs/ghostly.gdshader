// Turns a sprite grey, then tints it: makes enemy art read as a calm, friendly spirit.
shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.7, 0.85, 1.0, 1.0);
uniform float brightness = 1.4;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float grey = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(vec3(grey) * tint.rgb * brightness, c.a);
}
