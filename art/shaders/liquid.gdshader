// The blood in the air (view/liquid.gd): how much of it is at a place is added up in one picture, and only where there is enough is
// blood, so what comes close runs together, what is drawn out gets a neck, and a thin sheet opens in holes.
shader_type canvas_item;

uniform vec2 from = vec2(0.0);  // the picture's top left, in its own pixels
uniform vec3 rim;
uniform vec3 deep;
uniform vec3 blood;
uniform vec3 lit;
uniform vec3 glint;
uniform vec3 light = vec3(1.0);
const float ENOUGH = 0.3;

float some(vec2 at) {
	return fract(sin(dot(floor(at), vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec2 at) {
	vec2 f = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(some(at), some(at + vec2(1.0, 0.0)), f.x), mix(some(at + vec2(0.0, 1.0)), some(at + 1.0), f.x), f.y);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float here = texture(TEXTURE, UV).r;
	if (here < ENOUGH - 0.05) {  // most of the picture: never enough, whatever the noise says
		discard;
	}
	float need = ENOUGH + 0.1 * (soft((UV / px + from) / 7.0) - 0.5);
	if (here < need) {
		discard;
	}
	float right = texture(TEXTURE, UV + vec2(px.x, 0.0)).r;
	float left = texture(TEXTURE, UV - vec2(px.x, 0.0)).r;
	float under = texture(TEXTURE, UV + vec2(0.0, px.y)).r;
	float over = texture(TEXTURE, UV - vec2(0.0, px.y)).r;
	vec2 up_it = vec2(right - left, under - over);  // toward where there is more
	float slope = length(up_it);
	float faces = slope > 0.008 ? dot(up_it / slope, vec2(0.47, 0.88)) : 0.0;  // 1: this side looks up to the light
	vec3 c = mix(blood, deep, smoothstep(-0.25, -0.85, faces));
	if (min(min(right, left), min(under, over)) < need) {
		c = faces > 0.55 && here > need + 0.1 ? deep : mix(rim, deep, 0.45);
	} else if (faces > 0.55 && here < 0.95) {
		c = faces > 0.86 && here > need + 0.12 && some((UV / px + from) / 3.0) > 0.45 ? glint : lit;
	}
	COLOR = vec4(c * light, here < need + 0.05 ? 0.9 : 1.0);
}
