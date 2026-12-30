shader_type canvas_item;
// The burst's shockwave (view/shock_wave.gd): one multimesh of squares, each grain's way worked out here from the wave's age, so
// it costs one draw call and no script. INSTANCE_CUSTOM: its angle, two numbers of its own, and what it is (0 dust, 0.5 an ember, 1 dust on the deck).

uniform float age = -1.0;      // frames since the burst; under 0: nothing
uniform vec2 way = vec2(0.0);  // the blow's: the front runs farther and is denser there
uniform float reach = 300.0;   // art px
uniform float life = 32.0;
uniform vec2 deck = vec2(0.0); // the main floor's ends, art px from the burst,
uniform float ground = 1e6;    // and how far under it
uniform vec4 warm = vec4(1.0);
uniform vec4 dust = vec4(1.0);
uniform vec4 red = vec4(0.0);  // near the middle; its alpha 0: no blood
varying flat vec4 tone;

float front(float a) {  // uneven all round, thin in places
	return 0.62 + 0.2 * sin(a * 3.0 + 1.3) + 0.13 * sin(a * 7.0 + 4.1) + 0.08 * sin(a * 17.0 + 0.6);
}

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float t = age / life;
	vec2 pos;
	float seen;
	float size = 1.0 + floor(own.y * own.y * 2.9);
	vec3 colour = mix(dust.rgb, warm.rgb, 0.35 + 0.4 * own.z);
	if (own.w > 0.9) {  // it lies there until the front comes by, is lifted and sinks again
		float x = (own.x * 2.0 - 1.0) * reach * 1.05;
		float far = abs(x) / (reach * (1.0 + 0.3 * sign(x) * way.x) * 1.1);
		float since = age + log(max(1.0 - far, 0.001)) / 0.15;
		float up = max(since, 0.0) / 7.0;
		pos = vec2(x + sign(x) * (4.0 + 26.0 * own.z) * (1.0 - exp(-max(since, 0.0) * 0.12)), ground - (4.0 + 24.0 * own.y * own.z) * up * exp(1.0 - up) - 1.0);
		seen = float(since > 0.0 && far < 1.0) * float(pos.x > deck.x && pos.x < deck.y) * 0.75 * (1.0 - smoothstep(8.0, 24.0, since));
		colour = dust.rgb * (0.82 + 0.25 * own.y);
	} else {
		float a = own.x * TAU;
		vec2 dir = vec2(cos(a), sin(a));
		float lean = 1.0 + 0.45 * dot(dir, way);
		float layer = floor(own.z * 3.0) / 3.0;  // three depths, each slower than the one before
		float gone = 1.0 - exp(-age * (0.17 - 0.09 * layer));
		float far = reach * lean * (0.5 + 0.5 * front(a)) * (1.0 - 0.45 * layer) * gone * (1.0 - 0.4 * own.y * own.y * own.y - 0.06 * fract(own.z * 37.0));
		pos = dir * far * vec2(1.0, 0.74) + vec2(way.x * 10.0 * t, 5.0 * t * t * (1.0 + 4.0 * own.y));
		pos += vec2(sin(age * 0.21 + own.y * 40.0), cos(age * 0.17 + own.z * 40.0)) * 3.5 * t;
		if (pos.x > deck.x && pos.x < deck.y && pos.y > ground) {
			pos.y = ground - (pos.y - ground) * 0.22;  // off the deck, and along it
		}
		seen = smoothstep(0.28, 0.62, front(a) * (0.72 + 0.4 * lean * 0.5) + 0.35 * (own.y - 0.5)) * smoothstep(0.5, 2.5, age) * (1.0 - smoothstep(0.35, 0.95, t + 0.22 * (own.z - 0.5)));
		if (own.w > 0.4) {
			colour = warm.rgb * 1.25;
			size = 1.0 + float(own.y > 0.7);
			seen *= 0.7 + 0.3 * sin(age * 0.9 + own.y * 50.0);
		} else {
			seen *= 0.62;
		}
		float near = 1.0 - smoothstep(0.16, 0.5, far / reach);
		colour = mix(colour, red.rgb, red.a * near * step(own.z, 0.62));
	}
	size *= step(0.02, seen) * 0.8864;  // two of the fighters' drawn px
	VERTEX = VERTEX * size + floor(pos / 0.4432 + 0.5) * 0.4432;
	tone = vec4(min(colour, vec3(1.0)), seen);
}

void fragment() {
	COLOR = tone;
}
