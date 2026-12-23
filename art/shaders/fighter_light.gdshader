// fighter_light.gdshader: stage lighting on a fighter's drawn frames (the owner: "these characters should have lighting
// effect them", "2" on the strength, "not brighter just better lighting effects"). Never brighter than the drawing: a tint
// in the map's light with exposure at most 1, the side away from the light falling into shade, a 2 px rim of the sky's
// light on the edges facing it, slightly darker toward the feet, and a contact shadow under the feet while he stands.
// Values per stage from stage.json "light"; the defaults (strengths 0, exposure 1) draw him exactly as drawn, so it can
// stay his only material on a stage without light. Same maths as tools/art/light/light_sample.py.
// For the drawn strips and sheets: `ground` is the ground point of the drawing shown, `zoom` the game px a texel is. Two Godot 4 points: the colours have no source_color (it would make
// them linear and the tint far too strong), and the input is COLOR (texture already times modulate). By fable-refine.
shader_type canvas_item;

uniform vec3 ambient = vec3(1.0);         // sRGB as written in stage.json
uniform float ambient_strength : hint_range(0.0, 1.0) = 0.0;
uniform float exposure : hint_range(0.5, 1.0) = 1.0;
uniform vec3 rim = vec3(1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 rim_dir = vec2(0.0, -1.0);   // toward the light, screen space, y down
uniform float feet_dark : hint_range(0.0, 1.0) = 0.0;
uniform float feet_from = -44.8;          // game px from the ground where the darkening starts (the knees)
uniform float feet_to = 0.0;              // and where it is full (the soles)
uniform float shade : hint_range(0.0, 1.0) = 0.0;    // how dark the side away from the light gets
uniform float contact : hint_range(0.0, 1.0) = 0.0;  // the contact shadow's opacity
uniform float grounded = 0.0;             // 1 while he stands on something (view/main.gd sets it every frame)
uniform vec2 ground = vec2(0.0);          // the ground point of the drawing shown, texels of the whole texture (FramePlayer)
uniform float sunk = 0.0;                 // stuck in the floor this deep, game px: nothing of him shows under it
uniform vec4 haze = vec4(0.0);            // far off, a KO into the distance (view/ko_show.gd): this much of the air's colour over him
uniform float blood = 0.0;               // 1: the finishing blow's blood on his front and his weapon (view/finisher.gd)
uniform float zoom = 0.0;                 // game px per texel; 0 = nobody set it: no shade, no contact shadow
uniform float body_half = 22.0;           // px from the ground point to the body's side, for the shade
uniform vec2 shadow_r = vec2(20.0, 3.5);  // the contact shadow's radii, px
uniform int alt_count = 0;                // a mirror match's later player: these drawn colours swapped (main.gd alt_swap)
uniform vec3 alt_from[9];
uniform vec3 alt_to[9];
uniform vec2 alt_hues = vec2(0.0);        // for a fighter drawn in thousands of colours: his cloth is what lies between these hues (0 to 1), and takes alt_to[0]'s
uniform vec3 alt_tones = vec3(0.32, 0.1, 0.85);  // and is at least this full of colour, and this bright, from and to

varying float facing;  // -1 when the node is mirrored: the light stays on its side when he turns
varying vec4 modulate_c;  // the node's modulate (the invincibility blink's alpha)

void vertex() {
	facing = MODEL_MATRIX[0].x < 0.0 ? -1.0 : 1.0;
	modulate_c = COLOR;
}

void fragment() {
	// sharp-bilinear (the camera zooms the world up to 1.5x; the fighters are linearly filtered): a texel's inside is
	// flat, only its edges blend, over one screen pixel; at 1x (fw 1) it is the texel itself, and a finer drawing's texels blend
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 uv = UV * size;
	vec2 fw = fwidth(uv);
	vec2 seam = floor(uv + 0.5);
	vec2 sharp = seam + clamp((uv - seam) / max(fw, vec2(1e-5)), -0.5, 0.5);
	vec4 c = texture(TEXTURE, mix(sharp, floor(uv) + 0.5, step(0.99, fw) * step(fw, vec2(1.01))) / size) * modulate_c;
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 tc = (floor(uv) + 0.5) / size;  // this texel's centre: the lighting is worked out per art pixel
	vec3 texel = texture(TEXTURE, tc).rgb;
	for (int k = 0; k < alt_count; k++) {  // his cloth only, by exact colour: skin and metal stay as drawn
		if (distance(texel, alt_from[k]) < 0.004) {
			c.rgb = alt_to[k] * modulate_c.rgb;
		}
	}
	if (alt_hues.y > 0.0) {
		float top = max(texel.r, max(texel.g, texel.b));
		float low = min(texel.r, min(texel.g, texel.b));
		float span = max(top - low, 0.001);
		float hue = texel.r == top ? (texel.g - texel.b) / span / 6.0 : (texel.g == top ? (2.0 + (texel.b - texel.r) / span) / 6.0 : 1.0);  // no blue is asked for
		if (hue > alt_hues.x && hue < alt_hues.y && top - low > alt_tones.x * top && top > alt_tones.y && top < alt_tones.z) {
			c.rgb = alt_to[0] * top * modulate_c.rgb;
		}
	}
	vec2 d = normalize(vec2(rim_dir.x * facing, rim_dir.y));
	vec2 lp = (floor(uv) + 0.5 - ground) * zoom;  // game px from his ground point
	if (blood > 0.0 && zoom > 0.0 && lp.x > 3.0 && lp.y < -14.0) {  // spots of 2 to 4 px, thicker out at the weapon
		vec2 spot = floor(lp / 4.0);
		float much = fract(sin(dot(spot, vec2(12.9898, 78.233))) * 43758.5453);
		float edge_of = fract(sin(dot(floor(lp), vec2(39.346, 11.135))) * 24634.6345);
		if (much > (lp.x > 24.0 ? 0.62 : 0.84) && edge_of > 0.25) {
			c.rgb = mix(vec3(0.27, 0.02, 0.04), vec3(0.62, 0.09, 0.1), max(c.r, c.g));
		}
	}
	float thick = zoom > 0.0 ? max(1.0, round(1.0 / zoom)) : 1.0;  // texels in one game px
	if (c.a > 0.0) {
		vec3 lum = vec3(0.299, 0.587, 0.114);
		vec3 tint = clamp(ambient / max(dot(ambient, lum), 0.001), 0.0, 2.0);  // the colour only
		vec3 col = mix(c.rgb, c.rgb * tint, ambient_strength) * exposure;
		col *= 1.0 - feet_dark * smoothstep(feet_from, feet_to, lp.y);
		if (zoom > 0.0) {  // the side away from the light in shade, the lit side as drawn
			float side = clamp(lp.x / body_half * sign(d.x), -1.0, 1.0);
			col *= 1.0 - shade * clamp(0.5 - 0.5 * side, 0.0, 1.0);
		}
		vec2 step1 = vec2(d.x > 0.38 ? 1.0 : (d.x < -0.38 ? -1.0 : 0.0), d.y > 0.38 ? 1.0 : (d.y < -0.38 ? -1.0 : 0.0));
		float edge = 1.0 - step(0.5, texture(TEXTURE, tc + step1 * thick * px).a);  // the next pixel toward the light is empty
		edge = max(edge, 0.5 * (1.0 - step(0.5, texture(TEXTURE, tc + 2.0 * step1 * thick * px).a)));  // a 2 px rim, its inner px half
		col = mix(col, rim * min(dot(c.rgb, lum) * 0.4 + 0.8, 1.1), rim_strength * edge);  // near the sky's colour on the outline
		c.rgb = mix(col, haze.rgb, haze.a);
	} else if (zoom > 0.0 && contact * grounded > 0.0) {  // the contact shadow, in two steps like the pixel art
		vec2 e = (lp - vec2(0.0, 0.5)) / shadow_r;
		float r = dot(e, e);
		if (r < 1.0) {
			c = vec4(ambient * 0.18, contact * (r < 0.45 ? 1.0 : 0.55));
		}
	}
	if (sunk > 0.0 && lp.y > -sunk) {
		c.a = 0.0;
	}
	COLOR = c;
}
