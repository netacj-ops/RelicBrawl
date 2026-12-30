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
uniform vec4 moon = vec4(0.0);           // at a fire by night (the fighter select): the side away from it takes this colour, its upper edge as strong as alpha
uniform float grounded = 0.0;             // 1 while he stands on something (view/main.gd sets it every frame)
uniform vec2 ground = vec2(0.0);          // the ground point of the drawing shown, texels of the whole texture (FramePlayer)
uniform float sunk = 0.0;                 // stuck in the floor this deep, game px: nothing of him shows under it
uniform vec4 haze = vec4(0.0);            // far off, a KO into the distance (view/ko_show.gd): this much of the air's colour over him
uniform float blood = 0.0;               // the finishing blow's blood on his front and his weapon, 1: all of it (view/finisher.gd)
uniform sampler2D worn : filter_nearest, hint_default_transparent;  // where it is, on a man of the drawings' size turned right: his ground point is its texel (24, 234)
uniform float fire = 0.0;                // a burning sword near him (view/sword_fire.gd): how strong its light is on him
uniform vec2 fire_dir = vec2(0.0, -1.0);  // and where it is, screen space, y down
uniform float zoom = 0.0;                 // game px per texel; 0 = nobody set it: no shade, no contact shadow
uniform float body_half = 22.0;           // px from the ground point to the body's side, for the shade
uniform vec2 shadow_r = vec2(20.0, 3.5);  // the contact shadow's radii, px
uniform int alt_count = 0;                // a mirror match's later player: these drawn colours swapped (main.gd alt_swap)
uniform vec3 alt_from[9];
uniform vec3 alt_to[9];
uniform float alt_cloth = 0.0;            // his cloth, marked in his sheets by tools/art/atlas/cloth.py (alpha 254 for 255), takes alt_to[0], this many times as bright as drawn; 0 = as drawn
uniform bool alt_gold = false;            // and his steel fittings, alpha 253, take alt_to[1]
uniform float strong = 0.0;               // 1: the map's key light on him (view/lighting.gd), the block below; 0: the light as it was
uniform vec3 key = vec3(1.0);             // the key light's colour: his outline toward it and his lit side
uniform float key_strength = 0.9;
uniform float lit = 1.0;                  // the lit side's level, 1: as drawn
uniform float lit_tint = 0.5;
uniform vec3 shadow_c = vec3(0.1);        // the shade's colour
uniform int rim_px = 2;                   // game px of bright outline toward the light
uniform float outline = 0.0;              // dark maps: a faint line of the light round the rest of his outline
uniform float reach = 0.0;                // 1: the bands follow his outline (full); 0: they go by his middle, no extra reads (simple); -1: none
uniform vec4 region = vec4(0.0);          // the drawing shown, texels of the whole texture: beyond it is empty, not the next drawing on the sheet
uniform vec4 flash = vec4(0.0);           // a hit's light: its colour, and how strong now
uniform vec3 flash_at = vec3(0.0);        // where, game px from his ground point as seen on screen; z how far it reaches

