// puddles.gdshader: puddles painted over one another (view/floor_blood.gd) are one: only its outermost pixels are the
// dark rim, whatever each brought along inside.
shader_type canvas_item;

uniform vec3 rim;
uniform vec3 middle;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE, UV);
	if (c.a > 0.5) {
		float inside = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
				min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
		c.rgb = inside < 0.5 ? rim : distance(c.rgb, rim) < 0.03 ? middle : c.rgb;
	}
	COLOR = c * tint;
}
