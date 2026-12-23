shader_type canvas_item;
// Pixel art on a bent or turned mesh (view/move_fx.gd): every pixel of the world's art grid takes one texel, the one
// under its middle, so the squares stay upright and even however the picture lies.

const float ART = 2.0;  // art px in a world px: 1 / Effects.ART

varying vec2 art;
varying vec4 tint;

void vertex() {
	art = VERTEX * ART;
	tint = COLOR;
}

void fragment() {
	vec2 to = floor(art) + 0.5 - art;
	vec2 uv = UV + dFdx(UV) * (to.x / dFdx(art.x)) + dFdy(UV) * (to.y / dFdy(art.y));
	ivec2 size = textureSize(TEXTURE, 0);
	COLOR = texelFetch(TEXTURE, clamp(ivec2(floor(uv * vec2(size))), ivec2(0), size - 1), 0) * tint;
}
