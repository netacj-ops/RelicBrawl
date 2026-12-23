shader_type canvas_item;
// Pixel art on a bent or turned mesh (view/move_fx.gd): every pixel of the world's art grid takes one texel, the one
// under its middle, so the squares stay upright and even however the picture lies.

const float ART = 2.0;  // art px in a world px: 1 / Effects.ART
const float COARSE = 1.1;  // art px in a texel of the Knight's grid (0.55 world px); such a mesh has 2 added to its u

varying vec2 art;
varying vec4 tint;
varying vec2 at;

void vertex() {
	bool coarse = UV.x > 1.5;
	art = VERTEX * ART / (coarse ? COARSE : 1.0);
	at = UV - vec2(coarse ? 2.0 : 0.0, 0.0);
	tint = COLOR;
}

void fragment() {
	vec2 to = floor(art) + 0.5 - art;
	vec2 uv = at + dFdx(at) * (to.x / dFdx(art.x)) + dFdy(at) * (to.y / dFdy(art.y));
	ivec2 size = textureSize(TEXTURE, 0);
	COLOR = texelFetch(TEXTURE, clamp(ivec2(floor(uv * vec2(size))), ivec2(0), size - 1), 0) * tint;
}
