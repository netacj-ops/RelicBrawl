// The painted ground that moves (view/stage_view.gd, a layer's "alive"): grass bends tuft by tuft under the wind, water
// rolls, a shaft of light swells. Only the picture's own pixels are moved, by whole ones. `moves` is the layer's mask:
// red what bends as grass, green what rolls as water, blue what brightens.

uniform sampler2D moves : filter_nearest, repeat_disable;
uniform vec2 place = vec2(0.0);  // the picture's corner, art px
uniform vec2 moves_at = vec2(0.0);  // the mask's: one mask serves every picture of a map
uniform float blow[33];          // the wind now, every 48 art px from -288 on
uniform float clock = 0.0;       // game frames
uniform float way = 1.0;         // 1 the wind goes right, -1 left
uniform vec4 field = vec4(0.0, 1.0, 40.0, 0.0);  // the grass: its far row, its near row, a near tuft's height, how far its tips go (art px)
uniform vec4 sea = vec4(0.0, 1.0, 0.0, 90.0);    // the water: its far row, its near row, how high a near wave lifts it, a near wave's length
uniform float pace = 1.0;        // the water's: a sea of clouds rolls slower
uniform float swell = 0.0;       // how much brighter the light is now

float some(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec4 moves_of(vec2 at) {
	ivec2 p = ivec2(at - moves_at);
	return any(lessThan(p, ivec2(0))) || any(greaterThanEqual(p, textureSize(moves, 0))) ? vec4(0.0) : texelFetch(moves, p, 0);
}

float wind_at(float x) {
	float k = clamp((x + 288.0) / 48.0, 0.0, 31.99);
	int i = int(k);
	return mix(blow[i], blow[i + 1], fract(k));
}

// How far tuft `c` of a row bends, 0 to about 1.2: the wind where it stands, and its own small sway.
float bend_of(float c, float row, float wide_px) {
	float own = some(vec2(c, row));
	float w = wind_at((c + 0.5) * wide_px);
	return w * (0.75 + 0.5 * own) + (0.08 + 0.14 * w) * sin(clock * (0.06 + 0.04 * own) + own * 6.283);
}

// The picture's pixel to show at `uv` (its own px), and how bright.
vec2 alive(vec2 uv, out float bright) {
	vec2 p = floor(uv);
	vec2 at = p + place;
	vec4 m = moves_of(at);
	bright = 1.0 + swell * m.b;
	if (field.w > 0.0 && at.y > field.x - field.z * 0.25) {
		// Rows of tufts, taller toward the viewer, each half a tuft in front of the last: the nearest that covers the pixel is seen
		float deep = field.y - field.x;
		float grow = 0.75 * field.z / deep;
		float tall_here = field.z * mix(0.25, 1.0, clamp((at.y - field.x) / deep, 0.0, 1.3));
		float r = 2.0 * log(tall_here / (0.25 * field.z)) / grow;
		for (int n = 1; n >= 0; n--) {
			float row = ceil(r + 0.001) + float(n);
			float tall = 0.25 * field.z * exp(row * 0.5 * grow);
			float root = field.x + (tall / field.z - 0.25) / 0.75 * deep;
			float q = (root - at.y) / tall;  // 0 its root, 1 its tip
			if (q < 0.0 || q > 1.0) {
				continue;
			}
			float wide_px = max(tall * 0.7, 6.0);
			float aside = 0.5 * mod(row, 2.0);
			float c = floor(at.x / wide_px + aside) - aside;
			float b = bend_of(c, row, wide_px);
			float tip = field.w * tall / field.z;
			float x = p.x - way * floor(tip * b * q * q + 0.5);
			float c2 = floor((x + place.x) / wide_px + aside) - aside;
			if (c2 != c) {  // a neighbour's blade leans in here
				b = bend_of(c2, row, wide_px);
				x = p.x - way * floor(tip * b * q * q + 0.5);
			}
			if (q > 0.5 + 0.5 * some(vec2(floor(x * 0.5), row))) {
				continue;  // between its tips: the row behind
			}
			vec2 from = vec2(x, p.y - floor(tip * b * q * 0.2 + 0.5));
			if (moves_of(from + place).r > 0.5) {
				bright += 0.22 * (wind_at(at.x) - 0.3) * clamp((at.y - field.x) / (0.3 * deep), 0.0, 1.0) * (0.7 + 0.3 * q);  // bands of light and dark run over the field: the gust's silver on bent blades
				return from + fract(uv);
			}
		}
	}
	if (sea.z > 0.0 && m.g > 0.5) {
		float t = clock * pace;
		float s = mix(0.2, 1.0, clamp((at.y - sea.x) / (sea.y - sea.x), 0.0, 1.0));
		float a = 6.283 * (at.x * way / (sea.w * s) + at.y / (sea.w * 0.42 * s));
		float b = 6.283 * (at.x * way / (sea.w * 1.7 * s) - at.y / (sea.w * 0.8 * s));
		float up = sin(a - t * 0.045) + 0.6 * sin(b - t * 0.031);
		vec2 from = p + floor(vec2(cos(a - t * 0.045) * 1.2, up) * sea.z * s * (0.8 + 0.5 * wind_at(at.x)) + 0.5);
		if (moves_of(from + place).g > 0.5) {
			bright += 0.1 * up * s;
			return from + fract(uv);
		}
	}
	return uv;
}
