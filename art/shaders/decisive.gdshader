// DECISIVE VICTORY (view/decisive.gd), one pass over the whole screen on a grid of 320 x 180: the dark, the blood on
// the glass, the words, the loser's body. A square is there or not there; only the dark over the arena is see-through. Every k_ is
// a row of Decisive.TABLE, in px of 480 x 270. The same sums draw the sample clips:
// redesigns/finisher/decisive/round5/film.py.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

const vec2 SIZE = vec2(320.0, 180.0);
const float S = 2.0 / 3.0;  // squares a px of the table
const vec3 RED[7] = { vec3(0.0275, 0.0078, 0.0157), vec3(0.0784, 0.0118, 0.0275), vec3(0.149, 0.0157, 0.0353), vec3(0.2431, 0.0235, 0.0471), vec3(0.3608, 0.0392, 0.0627), vec3(0.502, 0.0706, 0.0824), vec3(0.6745, 0.149, 0.1333) };
const vec2 HIT = vec2(236.0, 118.0);  // where the blood bursts from
const vec2 MID = vec2(240.0, 138.0);  // the words' middle

uniform sampler2D blood : filter_nearest;  // three pictures, one under the other: the splash, the burst, the spray over him
uniform sampler2D map : filter_nearest;  // three: how late a square fills, its shade, its runs | the letters' runs, how his cloth soaks, - | how late it is scraped, how clean, -
uniform sampler2D words : filter_nearest;  // sizes: 100, 108 %, the third is not used
uniform sampler2D body : filter_nearest;
uniform float him = 240.0;  // where the winner stands
uniform float k_dark = 0.0;
uniform float k_x = 240.0;
uniform float k_y = 0.0;
uniform float k_size = 0.0;
uniform float k_wide = 1.0;
uniform float k_high = 1.0;
uniform float k_turn = 0.0;
uniform float k_lit = 1.0;
uniform float k_soak = 0.0;
uniform float k_splash = 0.0;
uniform float k_fill = 0.0;
uniform float k_flow = 0.0;
uniform float k_over = 0.0;
uniform float k_wipe = -40.0;
uniform float k_dim = 1.0;
uniform float k_word = 1.0;
uniform float k_up = 0.0;
uniform float k_push = 1.0;  // how much nearer the words are
uniform float k_band = -99.0;
uniform float k_drip = 0.0;
uniform float k_burst = 1.0;
uniform float k_burst_a = 0.0;
uniform float k_drain = 0.0;
uniform float k_close = 0.0;
uniform float k_shift_x = 0.0;
uniform float k_shift_y = 0.0;
uniform float k_locked = 0.0;

vec4 cell(sampler2D from, float row, vec2 q) {
	return texelFetch(from, ivec2(clamp(q, vec2(0.0), SIZE - 1.0)) + ivec2(0, int(row) * 180), 0);
}

bool on_screen(vec2 q) {
	return q.x >= 0.0 && q.y >= 0.0 && q.x < SIZE.x && q.y < SIZE.y;
}

vec3 red(float k) {
	return RED[int(clamp(k, 0.0, 6.0))];
}

float steps(float v, float n) {
	return floor(v * n + 0.5) / n;
}

// Picture `row` of the blood, k times as big round mid (px of the table).
vec4 zoomed(float row, vec2 px, float k, vec2 mid) {
	vec2 at = floor(((px - mid) / k + mid) * S);
	return on_screen(at) ? cell(blood, row, at) : vec4(0.0);
}

vec2 mirrored(vec2 q) {
	return SIZE - 1.0 - abs(SIZE - 1.0 - abs(q));
}

vec4 behind(vec4 o, vec2 q) {
	vec2 px = (q + 0.5) / S;
	if (k_splash > 0.0) {
		vec3 m = cell(map, 0.0, q).rgb;
		bool full = k_fill * 1.75 - 0.25 - (m.r * 3.0 - 1.0) > 0.1;
		if (full) {
			o = vec4(red(1.0 + m.g * 2.2), 1.0);
		}
		vec4 s = zoomed(0.0, px, k_splash, HIT);
		if (s.a > 0.5 && (!full || max(s.r, max(s.g, s.b)) > (k_fill > 0.6 ? 0.3 : 0.0))) {
			o = vec4(s.rgb * (full ? 0.72 : 1.0), 1.0);
		}
		float late = m.b * 3.0;
		if (k_flow > late && late < 2.95) {
			o = vec4(k_flow - late < 0.04 ? RED[4] : RED[3], 1.0);
		}
		o = vec4(o.rgb * k_dim, 1.0 - (1.0 - o.a) * k_dim);
	}
	if (k_burst_a > 0.0) {
		vec4 s = zoomed(1.0, px, k_burst, MID);
		if (s.a > 0.5) {
			o = vec4(s.rgb * steps(0.45 + 0.55 * k_burst_a, 6.0), 1.0);
		}
	}
	if (k_drain > 0.0) {  // it runs off below: he stands there, dim
		float him_x = (px.x - him) / 100.0;
		float edge = 272.0 - 34.0 * k_drain - 42.0 * k_drain * exp(-him_x * him_x) + k_drain * 1.1 * (cell(map, 2.0, q).r * 330.0 - 30.0 - px.y);
		if (px.y - edge > 4.0) {
			o = vec4(0.0, 0.0, 0.0, 0.75);
		}
	}
	return o;
}

