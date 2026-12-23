shader_type canvas_item;
// A stripe on the Shaolin's arm going out (view/stripes.gd): his tattoo's blue turns to `glow` by `share`, and `stay` is
// how much of it is left. Sampled as in sharp_pixels.gdshader.

uniform vec4 glow = vec4(1.0);
uniform float share = 0.0;
uniform float stay = 1.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 uv = UV * size;
	vec2 fw = fwidth(uv);
	vec2 seam = floor(uv + 0.5);
	vec2 sharp = seam + clamp((uv - seam) / max(fw, vec2(1e-5)), -0.5, 0.5);
	vec4 c = texture(TEXTURE, mix(sharp, floor(uv) + 0.5, step(0.99, fw) * step(fw, vec2(1.01))) / size);
	COLOR = vec4(mix(c.rgb, glow.rgb, share), c.a * stay) * tint;
}
