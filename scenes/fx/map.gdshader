shader_type canvas_item;
// Colours the map screen's ground picture (made by MapScreen._bake_ground).
// That picture holds orders, not colours: red = rock, green = ledge, blue = ladder, black = air.
// `seen` has one pixel per explored cell: white = you have been there.

uniform sampler2D seen : filter_linear;  // linear = soft edges between cells
uniform vec3 dark : source_color;
uniform vec3 air : source_color;
uniform vec3 rock : source_color;
uniform vec3 edge : source_color;
uniform vec3 ledge : source_color;
uniform vec3 ladder : source_color;

void fragment() {
	vec3 here = texture(TEXTURE, UV).rgb;
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 color = air;
	if (here.r > 0.5) {
		// Rock that touches something else gets a bright line, so rooms and slopes read clearly.
		float around = min(
			min(texture(TEXTURE, UV + vec2(px.x, 0.0)).r, texture(TEXTURE, UV - vec2(px.x, 0.0)).r),
			min(texture(TEXTURE, UV + vec2(0.0, px.y)).r, texture(TEXTURE, UV - vec2(0.0, px.y)).r));
		color = around > 0.5 ? rock : edge;
	} else if (here.g > 0.5) {
		color = ledge;
	} else if (here.b > 0.5) {
		color = ladder;
	}
	// The fade starts at the border of a seen cell and goes inwards, so nothing unseen shows through.
	COLOR = vec4(mix(dark, color, smoothstep(0.5, 1.0, texture(seen, UV).r)), 1.0);
}
