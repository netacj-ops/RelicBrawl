// What moves in a fight's map (view/stage_view.gd), spliced into the stage's own shader (lit or plain), so light, haze and
// even pixels stay as they are and nothing is drawn over the picture a second time.

// far.png ("alive"): the clouds pass through its open sky, behind all that is painted before it, and a shaft of light swells.
uniform sampler2D moves : filter_nearest, repeat_disable;  // as large as far.png: red is how open the sky is, blue what brightens
uniform sampler2D clouds : filter_linear, repeat_enable, hint_default_transparent;
uniform vec3 drift = vec3(0.0);  // how far the clouds have gone, a second, slower bank of them behind, and their upper edge (far.png's px)
uniform float behind = 0.0;      // how strong that second bank is; 0 = one bank (Simple)
uniform float swell = 0.0;       // how much brighter the light is now

uniform sampler2D covered : filter_nearest, repeat_disable;  // red where the deck and a sea hide the painting: a px for 8 x 8 art px (StageView.BLOCK), clear all round
uniform vec4 to_cover = vec4(0.0);  // from the painting's place to that picture's px: a step, then how large; 0 = nothing hides it now
varying vec2 behind_px;
varying flat float idle;  // 1 where nothing of the painting moves (stage.json "still"): no look at `moves` there

vec4 bank(vec2 at, vec2 fw) {
	vec2 size = vec2(textureSize(clouds, 0));
	vec2 seam = floor(at + 0.5);
	at = seam + clamp((at - seam) / max(fw, vec2(1e-5)), -0.5, 0.5);
	return textureLod(clouds, vec2(at.x, clamp(at.y, 0.5, size.y - 0.5)) / size, 0.0) * step(at.y, size.y);
}

bool hidden() {
	return to_cover.z > 0.0 && texelFetch(covered, clamp(ivec2(floor(behind_px)), ivec2(0), textureSize(covered, 0) - 1), 0).r > 0.5;
}

vec4 over(vec4 c, vec2 uv, vec2 fw) {
	if (idle > 0.5) {
		return c;
	}
	vec4 m = texelFetch(moves, clamp(ivec2(uv), ivec2(0), textureSize(moves, 0) - 1), 0);
	c.rgb *= 1.0 + swell * m.b;
	if (m.r > 0.0) {
		vec4 k;
		if (behind > 0.0) {
			k = bank(uv - drift.yz, fw);
			c.rgb = mix(c.rgb, k.rgb, k.a * behind * m.r);
		}
		k = bank(uv - drift.xz, fw);
		c.rgb = mix(c.rgb, k.rgb, k.a * m.r);
	}
	return c;
}

// A "loop": the picture now of a sheet of them. Each px is a number (0 = clear), its colour stands in the palette.
uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform sampler2D palette : filter_nearest, repeat_disable;
uniform vec2 cell = vec2(1.0);
uniform vec2 corner = vec2(0.0);  // the picture's, on its sheet
uniform bool dots = false;       // dust, leaves, mist: each px is only itself, one read, not up to four

vec4 one(ivec2 p) {
	int n = int(texelFetch(sheet, clamp(p, ivec2(0), ivec2(cell) - 1) + ivec2(corner), 0).r * 255.0 + 0.5);
	vec4 k = n == 0 ? vec4(0.0) : texelFetch(palette, ivec2(n, 0), 0);
	return vec4(k.rgb * k.a, k.a);  // steam and snow are see-through: colours meet by their weight
}

vec4 looped(vec2 at) {  // numbers cannot be blended by the filter, so their colours are here, and only where two px meet
	if (dots) {
		vec4 k = one(ivec2(floor(at)));
		return vec4(k.rgb / max(k.a, 0.001), k.a);
	}
	vec2 s = at - 0.5;
	ivec2 p = ivec2(floor(s));
	vec2 t = fract(s);
	ivec2 near_it = p + ivec2(step(vec2(0.5), t));
	ivec2 other = p * 2 + 1 - near_it;
	vec2 much = min(t, 1.0 - t);  // of the other px, each way: read only where it shows
	vec4 c = one(near_it);
	if (much.x > 0.004) {
		c = mix(c, one(ivec2(other.x, near_it.y)), much.x);
	}
	if (much.y > 0.004) {
		vec4 k = one(ivec2(near_it.x, other.y));
		if (much.x > 0.004) {
			k = mix(k, one(other), much.x);
		}
		c = mix(c, k, much.y);
	}
	return vec4(c.rgb / max(c.a, 0.001), c.a);
}
