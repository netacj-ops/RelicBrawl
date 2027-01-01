shader_type canvas_item;
// A spirit animal of light and grains (view/beast.gd): its body, the poses before, the veil behind it, and its grains, which
// are worked out here from their birth alone. A corner of the body says in COLOR: how much of it is there, how far from its
// tail, what it is (0 body, 0.5 veil, 1 an earlier pose), its strength. A grain's UV.x is under 0.

const float ART = 2.0;
const float GRIDS[4] = {1.0, 0.55, 0.4432, 0.4809};  // as in spirit.gdshader

uniform vec4 way[96];  // where the animal is at each tick: world px, its turn
uniform vec2 foes[7];  // a foe stays readable behind it
uniform float age;
uniform float side = 1.0;
uniform float px = 1.0;  // art px of a texel
uniform float full = 0.0;
uniform vec2 band = vec2(-9.0, 0.0);  // the light that runs through it: where, how strong
uniform vec3 lead = vec3(1.0, 0.0, 0.0);  // the way it goes, on its drawing, and how fast (0 to 1)
uniform vec3 pale = vec3(1.0);  // its fighter's own light
uniform vec3 deep = vec3(0.5);  // and the dark threads of its veil, for a pale map
uniform vec3 mid = vec3(0.6);  // the middle tone a solid animal comes apart in: its black lines and white lights alone look like picture noise
uniform float solid = 0.0;  // 1: painted through, not a drawing of light
uniform float clear = 0.0;  // 1: a small one while it can hit: a calm, close body with a darker rim, to be read at a glance
uniform float ghost = 0.0;  // over 0: the drawing stays whole and is seen through, so much of it is there; its outline, head and eyes are firmer
uniform float lift = 0.0;  // how far the darkest parts of a see-through one are lightened, for a dark map; its outline stays
uniform float broad = 1.0;  // how broad its veil is: a broad one has more threads, no thicker ones
uniform vec2 rest = vec2(0.0);  // the tick its blow stood still at, and how long: what was loose by then flies on
uniform vec3 air = vec3(1.0);  // the light of a picture it stands in (the title): a modulate would change what its corners say
uniform float gone = 999.0;  // the tick its next drawing took over: nothing leaves it after that

varying vec2 art;
varying vec4 says;
varying vec2 at;
varying flat float loose;

float hash(ivec2 p) {
	vec3 q = fract(vec3(float(p.x), float(p.y), float(p.x)) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + ivec2(1, 0)), f.x), mix(hash(i + ivec2(0, 1)), hash(i + ivec2(1, 1)), f.x), f.y);
}