bool inside(ivec2 at) {
	return float(at.x) >= region.x && float(at.y) >= region.y && float(at.x) < region.x + region.z && float(at.y) < region.y + region.w;
}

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
	vec4 c = texture(TEXTURE, mix(sharp, floor(uv) + 0.5, step(0.99, fw) * step(fw, vec2(1.01))) / size);
	c.a = c.a > 0.991 ? 1.0 : c.a;  // the marks of cloth and gold are not to be seen
	c *= modulate_c;
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 tc = (floor(uv) + 0.5) / size;  // this texel's centre: the lighting is worked out per art pixel
	vec4 drawn = texture(TEXTURE, tc);
	vec3 texel = drawn.rgb;
	for (int k = 0; k < alt_count; k++) {  // his cloth only, by exact colour: skin and metal stay as drawn
		if (distance(texel, alt_from[k]) < 0.004) {
			c.rgb = alt_to[k] * modulate_c.rgb;
		}
	}
	if (alt_cloth > 0.0 && drawn.a > 0.994 && drawn.a < 0.998) {
		c.rgb = min(alt_to[0] * max(texel.r, max(texel.g, texel.b)) * alt_cloth, vec3(1.0)) * modulate_c.rgb;
	}
	if (alt_gold && drawn.a > 0.990 && drawn.a < 0.994) {
		c.rgb = alt_to[1] * max(texel.r, max(texel.g, texel.b)) * modulate_c.rgb;
	}
	vec2 d = normalize(vec2(rim_dir.x * facing, rim_dir.y));
	vec2 kept = round(size * TEXTURE_PIXEL_SIZE * 2.0) / 2.0;  // 1, or 0.5 where the sheet is read at half size (FramePlayer.fit)
	vec2 lp = ((floor(uv) + 0.5) / kept - ground) * zoom;  // game px from his ground point
	if (blood > 0.0 && zoom > 0.0 && lp.y < 0.0) {
		ivec2 at = ivec2(floor(lp / 0.4432)) + ivec2(24, 234);
		ivec2 most = textureSize(worn, 0);
		vec4 wet = at.x >= 0 && at.y >= 0 && at.x < most.x && at.y < most.y ? texelFetch(worn, at, 0) : vec4(0.0);
		if (wet.a > 1.02 - blood) {  // its alpha: which spots go first as it dries
			c.rgb = wet.rgb * mix(0.55, 1.15, max(c.r, max(c.g, c.b))) * modulate_c.rgb;  // his own light and folds under it
		}
	}
	float thick = zoom > 0.0 ? max(1.0, round(1.0 / zoom)) : 1.0;  // texels in one game px
	if (c.a > 0.0 && strong > 0.0) {  // the map's key light: bands in game px from his outline, flat steps, nothing burnt out
		vec3 lum = vec3(0.299, 0.587, 0.114);
		vec3 tint = clamp(ambient / max(dot(ambient, lum), 0.001), 0.0, 2.0);
		vec3 ktint = clamp(key / max(dot(key, lum), 0.001), 0.0, 2.0);
		vec3 stint = clamp(shadow_c / max(dot(shadow_c, lum), 0.001), 0.0, 2.0);
		ivec2 here = ivec2(floor((floor(uv) + 0.5) / kept));  // in the whole sheet's texels, as region and zoom
		bool outlined = reach > 0.5 && region.z > 0.0 && zoom > 0.0;
		vec2 per = d / max(zoom, 0.001);  // texels a game px toward the light
		float lw = 0.0;    // the lit side: 1 up to 4 px from the outline, 0.55 up to 9
		float band = 0.0;  // the shade: 1 up to 4 px from the far outline, 0.7 up to 9, 0.4 up to 15
		if (outlined) {
			for (int k = 0; k < 4; k++) {
				ivec2 at = here + ivec2(round(per * (k == 0 ? 2.0 : (k == 1 ? 4.0 : (k == 2 ? 6.5 : 9.0)))));
				if (!inside(at) || texelFetch(TEXTURE, ivec2(vec2(at) * kept), 0).a < 0.5) {
					lw = k < 2 ? 1.0 : 0.55;
					break;
				}
			}
			for (int k = 0; k < 6 && lw == 0.0; k++) {
				ivec2 at = here - ivec2(round(per * (k == 0 ? 2.0 : (k == 1 ? 4.0 : (k == 2 ? 6.5 : (k == 3 ? 9.0 : (k == 4 ? 12.0 : 15.0)))))));
				if (!inside(at) || texelFetch(TEXTURE, ivec2(vec2(at) * kept), 0).a < 0.5) {
					band = k < 2 ? 1.0 : (k < 4 ? 0.7 : 0.4);
					break;
				}
			}
		} else if (reach > -0.5 && zoom > 0.0) {
			float side = lp.x / body_half * sign(d.x);
			lw = side > 0.55 ? 1.0 : (side > 0.2 ? 0.55 : 0.0);
			band = side < -0.7 ? 1.0 : (side < -0.4 ? 0.7 : (side < -0.1 ? 0.4 : 0.0));
		}
		vec3 col = mix(c.rgb, c.rgb * tint, ambient_strength) * exposure * (1.0 - shade * band);
		col = mix(col, col * stint, 0.4 * band);
		if (lw > 0.0) {  // no channel over 115 % of the drawing
			col = min(mix(c.rgb, c.rgb * ktint, lit_tint) * mix(exposure, lit, lw), c.rgb * 1.15 + 0.02);
		}
		vec3 lift = clamp(clamp(c.rgb * 1.45 + 0.2, 0.0, 1.0) * ktint, 0.0, 1.0);
		vec2 step1 = vec2(d.x > 0.38 ? 1.0 : (d.x < -0.38 ? -1.0 : 0.0), d.y > 0.38 ? 1.0 : (d.y < -0.38 ? -1.0 : 0.0));
		bool edge = false;
		for (int n = 1; n <= rim_px && region.z > 0.0 && key_strength > 0.0; n++) {
			ivec2 at = here + ivec2(step1 * thick * float(n));
			if (!inside(at) || texelFetch(TEXTURE, ivec2(vec2(at) * kept), 0).a < 0.5) {
				edge = true;
				break;
			}
		}
		if (edge) {
			col = mix(col, lift, key_strength);
		} else if (outline > 0.0 && outlined) {
			for (int k = 0; k < 4; k++) {
				ivec2 at = here + ivec2(k == 0 ? int(thick) : (k == 1 ? -int(thick) : 0), k == 2 ? int(thick) : (k == 3 ? -int(thick) : 0));
				if (!inside(at) || texelFetch(TEXTURE, ivec2(vec2(at) * kept), 0).a < 0.5) {
					col = mix(col, lift, outline);
					break;
				}
			}
		}
		if (flash.a > 0.0 && zoom > 0.0) {  // a hit lights the side that faces it: the outline full, 4 px behind it less
			vec2 mid = vec2(0.0, -45.0);
			vec2 fp = vec2(flash_at.x * facing, flash_at.y);
			float gap = distance(lp, fp);
			float close = gap < flash_at.z * 0.5 ? 1.0 : (gap < flash_at.z ? 0.55 : 0.0);
			vec2 n = normalize(fp - mid + vec2(0.001, 0.0));
			float face = dot(lp - mid, n) > 0.0 ? 0.4 : 0.0;
			if (outlined && close > 0.0) {
				face = 0.0;
				for (int k = 0; k < 3; k++) {
					ivec2 at = here + ivec2(round(n / zoom * (k == 0 ? 1.0 : (k == 1 ? 2.0 : 4.0))));
					if (!inside(at) || texelFetch(TEXTURE, ivec2(vec2(at) * kept), 0).a < 0.5) {
						face = k == 0 ? 1.0 : 0.4;
						break;
					}
				}
			}
			float w = flash.a * close * face;
			col = min(col * (1.0 + 0.45 * w) + flash.rgb * 0.2 * w, c.rgb * 1.25 + 0.05);  // his own colours brighter, never over 125 %
		}
		if (fire > 0.0 && zoom > 0.0) {  // a burning sword near him (as in the branch below): the side toward it warm, its edge in the fire's colour
			vec2 lamp = normalize(vec2(fire_dir.x * facing, fire_dir.y) + vec2(1e-4));
			float near = clamp(0.5 + 0.5 * dot(vec2(lp.x, lp.y + 42.0) / vec2(body_half, 42.0), lamp), 0.0, 1.0);
			col *= mix(vec3(1.0), vec3(1.16, 0.98, 0.80), fire * floor(near * 4.0 + 0.5) / 4.0);
			ivec2 step2 = ivec2(lamp.x > 0.38 ? 1 : (lamp.x < -0.38 ? -1 : 0), lamp.y > 0.38 ? 1 : (lamp.y < -0.38 ? -1 : 0)) * int(thick);
			float hem = 0.0;
			if (region.z > 0.0) {
				ivec2 e1 = here + step2;
				ivec2 e2 = here + step2 * 2;
				if (!inside(e1) || texelFetch(TEXTURE, ivec2(vec2(e1) * kept), 0).a < 0.5) {
					hem = 1.0;
				} else if (!inside(e2) || texelFetch(TEXTURE, ivec2(vec2(e2) * kept), 0).a < 0.5) {
					hem = 0.5;
				}
			}
			col = mix(col, vec3(1.0, 0.62, 0.26) * min(dot(c.rgb, lum) * 0.5 + 0.7, 1.1), fire * 0.75 * hem);
		}
		c.rgb = mix(col, haze.rgb, haze.a);
	} else if (c.a > 0.0) {
		vec3 lum = vec3(0.299, 0.587, 0.114);
		vec3 tint = clamp(ambient / max(dot(ambient, lum), 0.001), 0.0, 2.0);  // the colour only
		vec3 col = mix(c.rgb, c.rgb * tint, ambient_strength) * exposure;
		col *= 1.0 - feet_dark * smoothstep(feet_from, feet_to, lp.y);
		if (zoom > 0.0) {  // the side away from the light in shade, the lit side as drawn
			float side = clamp(lp.x / body_half * sign(d.x), -1.0, 1.0);
			float away = clamp(0.5 - 0.5 * side, 0.0, 1.0);
			if (moon.a > 0.0) {
				col *= mix(mix(vec3(1.32, 1.08, 0.80), vec3(0.98, 0.86, 0.68), smoothstep(0.45, 0.9, dot(c.rgb, lum))), moon.rgb, away);  // what is pale already does not glare
			}
			col *= 1.0 - shade * away;
		}
		vec2 step1 = vec2(d.x > 0.38 ? 1.0 : (d.x < -0.38 ? -1.0 : 0.0), d.y > 0.38 ? 1.0 : (d.y < -0.38 ? -1.0 : 0.0));
		if (moon.a > 0.0) {
			float high = 1.0 - step(0.5, texture(TEXTURE, tc + vec2(d.x > 0.0 ? -1.0 : 1.0, -1.0) * thick * px).a);
			col = mix(col, moon.rgb * min(dot(c.rgb, lum) * 0.5 + 0.7, 1.1), moon.a * high * (1.0 - smoothstep(-60.0, -20.0, lp.y)));  // head and shoulders
		}
		float edge = 1.0 - step(0.5, texture(TEXTURE, tc + step1 * thick * px).a);  // the next pixel toward the light is empty
		edge = max(edge, 0.5 * (1.0 - step(0.5, texture(TEXTURE, tc + 2.0 * step1 * thick * px).a)));  // a 2 px rim, its inner px half
		float rim_lum = moon.a > 0.0 ? min(dot(c.rgb, lum) * 1.7 + 0.28, 1.1) : min(dot(c.rgb, lum) * 0.4 + 0.8, 1.1);  // by a fire the outline stays an outline
		col = mix(col, rim * rim_lum, rim_strength * edge);  // near the sky's colour on the outline
		if (fire > 0.0 && zoom > 0.0) {  // the side toward it warm, its edge in the fire's colour
			vec2 at = normalize(vec2(fire_dir.x * facing, fire_dir.y) + vec2(1e-4));
			float near = clamp(0.5 + 0.5 * dot(vec2(lp.x, lp.y + 42.0) / vec2(body_half, 42.0), at), 0.0, 1.0);
			col *= mix(vec3(1.0), vec3(1.16, 0.98, 0.80), fire * floor(near * 4.0 + 0.5) / 4.0);
			vec2 step2 = vec2(at.x > 0.38 ? 1.0 : (at.x < -0.38 ? -1.0 : 0.0), at.y > 0.38 ? 1.0 : (at.y < -0.38 ? -1.0 : 0.0));
			float hem = 1.0 - step(0.5, texture(TEXTURE, tc + step2 * thick * px).a);
			hem = max(hem, 0.5 * (1.0 - step(0.5, texture(TEXTURE, tc + 2.0 * step2 * thick * px).a)));
			col = mix(col, vec3(1.0, 0.62, 0.26) * min(dot(c.rgb, lum) * 0.5 + 0.7, 1.1), fire * 0.75 * hem);
		}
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
