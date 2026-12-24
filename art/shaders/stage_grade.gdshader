shader_type canvas_item;
// view/sharp_pixels.gdshader for the stage's layers, and the map's mood in the same pass (view/lighting.gd, Full only):
// haze behind the fight, the foreground darker on a soft ramp, the picture's corners darker on a smooth ramp.
// On the layers' own pixels, so nothing is drawn over the picture a second time, and no fighter is darkened.

uniform float edges = 0.0;           // how dark the corners get
uniform float front = 0.0;           // how dark the foreground gets
uniform vec4 haze = vec4(0.0);       // its colour, and how much at its height, 95 px over the floor
uniform vec2 line = vec2(2.0, 1.0);  // the floor line on the screen (SCREEN_UV) and how many art px the screen is tall there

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
	// Every layer's every pixel runs this, so it is kept to a few multiplications: no pow, no root, no branch
	float px = (SCREEN_UV.y - line.x) * line.y;  // art px under the floor line
	c.rgb = mix(c.rgb, haze.rgb, haze.a * clamp(1.0 - abs(px + 95.0) * 0.008, 0.0, 1.0) * clamp(-1.0 - px * 0.03846, 0.0, 1.0));
	c.rgb *= 1.0 - front * clamp((px - 14.0) * 0.0125, 0.0, 1.0);  // in over 80 px: flat steps showed as straight lines across the picture
	vec2 q = (SCREEN_UV - 0.5) * vec2(1.6667, 1.6129);
	float t = clamp((dot(q, q) - 0.25) * 1.0417, 0.0, 1.0);  // 0 inside the middle oval, 1 at the corners
	c.rgb *= 1.0 - edges * t * (0.5 + 0.5 * t);  // a smooth ramp: steps showed as rings on the painted maps
	COLOR = c;
}