vec2 turned(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

void vertex() {
	loose = step(UV.x, -0.5);
	if (loose > 0.5) {
		// VERTEX: its place on the animal, art px; CUSTOM0: born, life, speed; UV: -1 - corner - 4 * its place in a streak, 8 * kind + size
		int id = int(-UV.x - 0.5);
		float link = float(id / 4);
		vec2 corner = vec2(float(id % 4 == 1 || id % 4 == 2), float(id % 4 >= 2));
		float kind = floor(UV.y / 8.0);  // 0 it gathers, 1 it streams off, 2 it drifts, sinks and comes and goes, 3 dust off the floor
		float size = UV.y - kind * 8.0;
		float life = CUSTOM0.y;
		float a = age - CUSTOM0.x;
		if (a >= 0.0 && CUSTOM0.x <= rest.x) a += rest.y;
		float u = clamp(a / life, 0.0, 1.0);
		float when = clamp(CUSTOM0.x + (kind < 0.5 ? life : 0.0), 0.0, 94.0);
		vec4 w0 = way[int(when)];
		vec4 w1 = way[int(when) + 1];
		vec4 w = mix(w0, w1, fract(when));
		float odd = fract(dot(VERTEX, vec2(0.731, 0.417)) + CUSTOM0.x * 0.37) * 6.2832;
		vec2 v = CUSTOM0.zw;
		vec2 off;
		vec2 to;
		if (kind < 0.5) {
			off = turned(v, (1.0 - u) * 0.9) * (1.0 - u) * (1.0 - u);
			to = -off;
		} else {
			float far = (1.0 - pow(0.9, a)) * 10.0;
			vec2 with = clamp((w1.xy - w0.xy) * ART * vec2(side, 1.0), vec2(-16.0), vec2(16.0)) * 0.13;  // a little of the animal's own speed
			float fall = kind > 2.5 ? 0.035 : kind > 1.5 ? 0.012 : 0.0;
			off = (v + with) * far + vec2(0.0, fall * a * a + sin(a * 0.22 + odd) * 1.2);
			to = (v + with) * pow(0.9, a);
			if (kind > 2.5) off.y = min(off.y, 1.0);  // no lower than the floor it came from
		}
		off -= to / max(length(to), 0.01) * link * size * px * min(1.0, length(to) * 2.0);
		vec2 on = w.xy + (turned(VERTEX, w.z) + off) * vec2(side, 1.0) / ART;
		float there = step(0.0, a) * step(a, life) * step(CUSTOM0.x, gone);
		float seen = full * COLOR.a * pow(0.9, link);
		if (kind < 0.5) seen *= 0.15 + 0.85 * u;
		else if (kind < 1.5) seen *= smoothstep(-0.05, 0.1, u) * (1.0 - u * u) * (0.75 + 0.25 * cos(a * 0.7 + odd));
		else if (kind < 2.5) seen *= sin(3.1416 * u) * (0.55 + 0.45 * cos(a * 0.38 + odd));
		else seen *= smoothstep(-0.05, 0.12, u) * (1.0 - u * u);
		for (int k = 0; k < 7; k++) {
			float near = step(foes[k].y - 60.0, on.y) * step(on.y, foes[k].y + 8.0);
			seen *= mix(1.0, mix(0.65, 1.0, smoothstep(9.0, 20.0, abs(on.x - foes[k].x))), near);
		}
		float glint = kind > 0.5 && kind < 2.5 ? smoothstep(0.8, 1.0, cos(a * 0.55 + odd * 3.0)) : 0.0;
		says = vec4(mix(COLOR.rgb, pale, glint * 0.7), seen);
		VERTEX = (floor(on * ART / px) + corner * size * there) * px / ART;  // on the drawings' own pixels
	} else {
		int grid = int(UV.x * 0.5 + 0.01);
		art = VERTEX * ART / GRIDS[grid];
		at = UV - vec2(float(grid) * 2.0, 0.0);
		says = COLOR;
	}
}

void fragment() {
	if (loose > 0.5) {
		COLOR = vec4(says.rgb * air, says.a);
	} else {
		vec2 to = floor(art) + 0.5 - art;
		vec2 uv = at + dFdx(at) * (to.x / dFdx(art.x)) + dFdy(at) * (to.y / dFdy(art.y));
		if (says.b > 0.25 && says.b < 0.75) {  // the veil: long soft threads, finest at its end
			float thread = soft(vec2(uv.x * 5.0 + age * 0.12, uv.y * 26.0 * broad)) * 0.65 + soft(vec2(uv.x * 11.0, uv.y * 61.0 * broad)) * 0.35;
			float v = pow(clamp(1.0 - uv.x, 0.0, 1.0), 0.9) * sin(3.1416 * clamp(uv.y, 0.0, 1.0)) * smoothstep(0.28, 0.72, thread) * smoothstep(0.0, 0.2, uv.x);
			v = floor(v * 5.0 + hash(ivec2(floor(art))) * 0.9) / 5.0;
			COLOR = vec4(mix(pale, deep, 0.6 * step(0.62 - 0.12 * solid, soft(vec2(uv.x * 4.0 + 9.0, uv.y * 41.0 * broad)))), v * (0.6 + 0.4 * solid - 0.25 * clear) * says.a);
		} else if (ghost > 0.0) {
			ivec2 size = textureSize(TEXTURE, 0);
			ivec2 p = clamp(ivec2(floor(uv * vec2(size))), ivec2(0), size - 1);
			vec4 c = texelFetch(TEXTURE, p, 0);
			vec3 ink = c.rgb;
			if (says.b < 0.06 || says.b > 0.75) c.rgb = mix(c.rgb, mid, lift * smoothstep(0.5, 0.1, dot(c.rgb, vec3(0.3, 0.6, 0.1))));
			if (says.b < 0.06) {
				float in_all = min(min(texelFetch(TEXTURE, clamp(p + ivec2(1, 0), ivec2(0), size - 1), 0).a, texelFetch(TEXTURE, clamp(p - ivec2(1, 0), ivec2(0), size - 1), 0).a),
						min(texelFetch(TEXTURE, clamp(p + ivec2(0, 1), ivec2(0), size - 1), 0).a, texelFetch(TEXTURE, clamp(p - ivec2(0, 1), ivec2(0), size - 1), 0).a));
				float head = smoothstep(0.72, 0.9, says.g);
				float firm = max(step(in_all, 0.4), head * 0.7);
				c.rgb = mix(c.rgb, ink, step(in_all, 0.4));
				float eye = head * smoothstep(0.3, 0.45, c.r - c.b);
				float d = abs(says.g - band.x);
				c.rgb = mix(c.rgb, pale, smoothstep(0.25, 0.0, d) * band.y * 0.35);
				c.a *= mix(mix(ghost, 0.92, firm), 1.0, eye);
			}
			if (says.b < 0.06 || says.b > 0.75) {  // in and out softly, as breath on glass: never grain by grain
				float wisp = soft(vec2(p) / vec2(22.0, 11.0)) * 0.5;
				c.a *= smoothstep(wisp, wisp + 0.5, says.r);
			}
			COLOR = vec4(c.rgb * air, c.a * says.a);
		} else {
			ivec2 size = textureSize(TEXTURE, 0);
			ivec2 p = clamp(ivec2(floor(uv * vec2(size))), ivec2(0), size - 1);
			vec4 c = texelFetch(TEXTURE, p, 0);
			float bright = max(c.r, c.g);
			float wisp = soft(vec2(p) / vec2(22.0, 11.0));
			float left = says.r + 0.002 - (mix(hash(p), hash(p / 2 + 7), 0.6 * solid) * 0.5 + wisp * 0.35 + 0.15 * (1.0 - bright));  // it comes and goes grain by grain, its lines first and last
			c.a *= mix(step(0.0, left), smoothstep(0.0, 0.22, left + 0.22 * smoothstep(0.9, 1.0, says.r)), solid);
			float loosens = solid * smoothstep(1.0, 0.7, says.r);
			c.rgb = mix(c.rgb, mid * (0.75 + 0.55 * dot(c.rgb, vec3(0.3, 0.6, 0.1))), 0.8 * loosens);
			c.rgb = mix(c.rgb, pale, (0.6 - 0.35 * solid) * step(says.r, 0.98) * step(left, 0.06));  // glinting where it comes apart
			if (says.b < 0.5) {
				float calm = clear * smoothstep(0.6, 1.0, says.r);
				if (calm > 0.0 && c.a > 0.4) {
					float in_all = min(min(texelFetch(TEXTURE, clamp(p + ivec2(1, 0), ivec2(0), size - 1), 0).a, texelFetch(TEXTURE, clamp(p - ivec2(1, 0), ivec2(0), size - 1), 0).a),
							min(texelFetch(TEXTURE, clamp(p + ivec2(0, 1), ivec2(0), size - 1), 0).a, texelFetch(TEXTURE, clamp(p - ivec2(0, 1), ivec2(0), size - 1), 0).a));
					c.rgb = mix(c.rgb, deep * (0.65 + 0.75 * dot(c.rgb, vec3(0.3, 0.6, 0.1))), 0.5 * calm);
					c.rgb = mix(c.rgb, deep * 0.5, step(in_all, 0.4) * calm);
					c.a = mix(c.a, 1.0, 0.75 * calm);
				}
				vec2 ahead = lead.xy * 2.0;
				float edge = 1.0 - texelFetch(TEXTURE, clamp(p + ivec2(round(ahead)), ivec2(0), size - 1), 0).a;
				c.rgb = mix(c.rgb, pale, step(0.5, edge) * lead.z * 0.7);
				float back = 1.0 - texelFetch(TEXTURE, clamp(p - ivec2(0, 2), ivec2(0), size - 1), 0).a;
				c.rgb = mix(c.rgb, pale, solid * step(0.5, back) * (0.3 + 0.4 * lead.z));
				float d = abs(says.g - band.x + (wisp - 0.5) * 0.10);
				float light = smoothstep(0.2, 0.0, d) * 0.6 + smoothstep(0.06, 0.0, d) * 0.35;
				light = floor(light * 6.0 + hash(p) * 0.8) / 6.0;
				c.rgb = mix(c.rgb, pale, clamp(light * band.y * (0.65 + 0.6 * bright), 0.0, 0.9));
			} else {
				c.a *= smoothstep(0.35, 0.8, bright);  // of an earlier pose only the lines
			}
			COLOR = vec4(c.rgb * air, c.a * says.a);
		}
	}
}