vec4 letters(vec4 o, vec2 q) {
	vec2 px = (q + 0.5) / S;
	if (k_up > 0.0) {
		q = floor(((px - MID) / k_push + MID) * S);
	}
	vec4 m = on_screen(q) ? cell(words, k_word > 1.0 ? 1.0 : 0.0, q) : vec4(0.0);
	float tone = m.a > 0.5 ? max(m.r, max(m.g, m.b)) : 0.0;
	bool shown = k_up > 0.0;
	float light = 1.0;
	if (!shown) {
		vec2 s = cell(map, 2.0, q).rg;
		float front = s.r * 330.0 - 30.0 - k_wipe;
		bool gone = front < 0.0;
		bool clean = gone && s.g > 0.52;
		if (clean) {
			o = vec4((s.g > 0.93 ? vec3(0.118, 0.094, 0.118) : vec3(0.067, 0.043, 0.063)) * k_dim, 1.0);
		} else if (gone && s.g > 0.01) {
			o = vec4(red(1.0 + s.g * 9.0) * k_dim, 1.0);
		}
		shown = clean;  // his body scrapes them clean, brightest just over his head
		light = (front > -46.0 && tone > 0.5 ? 1.45 : (front > -90.0 ? 0.85 : 0.6)) * k_dim;  // the black swallows them again
	}
	if (abs(px.x + 0.45 * px.y - k_band) < 12.0 && tone > 0.42 && px.y < 175.0) {
		light += 0.55;
	}
	if (shown && m.a > 0.5) {
		o = vec4(min(m.rgb * light, vec3(0.93)), 1.0);
	}
	float late = on_screen(q) ? cell(map, 1.0, q).r * 3.0 : 3.0;
	if (k_up > 0.0 && k_drip > late && late < 2.95) {
		o = vec4(k_drip - late < 0.05 ? RED[6] : RED[4], 1.0);
	}
	return o;
}

vec4 dead(vec4 o, vec2 q) {
	vec2 d = (q + 0.5) / S - vec2(k_x, k_y);
	float a = radians(k_turn);
	vec2 e = d * S / k_size / vec2(k_wide, k_high);
	vec2 full = vec2(textureSize(body, 0));
	vec2 at = floor(vec2(cos(a) * e.x + sin(a) * e.y, cos(a) * e.y - sin(a) * e.x) + full / 2.0);
	if (at.x < 0.0 || at.y < 0.0 || at.x >= full.x || at.y >= full.y) {
		return o;
	}
	vec4 c = texelFetch(body, ivec2(at), 0);
	if (c.a < 0.5) {
		return o;
	}
	float soaks = cell(map, 1.0, floor(at / full * SIZE)).g;
	float own = max(c.r, max(c.g, c.b));
	float light = steps(clamp(0.84 + 0.5 * (d.x - d.y) / (240.0 * k_size) + 0.5 * (soaks - 0.5) + 0.3 * (own - 0.5), 0.55, 1.0), 5.0) * k_lit;  // it falls off in steps that follow his shapes
	vec3 p = c.rgb * light;
	float cloth = p.g > p.r * 0.72 ? clamp((p.r - p.b) * 4.25, 0.0, 1.0) : 0.0;
	if (c.a > 0.9 && soaks - 1.0 + k_soak + 0.1 * cloth > 0.13) {  // less alpha: a face that stays readable
		p = red(min(1.4 + own * 3.2 * min(light + 0.15, 1.0), 5.0));
	}
	return vec4(p, 1.0);
}

void fragment() {
	vec2 still = floor(UV * SIZE);
	vec2 q = mirrored(still - vec2(k_shift_x, k_shift_y));
	vec4 o = behind(vec4(vec3(0.02, 0.027, 0.035) * k_dark, k_dark), q);
	if (k_locked > 0.0) {  // the words stand, only the blood behind them shakes
		q = still;
	}
	if (k_splash > 0.0) {
		o = letters(o, q);
	}
	if (k_size > 0.0) {
		o = dead(o, q);
	}
	if (k_over > 0.5) {
		vec4 s = cell(blood, 2.0, q);
		if (s.a > 0.5) {
			o = vec4(s.rgb, 1.0);
		}
	}
	if (k_close > 0.0 && cell(map, 2.0, q).r * 330.0 - 30.0 < k_close * 330.0 - 25.0) {
		o = vec4(RED[0], 1.0);
	}
	COLOR = o;
}
