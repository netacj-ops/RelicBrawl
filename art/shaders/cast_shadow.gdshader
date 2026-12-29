// cast_shadow.gdshader: a fighter's own shape as a shadow on the floor under him (view/lighting.gd). The quad lies on the
// floor, his texture on it; each screen px of it looks up the one place in his drawing whose shadow falls there, so its
// edge is as fine as his own pixels (by game px it broke into coarse steps). Flat steps of darkness, no blur. In the air: a small oval under him.
shader_type canvas_item;

uniform vec2 quad = vec2(400.0, 17.0);  // its size, game px; the point under him is (quad.x / 2, 3)
uniform vec2 ground = vec2(0.0);        // as in fighter_light.gdshader, and region, zoom
uniform vec4 region = vec4(0.0);
uniform float zoom = 1.0;
uniform float facing = 1.0;
uniform float lean = 0.5;               // px along the floor a px of his height: away from the light
uniform float fall = 0.14;              // px down the floor a px of his height
uniform float dark = 0.5;
uniform float contact = 0.65;           // the oval at his feet
uniform vec3 colour = vec3(0.0);
uniform vec2 span = vec2(-1000.0, 1000.0);  // the floor's ends, px from the point under him
uniform float air = 0.0;                // px he is above the floor
uniform float wet = 0.0;                // a wet floor: his own colours mirrored on it, this strong

// The texel whose shadow falls on floor point p; x < 0: none.
ivec2 from(vec2 p, float tall, float slant) {
	float hgt = p.y / fall;
	if (hgt <= 0.0 || hgt > tall) {
		return ivec2(-1);
	}
	vec2 at = ground + vec2((p.x - slant * hgt) * facing, -hgt) / zoom;
	if (at.x < region.x || at.y < region.y || at.x >= region.x + region.z || at.y >= region.y + region.w) {
		return ivec2(-1);
	}
	return ivec2(floor(at));
}

void fragment() {
	vec2 p = UV * quad - vec2(quad.x * 0.5, 3.0);
	vec2 e = vec2(p.x, p.y - 1.0);
	float a = 0.0;
	if (air > 0.0) {
		float f = max(0.0, 1.0 - air / 110.0);
		e /= vec2(8.0 + 9.0 * f, 2.5);
		float r = dot(e, e);
		a = (r < 0.45 ? 1.0 : (r < 1.0 ? 0.6 : 0.0)) * min(0.85, contact * 1.2) * (0.6 + 0.4 * f);
	} else {
		float tall = (ground.y - region.y) * zoom;
		ivec2 s = from(p, tall, lean);
		if (s.x >= 0 && texelFetch(TEXTURE, s, 0).a >= 0.5) {
			// no dashes and no streak one row thin: a neighbour 4 px along and one in the next row must be in shadow too
			ivec2 l = from(p - vec2(4.0, 0.0), tall, lean);
			ivec2 r = from(p + vec2(4.0, 0.0), tall, lean);
			ivec2 u = from(p - vec2(0.0, 1.0), tall, lean);
			ivec2 b = from(p + vec2(0.0, 1.0), tall, lean);
			bool wide = (l.x >= 0 && texelFetch(TEXTURE, l, 0).a >= 0.5) || (r.x >= 0 && texelFetch(TEXTURE, r, 0).a >= 0.5);
			bool deep = (u.x >= 0 && texelFetch(TEXTURE, u, 0).a >= 0.5) || (b.x >= 0 && texelFetch(TEXTURE, b, 0).a >= 0.5);
			float part = p.y / (quad.y - 3.0);  // three flat steps down the piece of floor: the far end is the faintest
			a = wide && deep ? dark * (part < 0.34 ? 1.0 : (part < 0.67 ? 0.75 : 0.5)) : 0.0;
		}
		e /= vec2(19.0, 3.5);
		float r2 = dot(e, e);
		a = max(a, contact * (r2 < 0.45 ? 1.0 : (r2 < 1.0 ? 0.6 : 0.0)));
	}
	vec3 col = colour;
	if (wet > 0.0 && air <= 0.0) {  // straight down from his feet, fainter the further
		ivec2 m = from(p, (ground.y - region.y) * zoom, 0.0);
		vec4 own = m.x >= 0 ? texelFetch(TEXTURE, m, 0) : vec4(0.0);
		if (own.a >= 0.5) {
			float sheen = wet * (1.0 - 0.6 * p.y / (quad.y - 3.0));
			col = mix(colour, own.rgb * 0.75, sheen / max(sheen + a, 0.001));
			a = max(a, sheen);
		}
	}
	COLOR = vec4(col, p.x < span.x || p.x > span.y ? 0.0 : a);
}
