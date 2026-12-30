shader_type canvas_item;
// The burst's shockwave (view/shock_wave.gd): one multimesh of short streaks, each grain's way worked out here from the wave's
// age, so it costs one draw call and no script. INSTANCE_CUSTOM: its angle, two numbers of its own, and what it is (0 the
// front, 0.25 a soft puff of lit dust, 0.5 an ember, 0.75 the thinner band after it, 1 dust on the deck).

uniform float age = -1.0;      // frames since the burst; under 0: nothing
uniform float pace = 0.12;     // how soon it is spent
uniform vec2 way = vec2(0.0);  // the blow's: the front runs farther and is denser there
uniform float reach = 300.0;   // art px
uniform float life = 32.0;
uniform vec2 deck = vec2(0.0); // the main floor's ends, art px from the burst,
uniform float ground = 1e6;    // and how far under it
uniform vec4 warm = vec4(1.0);
uniform vec4 dust = vec4(1.0);
uniform vec4 red = vec4(0.0);  // near the middle; its alpha 0: no blood
varying flat vec4 tone;
varying flat float puff;

float front(float a) {  // torn: never a ring
	return 0.6 + 0.09 * sin(a * 2.0 + 1.0) + 0.12 * sin(a * 5.0 + 4.1) + 0.1 * sin(a * 11.0 + 0.6) + 0.08 * sin(a * 23.0 + 2.0) + 0.05 * sin(a * 47.0);
}

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float t = age / life;
	vec2 pos;
	vec2 along;  // the way it flies: it is drawn long that way
	float seen;
	float len;
	float wide = own.y * own.z > 0.6 ? 1.7 : 0.85;
	puff = float(own.w > 0.2 && own.w < 0.3);
	vec3 bright = mix(dust.rgb, warm.rgb, 0.55) * 1.1;
	vec3 colour = mix(dust.rgb * 0.5, bright, own.z);
	if (own.w > 0.9) {  // it lies there until the front comes by, is thrown up and sinks again
		float x = (own.x * 2.0 - 1.0) * reach * 1.05;
		float far = abs(x) / (reach * (1.0 + 0.4 * sign(x) * way.x) * 1.1);
		float since = age + log(max(1.0 - far, 0.001)) / pace;
		float up = max(since, 0.0) / 6.0;
		pos = vec2(x + sign(x) * (6.0 + 40.0 * own.z) * (1.0 - exp(-max(since, 0.0) * 0.14)), ground - (3.0 + 58.0 * own.y * own.y * own.z) * up * exp(1.0 - up) - 1.0);
		along = vec2(sign(x), up - 1.0);
		len = 2.0 + 5.0 * own.z * exp(-max(since, 0.0) * 0.15);
		seen = float(since > 0.0 && far < 1.0) * float(pos.x > deck.x && pos.x < deck.y) * 0.9 * (1.0 - smoothstep(8.0, 22.0, since));
	} else {
		float a = own.x * TAU;
		vec2 dir = vec2(cos(a), sin(a));
		float lean = 1.0 + 0.55 * dot(dir, way);
		float after = float(own.w > 0.7);
		float s = max(age - 5.0 * after, 0.0);
		float left = exp(-s * pace);
		float far = reach * lean * (0.62 + 0.36 * front(a)) * (1.0 - left) * (1.0 - 0.3 * after);
		// close behind its edge, fewer and fewer farther back
		far = max(far - pow(own.y, 1.7) * mix(120.0, 50.0, after) * (0.2 + 1.2 * front(a * 2.0 + 1.0)) * (1.1 - left), 3.0 * own.y);
		pos = dir * far * vec2(1.0, 0.78) + vec2(way.x * 10.0 * t, 5.0 * t * t * (1.0 + 3.0 * own.z));
		pos += vec2(sin(age * 0.21 + own.y * 40.0), cos(age * 0.17 + own.z * 40.0)) * 2.5 * t;
		along = dir * vec2(1.0, 0.78);
		along += vec2(-along.y, along.x) * 0.7 * (fract(own.z * 91.0) - 0.5);  // never all one way
		seen = 1.0;
		if (pos.y > ground && pos.x > deck.x && pos.x < deck.y) {  // off the deck, and along it
			pos.y = ground - 1.0 - fract(own.z * 37.0) * 9.0 * (1.0 - t);
			along = vec2(sign(dir.x), 0.0);
		}
		len = clamp(reach * lean * left * pace * 0.32, 1.6, 11.0) * (0.2 + 1.0 * own.z * own.z);
		seen *= smoothstep(0.4, 0.75, front(a + 1.7) + 0.35 * (own.z - 0.5) + 0.15 * own.y) * mix(0.12, 1.0, smoothstep(0.6, 1.35, lean));
		seen *= mix(0.9, 0.35, own.y) * (1.0 - 0.35 * after) * smoothstep(0.0, 1.5, s) * (1.0 - smoothstep(0.5, 1.0, t + 0.2 * (own.z - 0.5)));
		if (puff > 0.5) {
			colour = mix(dust.rgb, warm.rgb, 0.6);
			len = wide = (70.0 + 80.0 * own.y) / 0.6648;
			seen = 0.07 * smoothstep(0.5, 3.0, age) * mix(0.3, 1.0, smoothstep(0.6, 1.25, lean)) * (1.0 - smoothstep(0.3, 0.95, t));
		} else if (own.w > 0.4 && own.w < 0.6) {
			colour = warm.rgb * 1.15;
			len *= 0.6;
			seen = min(seen * 1.4, 1.0) * (0.75 + 0.25 * sin(age * 0.9 + own.y * 50.0));
		}
		colour = mix(colour, red.rgb, red.a * (1.0 - smoothstep(0.14, 0.42, far / reach)) * step(own.z, 0.6) * (1.0 - puff));
	}
	float turn = floor(atan(along.y, along.x) / (PI / 12.0) + 0.5) * PI / 12.0;
	along = vec2(cos(turn), sin(turn));
	VERTEX = (along * VERTEX.x * len + vec2(-along.y, along.x) * VERTEX.y * wide) * 0.6648 * step(0.004, seen)  // one and a half of the fighters' drawn px
			+ floor(pos / 0.4432 + 0.5) * 0.4432;
	tone = vec4(min(colour, vec3(1.0)), seen);
}

void fragment() {
	COLOR = tone;
	if (puff > 0.5) {  // a breath of lit dust, without an edge
		float off = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
		COLOR.a *= off * off * (3.0 - 2.0 * off);
	}
}
