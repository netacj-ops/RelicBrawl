shader_type canvas_item;
// A spirit animal (view/spirit.gd). The pixels as in art_grid.gdshader; what the corner's colour says is told there.

const float ART = 2.0;
const float GRIDS[4] = {1.0, 0.55, 0.4432, 0.4809};  // the last: the Legionary's own pixel (Spirit._grid)

varying vec2 art;
varying vec4 says;
varying vec2 at;

void vertex() {
	int grid = int(UV.x * 0.5 + 0.01);
	art = VERTEX * ART / GRIDS[grid];
	at = UV - vec2(float(grid) * 2.0, 0.0);
	says = COLOR;
}

float hash(ivec2 p) {
	vec3 q = fract(vec3(float(p.x), float(p.y), float(p.x)) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft(vec2 p) {  // the same without corners
	ivec2 i = ivec2(floor(p));
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + ivec2(1, 0)), f.x), mix(hash(i + ivec2(0, 1)), hash(i + ivec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 to = floor(art) + 0.5 - art;
	vec2 uv = at + dFdx(at) * (to.x / dFdx(art.x)) + dFdy(at) * (to.y / dFdy(art.y));
	ivec2 size = textureSize(TEXTURE, 0);
	ivec2 p = clamp(ivec2(floor(uv * vec2(size))), ivec2(0), size - 1);
	vec4 c = texelFetch(TEXTURE, p, 0);
	float bright = max(c.r, c.g);
	float grain = hash(ivec2((p.x + p.y / 2 % 3 * 2) / 6, p.y / 2));  // let go in level flakes, whole wisps at a time
	float wisp = clamp(soft(vec2(p) / vec2(26.0, 9.0)) * 1.3 - 0.15, 0.0, 1.0);
	float left = says.r + 0.002 - (grain * 0.25 + wisp * 0.55 + 0.2 * (1.0 - bright));  // its lines come first and go last
	c.a *= step(0.0, left);
	c.rgb = mix(c.rgb, vec3(1.0), 0.45 * step(says.r, 0.98) * step(left, 0.05) * step(0.4, bright));  // it glows where it comes apart
	float run = fract(says.g * 8.0 + soft(vec2(p) / 7.0) * 0.3);  // small lights along its lines
	c.rgb = mix(c.rgb, vec3(1.0), floor(smoothstep(0.76, 1.0, run) * 4.0) / 4.0 * 0.7 * step(0.8, bright) * step(0.01, says.g));
	c.a *= mix(1.0, smoothstep(0.35, 0.8, bright), says.b);  // of an earlier pose only the lines
	COLOR = vec4(c.rgb, c.a * says.a);
}
