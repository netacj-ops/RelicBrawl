// fighter_light.gdshader: stage lighting on a fighter's drawn frames (the owner: "these characters should have lighting
// effect them", "2" on the strength, "not brighter just better lighting effects"). Never brighter than the drawing: a tint
// in the map's light with exposure at most 1, the side away from the light falling into shade, a 2 px rim of the sky's
// light on the edges facing it, slightly darker toward the feet. His shadow on the floor is cast_shadow.gdshader's.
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
uniform vec4 moon = vec4(0.0);           // at a fire by night (the fighter select): the side away from it takes this colour, its upper edge as strong as alpha
uniform vec2 ground = vec2(0.0);          // the ground point of the drawing shown, texels of the whole texture (FramePlayer)
uniform float sunk = 0.0;                 // stuck in the floor this deep, game px: nothing of him shows under it
uniform vec4 haze = vec4(0.0);            // far off, a KO into the distance (view/ko_show.gd): this much of the air's colour over him
uniform float blood = 0.0;               // the finishing blow's blood on his front and his weapon, 1: all of it (view/finisher.gd)
uniform sampler2D worn : filter_nearest, hint_default_transparent;  // where it is, on a man of the drawings' size turned right: his ground point is its texel (24, 234)
uniform vec2 gore = vec2(0.0);            // the fight's blood on him (view/gore.gd): his body's, 1 as at 100 %, and his weapon's
uniform sampler2D gore_map : filter_nearest, hint_default_transparent;  // for the sheet shown, a quarter of it (tools/art/atlas/blood_map.py): red, green where the place lies on gore_worn, blue how it is turned, alpha how sure
uniform vec2 gore_size = vec2(0.0);       // its size; 0: he has none
uniform sampler2D gore_worn : filter_nearest, hint_default_transparent;  // red: when it comes; green how dark; blue under half: his body, how fresh, over: his weapon; alpha how thick
uniform float fire = 0.0;                // a burning sword near him (view/sword_fire.gd): how strong its light is on him
uniform float fire_near = 1.0;           // 0: the sword's light on him as it was before the moving lights (Lighting.moving off)
uniform vec2 fire_dir = vec2(0.0, -1.0);  // and where it is, screen space, y down
uniform float zoom = 0.0;                 // game px per texel; 0 = nobody set it: no shade
uniform float body_half = 22.0;           // px from the ground point to the body's side, for the shade
uniform int alt_count = 0;                // a mirror match's later player: these drawn colours swapped (main.gd alt_swap)
uniform vec3 alt_from[9];
uniform vec3 alt_to[9];
uniform float alt_cloth = 0.0;            // over 0: his cloth, marked in his sheets by tools/art/atlas/cloth.py (alpha 254 for 255), is dyed alt_to[0]; 0 = as drawn
uniform bool alt_gold = false;            // and his second cloth or trim, alpha 253, alt_to[1]
uniform vec3 alt_base[2];                 // what colour the two are as drawn, in their lit folds
uniform float strong = 0.0;               // 1: the map's key light on him (view/lighting.gd), the block below; 0: the light as it was
uniform vec3 key = vec3(1.0);             // the key light's colour: his outline toward it and his lit side
uniform float key_strength = 0.9;
uniform float lit = 1.0;                  // the lit side's level, 1: as drawn
uniform float lit_tint = 0.5;
uniform vec3 shadow_c = vec3(0.1);        // the shade's colour
uniform int rim_px = 2;                   // game px of bright outline toward the light
uniform float outline = 0.0;              // dark maps: a faint line of the light round the rest of his outline
uniform sampler2D form_map : filter_linear, hint_default_black;  // his light map of the sheet shown (FramePlayer): a quarter of the sheet
uniform vec2 form_at = vec2(0.0);         // where the shown texture's texel (0, 0) lies in that map and in gore_map, in sheet texels: 0 for a whole sheet
uniform vec2 form_size = vec2(0.0);       // its size; 0: he has none, and is lit flat
uniform float key_wash = 0.0;             // how much of a fire or lamp near him is on him, 0 to 1: his colours go toward its colour
uniform float key_near = 1.0;             // how much of the map's sources reaches him now (view/lighting.gd light_at): 0 none, 1 the map's own level
uniform float bold = 0.0;                 // Full: a clear rim of the key light inside his outline on the side toward it, brighter than drawn, and a deeper far side
uniform float drama = 0.6;                // how strong the light by form is: 0 calm, 1 dramatic (view/lighting.gd DRAMA)
uniform vec4 body_glow = vec4(0.0);       // a sign on his whole body, its colour and how strong (0 to 1): super armour, a dodge. Whoever shows one sets it and takes it away
uniform float reach = 0.0;                // -1: no light by his form, he is lit flat (a figure whose light is painted in, a chain); else unused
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

