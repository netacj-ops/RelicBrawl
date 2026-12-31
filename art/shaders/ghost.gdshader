shader_type canvas_item;
// The Impi's ghost warriors (view/impi_props.gd): each comes together out of fine grains from the feet up, a soft light running
// ahead over him, and falls apart the same way, as his spirit animals do (beast.gdshader).

const float TALL = 210.0;  // of a drawing, its texels

uniform float there = 1.0;  // how much of him is there
uniform vec3 pale = vec3(1.0, 0.965, 0.886);
uniform vec3 mid = vec3(0.79, 0.706, 0.549);

varying vec2 at;
varying vec4 tint;

float hash(ivec2 p) {
	vec3 q = fract(vec3(float(p.x), float(p.y), float(p.x)) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	at = VERTEX;  // from the ground point
	tint = COLOR;
}

void fragment() {
	float up = clamp(-at.y / TALL, 0.0, 1.0);
	ivec2 p = ivec2(floor(at));
	float whole = clamp(there * 1.6 - 0.6 * up, 0.0, 1.0);
	float left = whole * 1.25 - (0.6 * hash(p) + 0.4 * hash(p / 3 + 7));
	vec2 size = vec2(textureSize(TEXTURE, 0));  // even pixels under the camera's zoom, as in view/sharp_pixels.gdshader
	vec2 uv = UV * size;
	vec2 fw = fwidth(uv);
	vec2 seam = floor(uv + 0.5);
	vec2 sharp = seam + clamp((uv - seam) / max(fw, vec2(1e-5)), -0.5, 0.5);
	vec4 c = texture(TEXTURE, mix(sharp, floor(uv) + 0.5, step(0.99, fw) * step(fw, vec2(1.01))) / size) * tint;
	c.a *= smoothstep(0.0, 0.25, left);
	c.rgb = mix(c.rgb, mid * (0.75 + 0.55 * dot(c.rgb, vec3(0.3, 0.6, 0.1))), 0.7 * smoothstep(1.0, 0.7, whole));
	float light = smoothstep(0.2, 0.0, abs(up - there * 1.6 + 0.3)) * step(there, 0.99);
	COLOR = vec4(mix(c.rgb, pale, 0.6 * floor(light * 6.0 + hash(p) * 0.8) / 6.0), c.a);
}
