// shield_bubble.gdshader: the held shield bubble. The owner: "a translucent shimmering animated shield bubble that
// looks cool and on theme"; of the SH sample's two he picked A, the clean glass. A glass ball in the player's colour
// with a bronze rim: a Bayer-dithered tint (clear in the middle, denser at the edge), a hard rim, a sheen that travels
// round it, a slow breath, twinkles and a ripple where it is hit (both real pixelfx frames, tools/art/fx/shield_fx.py).
// As it weakens it shrinks (the quad, by Fighter.shield_circle()), turns a dull ember red and gains a dark outline, so
// it still reads on sand. While held a bright band crosses the glass, the rim wobbles by 1 px and cracks grow in from
// the edge of a weak one; a hit dents the rim where it landed.
//  Worked out per art pixel and per tick (2 sim frames): nothing blends between pixels or
// drawings, and nothing here reads a clock: view/main.gd hands it sim frames. docs/handoff/shield-bubble.md.
shader_type canvas_item;

uniform vec3 colour = vec3(0.85, 0.25, 0.25);  // the player's colour, sRGB
uniform float health : hint_range(0.0, 1.0) = 1.0;
uniform float px = 102.0;        // art px across the quad (the bubble's diameter plus 2), as today
uniform int tick = 0;            // sim.frame / 2: the shimmer's clock (a paused fight holds still)
uniform int age = 99;            // ticks since the shield went up: drawing 0 is a half dither, then it is whole
uniform int hit_age = -1;        // ticks since the last shield_hit, -1 or past 7: no ripple
uniform vec2 hit_dir = vec2(1.0, 0.0);  // from the bubble's centre toward the hit point
uniform sampler2D twinkle : filter_nearest;  // art/fx/shield_twinkle.png: 18 cells of 9x9 (fx.json; a test holds them to it)
uniform sampler2D ripple : filter_nearest;   // art/fx/shield_ripple.png: 8 cells of 73x21

