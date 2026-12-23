shader_type canvas_item;
// The gold edge and the faint shine round a fighter with his aura (view/aura.gd), from the outline of the drawing he
// shows. Drawn behind him, so only what lies outside him is worked out. Nothing past the drawing's own box is read: its
// neighbours on the sheet lie there.

uniform vec4 box = vec4(0.0);  // the drawing on its sheet, texels: x, y, width, height
uniform float px = 1.0;        // texels in one game px
uniform float line = 0.0;      // how strong the edge is
uniform float shine = 0.0;     // and the shine

const float REACH = 10.0;  // game px past the box
const vec3 LINE = vec3(1.0, 0.871, 0.51);
const vec3 SHINE = vec3(1.0, 0.769, 0.329);

varying vec4 tint;

void vertex() {
	vec2 side = sign(UV / TEXTURE_PIXEL_SIZE - box.xy - box.zw * 0.5);
	VERTEX += side * REACH * px;
	UV += side * REACH * px * TEXTURE_PIXEL_SIZE;
	tint = COLOR;
}

// Its opacity at a point of the sheet. A macro: the engine does not take TEXTURE as a function's argument here.
#define HIS(at) (texture(TEXTURE, (at) * TEXTURE_PIXEL_SIZE).a * step(box.x, (at).x) * step(box.y, (at).y) * step((at).x, box.x + box.z) * step((at).y, box.y + box.w))

void fragment() {
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	if (HIS(at) > 0.9) {
		discard;
	}
	float near = 0.0;
	float soft = 0.0;
	for (int k = 0; k < 12; k++) {
		float turn = float(k) * 0.5236;
		vec2 a = vec2(cos(turn), sin(turn)) * px;
		vec2 b = vec2(cos(turn + 0.26), sin(turn + 0.26)) * px;
		near = max(near, HIS(at + a));
		soft += HIS(at + a * 2.7) + HIS(at + b * 5.3) + HIS(at + a * 8.5);
	}
	float l = smoothstep(0.3, 0.6, near) * line;
	float s = min(soft / 36.0 * 1.7, 1.0) * shine * (1.0 - l);
	COLOR = vec4((LINE * l + SHINE * s) / max(l + s, 0.001), l + s) * tint;
}
