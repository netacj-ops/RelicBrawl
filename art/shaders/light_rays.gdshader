shader_type canvas_item;
render_mode blend_premul_alpha;
// A trial (view/lighting.gd `rays`): the light picture with rays. Each pixel looks along a straight ray toward every light
// and toward the sun; what stands in the way (the fighters, the deck: `occ`) takes the light, so they throw shadows over
// the map behind them. A dozen reads a ray on the small picture (240 x 135); read smoothly, so every edge is soft.
// shortcut: direct light only, one bounce none; cascades of rays (radiance cascades) if this look is wanted and kept

uniform sampler2D occ : filter_linear, repeat_disable, hint_default_transparent;  // what blocks light, as the screen shows it
uniform int count = 0;
uniform vec4 at[8];      // each light: where (UV), how far it reaches (of the picture's height)
uniform vec4 colour[8];  // its colour times its strength
uniform vec4 sun = vec4(2.0, 2.0, 0.0, 0.0);  // where the map's sun or moon is (UV), how strong
uniform vec4 sun_c = vec4(1.0);
uniform float wide = 1.7778;

// how much of the way from `from` toward `to` is free, over at most `far` of the picture's height; what is near counts most, so a shadow fades with its length
float seen(vec2 from, vec2 to, float far) {
	vec2 way = (to - from) * vec2(wide, 1.0);
	float len = max(length(way), 1e-4);
	vec2 step = (to - from) / len * min(len, far) / 12.0;
	vec2 p = from + step * 0.75;
	float blocked = 0.0;
	for (int i = 0; i < 12; i++) {
		blocked += texture(occ, p).a * (1.0 - 0.06 * float(i));
		p += step;
	}
	return clamp(1.0 - blocked * 0.3, 0.0, 1.0);
}

void fragment() {
	float open = seen(UV, sun.xy, 0.45);
	vec3 sum = sun_c.rgb * sun.z * open;
	for (int k = 0; k < count; k++) {
		float d = length((UV - at[k].xy) * vec2(wide, 1.0)) / at[k].z;
		if (d < 1.0) {
			float f = 1.0 - d;
			sum += colour[k].rgb * (f * f * (0.6 + 0.4 * f) * seen(UV, at[k].xy, at[k].z));
		}
	}
	COLOR = vec4(sum / 3.0, sun.z > 0.0 ? 1.0 - open : 0.0);  // a third, as the picture is kept (Lighting.KEPT); alpha: how far the sun is shut off here, the map goes darker by it
}
