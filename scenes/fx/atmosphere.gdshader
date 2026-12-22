shader_type canvas_item;
// The "Ash" look: one filter over the whole game picture (not the HUD).
// It washes the colours out, tints shadows cold and lights warm, and darkens the
// corners. (The ground fog is a separate piece, scenes/fx/fog.gd, because it has to sit
// BEHIND the characters; this filter covers everything.)
// Every number is a slider on the Shade node in scenes/fx/atmosphere.tscn.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
/** 0 = full colour, 1 = black and white. */
uniform float desaturate : hint_range(0.0, 1.0) = 0.62;
/** Colour multiplied into dark areas. */
uniform vec3 shadow_tint : source_color = vec3(0.75, 0.88, 1.0);
/** Colour multiplied into bright areas. */
uniform vec3 light_tint : source_color = vec3(1.0, 0.97, 0.86);
/** Overall brightness. */
uniform float gain : hint_range(0.5, 2.0) = 1.25;
uniform float contrast : hint_range(0.5, 2.0) = 1.1;
/** How dark the screen corners get. */
uniform float vignette : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float light = dot(c, vec3(0.299, 0.587, 0.114));  // how bright this pixel looks
	c = mix(c, vec3(light), desaturate);
	c *= mix(shadow_tint, light_tint, smoothstep(0.05, 0.6, light));
	c = (c * gain - 0.5) * contrast + 0.5;
	vec2 from_middle = SCREEN_UV - 0.5;
	c *= 1.0 - vignette * dot(from_middle, from_middle) * 2.2;
	COLOR = vec4(c, 1.0);
}
