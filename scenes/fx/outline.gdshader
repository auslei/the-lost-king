shader_type canvas_item;
// A thin pale rim around a sprite, so a dark character stands out from a dark
// background. Used on the knight (Body/Sprite in player.tscn).

/** Rim colour; its alpha is how strong the rim is. */
uniform vec4 outline_color : source_color = vec4(0.8, 0.85, 0.95, 0.55);

varying vec4 tint;  // the sprite's modulate (hurt flash, roll fade...), so those still work

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.5) {
		// An empty pixel right next to the character becomes rim.
		vec2 px = TEXTURE_PIXEL_SIZE;
		float near = texture(TEXTURE, UV + vec2(px.x, 0.0)).a + texture(TEXTURE, UV - vec2(px.x, 0.0)).a
				+ texture(TEXTURE, UV + vec2(0.0, px.y)).a + texture(TEXTURE, UV - vec2(0.0, px.y)).a;
		c = near > 0.5 ? outline_color : vec4(0.0);
	}
	COLOR = c * tint;
}
