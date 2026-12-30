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
	// Only as much floor as this drawing's shadow can reach, and some px round it: the rest of the quad stayed empty dot by dot.
	float tall = (ground.y - region.y) * zoom;
	float down = min(deep, tall * fall * size * deep / (quad.y - 3.0));
	float high = max(min(tall, down * (quad.y - 3.0) / deep / size / fall), 0.0) + 15.0;
	vec2 wide = (vec2(0.0, region.z) + region.x - ground.x) * zoom * facing;
	float left = min(wide.x, wide.y) + min(lean * high, 0.0) - 4.0;
	float right = max(wide.x, wide.y) + max(lean * high, 0.0) + 4.0;
	vec2 on = UV * quad - vec2(quad.x * 0.5, 3.0);
	vec2 near = vec2(clamp(on.x, max(min(left, left * size), span.x), min(max(right, right * size), span.y)), min(on.y, max(down, 1.0) + 1.0));
	near.x = clamp(near.x, -quad.x * 0.5, quad.x * 0.5);
	VERTEX += near - on;
	UV = (near + vec2(quad.x * 0.5, 3.0)) / quad;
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

// Floor point q lies in his shadow. A macro: TEXTURE is read in fragment() only.
#define IN_IT(q) (from(q, tall).x >= 0 && texelFetch(TEXTURE, ivec2(vec2(from(q, tall)) * kept), 0).a >= 0.5)

// His drawing is solid `up` px over floor point q, and 5 px further up as well: a foot, not a staff's end, a feather's tip or an axe's corner.
#define SOLID(q) (ground.x + (q).x * facing / zoom >= region.x && ground.y + (q).y / zoom >= region.y && ground.x + (q).x * facing / zoom < region.x + region.z && ground.y + (q).y / zoom < region.y + region.w && texelFetch(TEXTURE, ivec2(floor(ground + vec2((q).x * facing, (q).y) / zoom) * kept), 0).a >= 0.5)
#define FOOT(q, up) (SOLID((q) - vec2(lean * up * 1.5, up)) && SOLID((q) - vec2(lean * up * 1.5, up + 5.0)))  // leaning as the shadow does: a wedge toward it, no box
#define UNDER(q) (FOOT(q, 1.0) || FOOT(q, 2.0) || FOOT(q, 3.0) || FOOT(q, 4.0) || FOOT(q, 5.0))

void fragment() {
	vec2 on = UV * quad - vec2(quad.x * 0.5, 3.0);
	vec2 p = vec2(on.x, on.y * (quad.y - 3.0) / deep) / size;  // on a thin platform it lies flatter, as much of him in it
	vec2 kept = round(vec2(textureSize(TEXTURE, 0)) * TEXTURE_PIXEL_SIZE * 2.0) / 2.0;  // as in fighter_light.gdshader: 0.5 for a sheet read at half size
	float a = 0.0;
	if (on.y <= deep && on.x >= span.x && on.x <= span.y) {
		float tall = (ground.y - region.y) * zoom;
		if (IN_IT(p)) {
			float cover = 1.0;
			if (fine) {
				// a clean edge: a px counts with most of the eight round it, so no comb lines, dots or one-row streaks; the row at
				// the soles has nothing over it and counts as it is, so his shadow begins at each sole, as wide as the sole
				float n = 0.0;
				for (int j = -1; j <= 1; j++) {
					for (int i = -1; i <= 1; i++) {
						if ((i != 0 || j != 0) && IN_IT(p + vec2(float(i), float(j)))) {
							n += 1.0;
						}
					}
				}
				n = p.y <= 1.0 ? n + 3.0 : n;
				cover = n >= 4.0 ? 0.5 + 0.5 * clamp((n - 4.0) / 4.0, 0.0, 1.0) : 0.0;  // its outermost px half as dark: a softer edge, no blur
				// beside his body only a broad piece counts: a blade's, a chain's or a flail's scrap would lie loose there
				if (n < 8.0 && p.y > 6.0 && abs(p.x - lean * p.y / fall) >= 14.0 && !(IN_IT(p - vec2(2.0, 0.0))
						&& IN_IT(p + vec2(2.0, 0.0)) && IN_IT(p - vec2(0.0, 2.0)) && IN_IT(p + vec2(0.0, 2.0)))) {
					cover = 0.0;
				}
			}
			float part = on.y / deep;  // fainter evenly down the piece of floor: in three flat steps it showed a straight line across
			a = dark * cover * mix(1.0, 0.5, clamp(part, 0.0, 1.0));
		}
		// A sole drawn over the floor line (the front foot of a stance stands a few px higher): the floor between it and the
		// line is in shadow too, in the shadow's own tone, its lowest row a px shorter at each end so it is no square block.
		vec2 w = floor(on) + 0.5;  // in whole game px: by screen px the toe's taper drew a comb
		if (planted && w.y < 1.0 && UNDER(w) && (w.y < 0.0 || (UNDER(w - vec2(1.0, 0.0)) && UNDER(w + vec2(1.0, 0.0))))) {
			a = max(a, dark);
		}
	}
	COLOR = vec4(colour, a * seen);
}
