shader_type canvas_item;
// view/sharp_pixels.gdshader for the stage's layers, and the map's mood in the same pass (view/lighting.gd, Full only):
// haze behind the fight, the foreground darker in three flat steps, the picture's corners darker on a smooth ramp.
// On the layers' own pixels, so nothing is drawn over the picture a second time, and no fighter is darkened.

uniform float edges = 0.0;           // how dark the corners get
uniform float front = 0.0;           // how dark the foreground gets
uniform vec4 haze = vec4(0.0);       // its colour, and how much at its height, 95 px over the floor
uniform vec2 line = vec2(2.0, 1.0);  // the floor line on the screen (SCREEN_UV) and one art px there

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
	vec4 c = texture(TEXTURE, mix(sharp, floor(uv) + 0.5, step(0.99, fw) * step(fw, vec2(1.01))) / size) * tint;
	float px = (SCREEN_UV.y - line.x) / line.y;  // art px under the floor line
	c.rgb = mix(c.rgb, haze.rgb, haze.a * clamp(1.0 - abs(px + 95.0) / 125.0, 0.0, 1.0) * clamp((-26.0 - px) / 26.0, 0.0, 1.0));
	c.rgb *= 1.0 - front * (px >= 70.0 ? 1.0 : (px >= 50.0 ? 0.667 : (px >= 30.0 ? 0.333 : 0.0)));
	float r = length((SCREEN_UV - 0.5) / vec2(0.6, 0.62));
	c.rgb *= 1.0 - edges * pow(clamp((r - 0.5) / 0.6, 0.0, 1.0), 1.6);  // steps showed as rings on the painted maps
	COLOR = c;
}
