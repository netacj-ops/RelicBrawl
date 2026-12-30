shader_type canvas_item;
// Pixel art on a bent or turned mesh (view/move_fx.gd): every pixel of the world's art grid takes one texel, the one
// under its middle, so the squares stay upright and even however the picture lies.

const float ART = 2.0;  // art px in a world px: 1 / Effects.ART
const float GRIDS[3] = {1.0, 0.55, 0.4432};  // art px in a square: the world's, a pixel of the Knight, of the other drawn fighters; a mesh on one of these has 2 or 4 added to its u

varying vec2 art;
varying vec4 tint;
varying vec2 at;

void vertex() {
	int grid = int(UV.x * 0.5 + 0.01);
	art = VERTEX * ART / GRIDS[grid];
	at = UV - vec2(float(grid) * 2.0, 0.0);
	tint = COLOR;
}

void fragment() {
	vec2 to = floor(art) + 0.5 - art;
	vec2 uv = at + dFdx(at) * (to.x / dFdx(art.x)) + dFdy(at) * (to.y / dFdy(art.y));
	ivec2 size = textureSize(TEXTURE, 0);
	COLOR = texelFetch(TEXTURE, clamp(ivec2(floor(uv * vec2(size))), ivec2(0), size - 1), 0) * tint;
}
