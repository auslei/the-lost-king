shader_type canvas_item;
// The ground. The tile sheet (assets/sprites/highland/tileset.png) holds no art, only
// ORDERS: "rock here", "grass row 5 here". This shader fills them in from two bigger
// pictures, placed by where the pixel is in the LEVEL. So the rock never repeats every
// 16 pixels, and a secret wall or a ledge matches the ground around it exactly.
// Orders are pixels with blue = 1 and green under 0.2 (written by tools/scenery.gd).
// Ordinary art drawn with this material must stay clear of that: no magenta, violet or pure blue.
// (Green holds the grass row, so the grass strip can be at most 50 rows high.)
//   (shade, 0, 1)         rock, darkened by shade
//   (1, (row+1)/255, 1)   that row of the grass strip; rock in the gaps
//   (0, (row+1)/255, 1)   that row of the grass strip; nothing in the gaps
// Any other pixel is ordinary art (the timber plank) and is drawn as it is.

uniform sampler2D rock : repeat_enable, filter_nearest;
uniform sampler2D grass : repeat_enable, filter_nearest;
/** How bright all the rock is (1 = as painted in rock.png). */
uniform float rock_brightness : hint_range(0.2, 1.5) = 0.8;

varying vec2 level_pixel;
varying vec4 tint;

void vertex() {
	level_pixel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}

void fragment() {
	vec4 order = texture(TEXTURE, UV);
	vec4 result = order;
	if (order.a > 0.5 && order.b > 0.999 && order.g < 0.2) {
		vec2 at = floor(level_pixel) + 0.5;
		vec4 stone = vec4(texture(rock, at / vec2(textureSize(rock, 0))).rgb * rock_brightness, 1.0);
		if (order.g < 0.002) {
			result = vec4(stone.rgb * order.r, 1.0);
		} else {
			vec2 size = vec2(textureSize(grass, 0));
			float row = floor(order.g * 255.0 + 0.5) - 1.0;
			vec4 blade = texture(grass, vec2(at.x / size.x, (row + 0.5) / size.y));
			result = blade.a > 0.5 ? vec4(blade.rgb, 1.0) : (order.r > 0.5 ? stone : vec4(0.0));
		}
	}
	COLOR = result * tint;
}