const vec3 BRONZE = vec3(0.745, 0.525, 0.227);   // #be863a, STYLE.md's bronze trim
const vec3 BRONZE_DARK = vec3(0.329, 0.212, 0.094);  // #543618
const vec3 INK = vec3(0.157, 0.094, 0.047);      // #28180c: the weak shield's outline
const vec3 GILT = vec3(0.980, 0.863, 0.588);     // #fadc96
const vec3 EMBER = vec3(0.56, 0.17, 0.12);       // a dull ember red: the weak shield
const vec3 EMBER_LIT = vec3(0.824, 0.275, 0.165);  // #d2462a, its rim
const int BAND = 45;             // ticks from one bright band across the glass to the next (1.5 s)
const int SHEEN_LAP = 96;        // ticks for the sheen to go round once (3.2 s)
const int BREATH = 72;           // ticks for one breath (2.4 s): 4 held levels up, 4 down
const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 cell = floor(UV * px);
	vec2 p = cell + 0.5 - px * 0.5;            // this art pixel's centre, from the bubble's
	float r = px * 0.5 - 1.0;
	float d = length(p);
	float ang = atan(p.y, p.x);                // y down: the top is -PI/2
	if (r > 14.0) {
		r -= step(0.45, sin(ang * 3.0 + float(tick * 2 / 5) * 0.9));  // the rim's wobble, 12 steps a second
		if (hit_age >= 0 && hit_age < 3) {         // the dent where it was hit, 3 drawings, always inward
			r -= floor((7.0 - 2.0 * float(hit_age)) * smoothstep(0.78, 0.98, dot(p / max(d, 0.5), hit_dir)) + 0.5);
		}
	}
	float bay = (BAYER[int(mod(cell.y, 4.0)) * 4 + int(mod(cell.x, 4.0))] + 0.5) / 16.0;
	vec4 c = vec4(0.0);
	float weak = pow(1.0 - health, 1.5);
	if (d >= r && d < r + 1.0 && weak > 0.2 && (age > 0 || bay < 0.5)) {
		c = vec4(INK, weak > 0.5 ? 0.85 : 0.45);  // the dark outline, in two held steps: bronze and ember alone sink into sand
	}
	if (d < r && (age > 0 || bay < 0.5)) {
		vec3 col = mix(colour, EMBER, weak * 0.6);  // not all the way: whose bubble it is must still show
		vec3 light = mix(col, vec3(1.0), 0.45 * (1.0 - weak));   // the weak shield loses its shine
		int b = (tick % BREATH) / (BREATH / 8);
		float breath = float(b < 4 ? b : 7 - b);                       // 0 1 2 3 3 2 1 0
		float bump = (hit_age >= 0 && hit_age < 3) ? 0.08 : 0.0;       // a hit: one dither level denser, 3 drawings
		float k = d / r;
		float dens = 0.03 + 0.62 * pow(k, 2.6) + 0.025 * breath + bump + 0.3 * weak;  // the weak one: a denser, redder ember
		c = vec4(col, dens > bay ? 0.36 + 0.15 * weak : 0.07 + 0.1 * weak);                       // the soft dither: clear middle, denser edge
		// the bright band: a slanted stripe that crosses in 1 s, its edges dithered
		float band = abs((p.x + p.y * 0.5) / r - mix(-1.5, 1.5, float(tick % BAND) / 30.0));
		if (band < 0.09 || (band < 0.17 && bay < 0.5)) {
			c = vec4(light, 0.42 - 0.14 * weak);
		}
		// the cracks of a weak shield: 6 jagged lines from the edge inward, longer as it weakens
		for (int s = 0; s < 6; s++) {
			float a = (float(s) + 0.7 * hash(float(s) + 3.0)) * TAU / 6.0;
			float along = dot(p, vec2(cos(a), sin(a)));
			float n = along / 5.0;
			float seed = float(s) * 31.0;
			float jag = (mix(hash(floor(n) + seed), hash(floor(n) + 1.0 + seed), fract(n)) - 0.5) * 7.0;
			float into = clamp((0.6 - health) / 0.4, 0.0, 1.0) * (0.45 + 0.4 * hash(seed + 0.5));
			if (along > r * (1.0 - into) && abs(dot(p, vec2(-sin(a), cos(a))) - jag) < 0.8) {
				c = vec4(mix(GILT, vec3(1.0), 0.4), 0.85);
			}
		}
		// the glass highlight: a short arc on the upper left, its ends dithered
		float hl = 1.0 - abs(ang + 2.25) / 0.5;
		if (d >= r - 7.0 && d < r - 5.0 && hl > 0.0 && r > 14.0 && (hl > 0.35 || bay < 0.5)) {
			c = vec4(light, 0.5);
		}
		// the ripple of a hit: pixelfx water/ripples, laid along the surface where it was struck
		if (hit_age >= 0 && hit_age < 8 && d < r - 2.0) {
			vec2 q = p - (floor(hit_dir * r * 0.62) + 0.5);
			if (abs(hit_dir.x) > abs(hit_dir.y)) {
				q = q.yx;                                              // a side hit: the ellipse stands up
			}
			ivec2 t = ivec2(int(floor(q.x)) + 36, int(floor(q.y)) + 10);
			if (t.x >= 0 && t.x < 73 && t.y >= 0 && t.y < 21 && texelFetch(ripple, ivec2(hit_age * 73 + t.x, t.y), 0).a > 0.5) {
				c = vec4(light, 0.8);
			}
		}
		// the twinkles: pixelfx collect-burst's own wink, at a new spot each time, fewer as the shield weakens
		for (int s = 0; s < 3; s++) {
			int period = s == 0 ? 29 : (s == 1 ? 41 : 53);             // uneven on purpose: they never fall in step
			int t = (tick + s * 29) % period;
			float turn = float((tick + s * 29) / period) * 3.0 + float(s);
			if (t < 18 && health > float(s) * 0.3 + 0.1 && r > 12.0) {
				vec2 at = floor(vec2(cos(hash(turn) * TAU), sin(hash(turn) * TAU)) * r * mix(0.5, 0.78, hash(turn + 0.5)));
				ivec2 q = ivec2(floor(p - at)) + 4;
				if (q.x >= 0 && q.x < 9 && q.y >= 0 && q.y < 9 && texelFetch(twinkle, ivec2(t * 9 + q.x, q.y), 0).a > 0.5) {
					c = vec4(mix(GILT, vec3(1.0), 0.5), 0.9);
				}
			}
		}
		// the rim: 1 px of bronze outside, 1 px of the player's colour inside it; the sheen runs round both
		float behind = mod(float(tick % SHEEN_LAP) / float(SHEEN_LAP) * TAU - ang + TAU * 2.0, TAU);  // rad behind its head
		bool lit = behind < 0.45 || (behind < 1.1 && bay < 0.5);       // a bright head and a dithered tail
		if (d >= r - 1.0) {
			c = vec4(lit ? GILT : mix(BRONZE, BRONZE_DARK, weak * 0.6), 0.9);
		} else if (d >= r - 2.0) {
			c = vec4(lit ? vec3(1.0) : mix(light, EMBER_LIT, weak), lit ? 0.9 : 0.7 + 0.2 * weak);
		} else if (d >= r - 3.0 && behind < 0.25) {
			c = vec4(1.0, 1.0, 1.0, 0.7);                              // the head is 1 px thicker
		}
	}
	COLOR = c;
}
