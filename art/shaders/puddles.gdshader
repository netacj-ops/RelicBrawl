// puddles.gdshader: puddles painted over one another (view/floor_blood.gd) are one: only its outermost pixels are the
// dark rim, whatever each brought along inside.
shader_type canvas_item;

uniform vec3 rim;
uniform vec3 middle;
uniform vec3 light = vec3(1.0);
uniform float wet = 0.0;  // 1 as it is spilt, 0 when it has settled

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
		c.rgb *= mix(0.74, 1.0, wet);
		// a broken line of light along its far side, one pixel inside the rim, and a few glints farther in
		vec2 at = floor(UV / px);
		float far = texture(TEXTURE, UV - vec2(0.0, 2.0 * px.y)).a;
		float some = fract(sin(dot(vec2(floor(at.x / 5.0), floor(at.y / 2.0)), vec2(12.99, 78.23))) * 43758.5);
		float lit = inside > 0.5 && far < 0.5 ? step(0.4, some) : step(0.955, some) * step(1.0, mod(at.y, 2.0));
		c.rgb = mix(c.rgb, vec3(0.80, 0.50, 0.46) * light, lit * step(0.5, inside) * mix(0.12, 0.6, wet));
	}
	COLOR = c * tint;
}
