shader_type canvas_item;
// One depth of the title's rain over whatever is drawn with it, in one go: the storm's tile (view/title_rain.gd) at a size, leaning with the
// wind, denser and lighter in waves that drift with it, red where the sun stands behind it.

uniform vec2 size = vec2(1.0);  // view px a tile px
uniform float lower = 0.0;  // 0.5: the tile's lower, sparser half
uniform bool again = false;  // a second, finer fall behind the first
uniform bool soft = false;  // near the eye: blurred along its way
uniform float fallen = 0.0;  // tile px
uniform float lean = 0.0;
uniform float strength = 0.3;
uniform float veil = 0.0;  // the grey of rain too far off to see its drops
uniform float drift = 0.0;  // view px the waves have gone
uniform vec2 ends = vec2(1000.0, 1001.0);  // it thins out between these heights
uniform vec2 sun = vec2(848.0, 212.0);
const float SLANT = 0.42;
const vec2 TILE = vec2(640.0, 320.0);
varying vec2 at;

void vertex() {
	at = VERTEX;
}

vec2 fall(vec2 p, vec2 px, float gone) {
	vec2 uv = fract((vec2(p.x - lean * p.y, p.y) / px - vec2(-SLANT, 1.0) * gone) / TILE);
	return vec2(uv.x, uv.y * 0.5 + lower);
}

void fragment() {
	float wave = 0.5 + 0.3 * sin((at.x + at.y * 0.3 + drift) * 0.0105) + 0.2 * sin((at.x + at.y * 0.45 + drift * 1.6) * 0.023 + 1.7);
	float a = textureLod(TEXTURE, fall(at, size, fallen), 0.0).a;
	if (again) {
		a = max(a, 0.6 * textureLod(TEXTURE, fall(at + vec2(211.0, 97.0), size * 0.75, fallen * 0.8), 0.0).a);
	}
	if (soft) {
		vec2 way = vec2(lean * size.y - SLANT * size.x, size.y) * 1.2;  // half a step of the drawing: its steps run into one line
		a = (a + textureLod(TEXTURE, fall(at - way, size, fallen), 0.0).a + textureLod(TEXTURE, fall(at + way, size, fallen), 0.0).a) / 3.0
				+ (textureLod(TEXTURE, fall(at - 2.0 * way, size, fallen), 0.0).a + textureLod(TEXTURE, fall(at + 2.0 * way, size, fallen), 0.0).a) / 6.0;
	}
	a = a * strength * mix(0.35, 1.0, wave) + veil * wave * wave;
	a *= 1.0 - smoothstep(ends.x, ends.y, at.y);
	float near = 1.0 - smoothstep(50.0, 330.0, distance(at, sun));
	COLOR = vec4(mix(vec3(0.80, 0.76, 0.78), vec3(1.0, 0.50, 0.38), near), a);
}
