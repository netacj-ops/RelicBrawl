// corner_ring.gdshader: the picture's corners darker, a smooth ramp from past the middle (view/lighting.gd). Steps
// showed as rings on the painted maps.
shader_type canvas_item;

uniform float edges = 0.5;  // how dark the corners get

void fragment() {
	float r = length((UV - 0.5) / vec2(0.6, 0.62));
	COLOR = vec4(0.0, 0.0, 0.0, edges * pow(clamp((r - 0.5) / 0.6, 0.0, 1.0), 1.6));
}
