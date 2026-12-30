shader_type canvas_item;
// Pixel art under the camera's zoom (view/fight_camera.gd): sharp bilinear. Each texel stays an even square and only
// its edges blend, over about one screen px, where nearest filtering would draw some texels a px wider than others.
// Needs linear filtering. At exactly one texel a px it samples texel centres: nearest. Made smaller (the widest view on a
// 960 x 540 picture) it blends, where nearest would drop whole rows.

uniform float fade = 1.0;  // a map's layer coming in or going out (view/stage_view.gd show_stage `soft`)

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
	COLOR = texture(TEXTURE, mix(sharp, floor(uv) + 0.5, step(0.99, fw) * step(fw, vec2(1.01))) / size) * tint * vec4(1.0, 1.0, 1.0, fade);
}
