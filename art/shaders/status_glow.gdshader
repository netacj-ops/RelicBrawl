shader_type canvas_item;
// What state a fighter is in, on the outline and over the body of the drawing he shows (view/status_glow.gd). Drawn over
// him. Nothing past the drawing's own box is read: its neighbours on the sheet lie there.

uniform vec4 box = vec4(0.0);  // the drawing on its sheet, texels: x, y, width, height
uniform float px = 1.0;        // texels in one game px
uniform vec3 colour = vec3(1.0);
uniform float edge = 0.0;      // how strong the line round him is
uniform float fill = 0.0;      // how much of the colour lies on him
uniform float band = -1.0;     // where the light band crosses him, 0 to 1 from his feet up; under 0: none

const float REACH = 5.0;  // game px past the box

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
	float his = HIS(at);
	float near = 0.0;
	float soft = 0.0;
	if (edge > 0.0 && his < 0.9) {
		for (int k = 0; k < 8; k++) {
			float turn = float(k) * 0.7854;
			vec2 a = vec2(cos(turn), sin(turn)) * px;
			near = max(near, HIS(at + a * 1.0));
			soft += HIS(at + a * 2.4) / 8.0;
		}
	}
	float line = max(smoothstep(0.3, 0.6, near), min(soft * 0.6, 0.3)) * edge * (1.0 - his);
	float up = 1.0 - (at.y - box.y) / max(box.w, 1.0) + (at.x - box.x) / max(box.w, 1.0) * 0.35;
	float shine = band < 0.0 ? 0.0 : 0.06 * step(abs(up - band * 1.4), 0.06);
	COLOR = vec4(colour, his * min(fill + shine, 1.0) + line) * tint;
}