// a cloth of another colour in the drawing's own light: how light and how warm each px is against the cloth's own colour stays, so its folds and outline do
vec3 dyed(vec3 texel, vec3 base, vec3 dye) {
	const vec3 LUMA = vec3(0.299, 0.587, 0.114);
	float g = dot(texel, LUMA) / max(dot(base, LUMA), 0.001);
	vec3 own = texel / max(base, vec3(0.001)) / max(g, 0.001);
	return clamp(dye * min(g, 0.5 + 0.5 * g) * mix(vec3(1.0), own, 0.4), 0.0, 1.0);
}

// the place on gore_worn that the sheet's texel `at` shows, by the small texel `cell` of the map; z how sure
vec3 worn_at(vec2 at, ivec2 cell) {
	vec4 t = texelFetch(gore_map, clamp(cell, ivec2(0), ivec2(gore_size) - 1), 0);
	float a = -t.b * 255.0 / 256.0 * TAU;
	vec2 o = at - (vec2(cell) * 4.0 + 2.0);
	return vec3(t.rg * 255.0 + vec2(cos(a) * o.x - sin(a) * o.y, sin(a) * o.x + cos(a) * o.y), t.a);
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
	vec4 drawn = c.a > 0.0 && (strong <= 0.0 || alt_count > 0 || alt_cloth > 0.0 || alt_gold) ? texture(TEXTURE, tc) : vec4(0.0);  // read only where it is used
	vec3 texel = drawn.rgb;
	for (int k = 0; k < (c.a > 0.0 ? alt_count : 0); k++) {  // his cloth only, by exact colour: skin and metal stay as drawn
		if (distance(texel, alt_from[k]) < 0.004) {
			c.rgb = alt_to[k] * modulate_c.rgb;
		}
	}
	if (alt_cloth > 0.0 && drawn.a > 0.994 && drawn.a < 0.998) {
		c.rgb = dyed(texel, alt_base[0], alt_to[0]) * modulate_c.rgb;
	}
	if (alt_gold && drawn.a > 0.990 && drawn.a < 0.994) {
		c.rgb = dyed(texel, alt_base[1], alt_to[1]) * modulate_c.rgb;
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
	if (gore_size.x > 0.0 && gore.x + gore.y > 0.0 && c.a > 0.5) {  // before the light: blood lies in it like his cloth
		vec2 at = (floor(uv) + 0.5) / kept + form_at;
		vec3 own = worn_at(at, ivec2(at / 4.0));
		if (own.z > 0.05) {
			vec2 grid = at / 4.0 - 0.5;
			vec2 part = fract(grid);
			vec2 sum = vec2(0.0);
			float much = 0.0;
			float sure = 0.0;
			for (int k = 0; k < 4; k++) {  // smooth between the map's texels, but not across to another part of his body
				ivec2 to = ivec2(k % 2, k / 2);
				vec3 p = worn_at(at, ivec2(floor(grid)) + to);
				vec2 near = mix(1.0 - part, part, vec2(to));
				float w = near.x * near.y;
				sure += w * p.z;
				w *= step(0.05, p.z) * step(distance(p.xy, own.xy), 4.0);
				sum += w * p.xy;
				much += w;
			}
			vec4 b = texelFetch(gore_worn, clamp(ivec2(floor(much > 0.0 ? sum / much : own.xy)), ivec2(0), textureSize(gore_worn, 0) - 1), 0);
			float when = b.r * 255.0 / 254.0;
			bool steel = b.b > 0.5;
			float light = max(c.r, max(c.g, c.b));
			float k = clamp((steel ? gore.y - when : gore.x - when * 5.08) / 0.1, 0.0, 1.0) * b.a * step(0.35, sure) * clamp((light - 0.1) / 0.12, 0.0, 1.0);  // his dark lines stay
			vec3 dried = mix(vec3(0.30, 0.050, 0.040), vec3(0.50, 0.045, 0.040), fract(b.b * 255.0 / 128.0)) * (1.0 - 0.55 * b.g);
			c.rgb = mix(c.rgb, dried * (0.55 + light) * modulate_c.rgb, k);
		}
	}
	float thick = zoom > 0.0 ? max(1.0, round(1.0 / zoom)) : 1.0;  // texels in one game px
	if (c.a > 0.0 && strong > 0.0) {  // the map's light by his form: his light map (tools/art/atlas/light_map.py) says how each part is rounded, so the light turns slowly across it and the drawing's own detail stays as drawn
		vec3 lum = vec3(0.299, 0.587, 0.114);
		vec3 tint = clamp(ambient / max(dot(ambient, lum), 0.001), 0.0, 2.0);
		vec3 ktint = clamp(key / max(dot(key, lum), 0.001), 0.0, 2.0);
		// red, green: the surface's slope; blue: calm (a face, a thin part, a blade); alpha: the rim's band. No map: flat, no rim
		vec4 f = form_size.x > 0.0 && reach >= 0.0 ? texture(form_map, ((floor(uv) + 0.5) / kept + form_at) / (4.0 * form_size)) : vec4(0.5, 0.5, 0.0, 0.0);
		if (form_size.x > 0.0 && reach >= 0.0) {  // the slope from a little round: across flat cloth the light turned in one px, a straight seam; now over some 5 game px
			vec2 at = ((floor(uv) + 0.5) / kept + form_at) / (4.0 * form_size);
			vec2 o = 1.5 / form_size;
			f.rg = f.rg * 0.4 + 0.15 * (texture(form_map, at + vec2(o.x, 0.0)).rg + texture(form_map, at - vec2(o.x, 0.0)).rg + texture(form_map, at + vec2(0.0, o.y)).rg + texture(form_map, at - vec2(0.0, o.y)).rg);
		}
		vec2 slope = (f.rg * 2.0 - 1.0) * 2.0;
		float calm = f.b;
		float band = clamp((f.a - 0.02) / 0.98, 0.0, 1.0);
		float level = 1.0 / mix(0.9, 0.5, drama);  // how round he is taken to be
		float l = dot(c.rgb, lum);
		vec3 n = normalize(vec3(slope * level, 1.0));
		vec3 sun = normalize(vec3(d * level, 0.8333));
		float turn = (dot(n, sun) - sun.z) * 2.1 * mix(1.0, 1.7, drama) * (1.0 - 0.75 * calm) * key_near;
		float q = max(clamp(0.6 + turn / (1.5 + 1.2 * abs(turn)), 0.0, 1.0), mix(0.55, 0.5, drama) * calm);  // 0 shade, 0.5 the map's level, 1 light; a face never under a light shade
		float grey = clamp(1.0 - (max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))) / 0.12, 0.0, 1.0);
		vec3 base = mix(c.rgb, c.rgb * tint, ambient_strength * (1.0 - 0.45 * calm) * (1.0 - 0.6 * drama * grey));  // steel keeps its grey in the middle tones
		vec3 dark = base * exposure * (1.0 - min(shade * mix(0.9, 1.15, drama), 0.62));
		dark = mix(dark, dark * tint, 0.28);  // toward the map's colour, not to black
		vec3 mid = base * (exposure + mix(0.12, 0.2, drama));
		float most = mix(1.15, 1.3, drama);
		vec3 bright = min(mix(c.rgb, c.rgb * ktint, lit_tint * 0.6) * max(lit, most - 0.05), c.rgb * mix(most, 1.15, calm) + 0.02);
		bright = min(bright, c.rgb + (1.0 - c.rgb) * 0.4);  // pale cloth goes up softly: never a flat of pure white
		vec3 col = q < 0.5 ? mix(dark, mid, q * 2.0) : mix(mid, bright, q * 2.0 - 1.0);
		// floors: dark cloth keeps its folds, bright steel (a blade, an axe head) stays near the drawing
		float steel = 0.9 * max(clamp((l - 0.5) / 0.12, 0.0, 1.0), clamp(calm * 2.5, 0.0, 1.0)) * (1.0 - clamp((abs(c.r - c.g) + max(c.g - c.b, 0.0) - 0.12) / 0.1, 0.0, 1.0));
		col = max(col, c.rgb * max(0.75 - 0.4 * clamp((l - 0.08) / 0.32, 0.0, 1.0), steel));
		col = mix(col, min(col * ktint * 1.15, col + 0.16), key_wash * (0.2 + 0.6 * q));  // by a fire: its colour over him, most on the side toward it
		// the rim: the map's soft band, as far as that part faces the light; never on his dark outline, hardly on pale things
		vec2 way = slope / max(length(slope), 0.02);
		float own = clamp((l - 0.10) / 0.12, 0.0, 1.0);
		float toward = clamp(dot(way, d) * 1.4 - 0.2, 0.0, 1.0);
		vec3 lift = clamp(clamp(c.rgb * mix(1.3, 1.6, drama) + 0.08, 0.0, 1.0) * ktint + 0.22 * drama * key, 0.0, 1.0);
		float pale = 1.0 - 0.85 * smoothstep(0.45, 0.75, l);  // what is drawn pale has its light already
		col = mix(col, lift, band * own * pale * max(toward * key_strength * mix(0.8, 1.0, drama) * min(key_near, 1.0), 0.3 * outline * (1.0 - toward)));
		if (bold > 0.0 && zoom > 0.0) {
			float side = clamp(lp.x * d.x / body_half, -1.0, 1.0);  // his large form: the side away from the source falls into the shade's colour, smoothly across him
			float away = clamp(0.3 - 0.7 * side, 0.0, 1.0);  // from past his middle: his front and his face keep their light
			col = mix(col, max(col * tint * 0.5, c.rgb * 0.45), bold * 0.55 * away * away * (3.0 - 2.0 * away) * (1.0 - 0.6 * calm));
			float w = 0.0;  // how near the outline toward the source is: full at it, out to nothing some 5 game px inside
			for (int k = 4; k >= 1; k--) {
				w = texture(TEXTURE, tc + d * (float(k) * 1.3 * thick) * px).a < 0.5 ? 1.25 - 0.25 * float(k) : w;
			}
			w *= w * (3.0 - 2.0 * w) * clamp((l - 0.06) / 0.1, 0.0, 1.0) * (1.0 - 0.25 * smoothstep(0.6, 0.9, l));  // not on his dark line, a little less on what is pale already
			col = mix(col, min(col * 1.7 + ktint * 0.5, vec3(1.0)) * mix(vec3(1.0), key / max(key.r, max(key.g, max(key.b, 0.001))), 0.75), bold * w * min(key_strength, 1.0) * min(key_near, 1.0));
			float lilac = clamp((min(col.r, col.b) - col.g) * 8.0, 0.0, 1.0) * clamp(1.0 - (max(col.r, col.b) - col.g - 0.12) * 4.0, 0.0, 1.0);  // greyish pink and lilac only: red and blue cloth stay
			col.r -= max(col.r - col.g, 0.0) * 0.85 * lilac * bold;  // grey steel and lacquer never lean lilac in a tinted light: steel blue
		}
		if (flash.a > 0.0 && zoom > 0.0) {  // a hit's light, a glowing move's: the parts that face it, fading with the way to it
			vec2 to = vec2(flash_at.x * facing, flash_at.y) - lp;
			float near_it = clamp(1.0 - length(to) / max(flash_at.z, 1.0), 0.0, 1.0);
			float w = flash.a * near_it * clamp(0.45 + dot(n, normalize(vec3(normalize(to + vec2(0.001, 0.0)) * level, 0.5))), 0.0, 1.0);
			col = min(col * (1.0 + 0.45 * w) + flash.rgb * (0.2 * w + 0.5 * w * band * own * clamp(dot(way, normalize(to + vec2(0.001, 0.0))), 0.0, 1.0)), max(col, c.rgb * 1.25 + 0.05));  // his own colours brighter, never over 125 %
		}
		if (fire > 0.0 && zoom > 0.0) {  // a burning sword near him: the parts toward it warm, their rim in the fire's colour
			vec2 lamp = normalize(vec2(fire_dir.x * facing, fire_dir.y) + vec2(1e-4));
			float lit_by = mix(fire, min(fire * 2.2, 1.0) * clamp(0.15 + dot(lp - vec2(0.0, -45.0), lamp) / mix(16.0, 50.0, lamp.y * lamp.y), 0.0, 1.0), fire_near);  // most on the end or side of him toward it, fading to his belt or his middle; his far part as it was
			col *= mix(vec3(1.0), mix(vec3(1.16, 0.98, 0.80), vec3(1.34, 1.0, 0.70), fire_near), lit_by * clamp(0.45 + dot(n, normalize(vec3(lamp * level, 0.5))), 0.0, 1.0));
			col *= mix(vec3(1.0), vec3(1.08, 1.0, 0.88), min(fire * 1.5, 1.0) * fire_near);  // and a breath of it on his far side: grey steel beside the orange read as blue
			col = mix(col, vec3(1.0, 0.62, 0.26) * min(l * 0.5 + 0.7, 1.1), fire * 0.75 * band * own * clamp(dot(way, lamp) * 1.4 - 0.2, 0.0, 1.0));
		}
		col += body_glow.rgb * (body_glow.a * (0.12 + 0.55 * band * own));  // a sign on his body (armour, a dodge): a little all over, most along his outline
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
		edge *= step(0.5, drawn.a);  // on his own pixels only: shown larger, the blended px round him took it on every side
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
	}
	if (sunk > 0.0 && lp.y > -sunk) {
		c.a = 0.0;
	}
	COLOR = c;
}
