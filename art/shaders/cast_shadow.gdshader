// cast_shadow.gdshader: a fighter's own shape as a shadow on the floor under him (view/lighting.gd). The quad lies on the
// floor, his texture on it; each screen px of it looks up the one place in his drawing whose shadow falls there, so its
// edge is as fine as his own pixels (by game px it broke into coarse steps). Fainter toward its far end, no blur. In the air
// it stays on the floor, smaller and fainter (Lighting.Shade.show_of). Never an oval.
shader_type canvas_item;

uniform vec2 quad = vec2(400.0, 17.0);  // its size, game px; the point under him is (quad.x / 2, 3)
uniform vec2 ground = vec2(0.0);        // as in fighter_light.gdshader, and region, zoom
uniform vec4 region = vec4(0.0);
uniform float zoom = 1.0;
uniform float facing = 1.0;
uniform float lean = 0.5;               // px along the floor a px of his height: away from the light
uniform float fall = 0.14;              // px down the floor a px of his height
uniform float dark = 0.5;
uniform vec3 colour = vec3(0.0);
uniform vec2 span = vec2(-1000.0, 1000.0);  // the floor's ends, px from the point under him
uniform float deep = 18.0;              // px of floor before him: a thin platform has less
uniform float size = 1.0;               // of the whole shadow, smaller the higher he is
uniform bool planted = true;            // he stands on this floor: false in the air
uniform bool fine = true;               // false: one read a px, the shape as it is (Simple, Off)

varying float seen;  // the node's modulate

void vertex() {
	seen = COLOR.a;
}

// The texel whose shadow falls on floor point p; x < 0: none.
ivec2 from(vec2 p, float tall) {
	float hgt = p.y / fall;
	if (hgt <= 0.0 || hgt > tall) {
		return ivec2(-1);
	}
	vec2 at = ground + vec2((p.x - lean * hgt) * facing, -hgt) / zoom;
	if (at.x < region.x || at.y < region.y || at.x >= region.x + region.z || at.y >= region.y + region.w) {
		return ivec2(-1);
	}
	return ivec2(floor(at));
}

void fragment() {
	vec2 on = UV * quad - vec2(quad.x * 0.5, 3.0);
	vec2 p = vec2(on.x, on.y * (quad.y - 3.0) / deep) / size;  // on a thin platform it lies flatter, as much of him in it
	vec2 kept = round(vec2(textureSize(TEXTURE, 0)) * TEXTURE_PIXEL_SIZE * 2.0) / 2.0;  // as in fighter_light.gdshader: 0.5 for a sheet read at half size
	float a = 0.0;
	if (on.y <= deep && on.x >= span.x && on.x <= span.y) {
		float tall = (ground.y - region.y) * zoom;
		ivec2 s = from(p, tall);
		if (s.x >= 0 && texelFetch(TEXTURE, ivec2(vec2(s) * kept), 0).a >= 0.5) {
			float cover = 1.0;
			if (fine) {
				// no dashes and no streak one row thin: a neighbour 4 px along and one in the next row must be in shadow too. Away
				// from his body both next rows: a thin blade, a chain or a flail out there would lie loose beside him. Right at his
				// feet nothing is over it: that counts.
				ivec2 l = from(p - vec2(4.0, 0.0), tall);
				ivec2 r = from(p + vec2(4.0, 0.0), tall);
				ivec2 u = from(p - vec2(0.0, 1.0), tall);
				ivec2 b = from(p + vec2(0.0, 1.0), tall);
				ivec2 l1 = from(p - vec2(1.0, 0.0), tall);
				ivec2 r1 = from(p + vec2(1.0, 0.0), tall);
				bool wide = (l.x >= 0 && texelFetch(TEXTURE, ivec2(vec2(l) * kept), 0).a >= 0.5) || (r.x >= 0 && texelFetch(TEXTURE, ivec2(vec2(r) * kept), 0).a >= 0.5);
				float over = p.y <= 1.0 || (u.x >= 0 && texelFetch(TEXTURE, ivec2(vec2(u) * kept), 0).a >= 0.5) ? 1.0 : 0.0;
				float under = b.x >= 0 && texelFetch(TEXTURE, ivec2(vec2(b) * kept), 0).a >= 0.5 ? 1.0 : 0.0;
				float left = l1.x >= 0 && texelFetch(TEXTURE, ivec2(vec2(l1) * kept), 0).a >= 0.5 ? 1.0 : 0.0;
				float right = r1.x >= 0 && texelFetch(TEXTURE, ivec2(vec2(r1) * kept), 0).a >= 0.5 ? 1.0 : 0.0;
				// its outermost px half as dark: a softer edge, no blur
				cover = wide && over + under > (abs(p.x - lean * p.y / fall) < 14.0 ? 0.5 : 1.5) ? 0.5 + 0.125 * (over + under + left + right) : 0.0;
			}
			float part = on.y / deep;  // fainter evenly down the piece of floor: in three flat steps it showed a straight line across
			a = dark * cover * mix(1.0, 0.5, clamp(part, 0.0, 1.0));
		}
		if (planted && on.y < 12.0) {  // under each sole, straight down from it: his shadow begins at the foot itself, also the foot drawn higher or lower than the floor line
			for (int k = 0; k < 3; k++) {
				float up = k == 0 ? 1.0 : (k == 1 ? 2.5 : 4.0);
				vec2 at = ground + vec2(on.x * facing, on.y - up) / zoom;
				if (at.x >= region.x && at.y >= region.y && at.x < region.x + region.z && at.y < region.y + region.w && texelFetch(TEXTURE, ivec2(floor(at) * kept), 0).a >= 0.5) {
					a = max(a, dark * (1.0 - 0.2 * float(k)));
					break;
				}
			}
		}
	}
	COLOR = vec4(colour, a * seen);
}
