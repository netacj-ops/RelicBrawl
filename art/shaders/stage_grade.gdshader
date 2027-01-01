shader_type canvas_item;
// view/sharp_pixels.gdshader for the stage's layers, and the map's mood in the same pass (view/lighting.gd, Full only):
// its grade (muted, more contrast, a little under the fighters' brightness), haze behind the fight, the foreground
// darker on a soft ramp, the picture's corners darker on a smooth ramp, and the light an attack throws on the map.
// On the layers' own pixels, so nothing is drawn over the picture a second time, and no fighter is darkened.

uniform float edges = 0.0;           // how dark the corners get
uniform float front = 0.0;           // how dark the foreground gets
uniform vec4 haze = vec4(0.0);       // its colour, and how much at its height, 95 px over the floor
uniform float sky = 0.0;             // how dark the map gets high over the floor: a storm's sky
uniform vec3 grade = vec3(0.0);     // mute (toward grey), contrast, sink (darker under the fighters)
uniform vec4 glow = vec4(0.0);      // an attack's light: where (SCREEN_UV), 1 / its reach squared (art px), how strong
uniform vec3 glow_c = vec3(0.0);
uniform sampler2D lights : filter_linear, hint_default_black, repeat_disable;  // every light on the map now, one small picture of the screen (view/lighting.gd Lamps): colour times strength
uniform vec4 lit = vec4(0.0, 0.0, 1.0, 1.0);  // the part of the screen (SCREEN_UV) those lights reach, its first and last corner
uniform float shadows = 0.0;        // the rays' trial (view/lighting.gd rays): how dark a cast shadow in the light picture's alpha makes the map
uniform float any_light = 0.0;      // 1 while the light picture holds a light (view/lighting.gd _picture)
uniform float day = 1.0;            // the sun or moon behind a passing cloud: the whole map this bright
uniform float back = 1.0;           // how much of a fighter's or a hit's light the far painting takes: 1 a wall close behind, 0 open sky and far land (view/lighting.gd)
uniform float under = 1.0;          // and how much of it the far painting takes under the floor line: 1 ground at the deck's foot, 0 clouds far below
uniform float far = 0.0;            // 1 on the far painting's layer (view/stage_view.gd)
uniform float water = 0.0;          // 1 on a layer of water: a light over it is drawn down it in a streak, on the crests
uniform float offing = 0.0;         // on water: this many art px over the floor line it is far off and takes no fighter's light, like the still sea painted beside it; 0 = near all over
uniform float wide = 1.7778;        // the screen's width over its height
uniform vec2 line = vec2(2.0, 1.0);  // the floor line on the screen (SCREEN_UV) and how many art px the screen is tall there

uniform float tone = 0.0;            // the map's colour script: its shade's colour in the darks, its key's in the lights, this strong (view/lighting.gd _lift)
uniform vec3 tone_lo = vec3(0.5);
uniform vec3 tone_hi = vec3(1.0);
uniform float bold = 0.0;            // the source glows, and lights the air behind the fight: how much of it this map takes (view/lighting.gd room)
uniform vec2 src = vec2(2.0);        // where the map's main source is (SCREEN_UV)
uniform vec3 src_c = vec3(1.0);
uniform float fade = 1.0;            // a layer coming in or going out (view/stage_view.gd show_stage `soft`): on what is drawn only, not on what it counts as above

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
	vec4 c = texture(TEXTURE, mix(sharp, floor(uv) + 0.5, step(0.99, fw) * step(fw, vec2(1.01))) / size) * tint;
	if (c.a > 0.0) {  // most of a rain, mist or sand picture is empty: nothing to light there
		// Every layer's every pixel runs this, so it is kept to a few multiplications: no pow, no root
		c.rgb = mix(c.rgb, vec3(dot(c.rgb, vec3(0.299, 0.587, 0.114))), grade.x);
		c.rgb = mix(c.rgb, c.rgb * c.rgb * (3.0 - 2.0 * c.rgb), grade.y) * (1.0 - grade.z);
		float px = (SCREEN_UV.y - line.x) * line.y;  // art px under the floor line
		if (tone > 0.0) {
			float b0 = dot(c.rgb, vec3(0.299, 0.587, 0.114));
			vec3 lo = tone_lo / max(dot(tone_lo, vec3(0.299, 0.587, 0.114)), 0.05);  // colour only: the darks keep their depth
			vec3 hi = tone_hi / max(dot(tone_hi, vec3(0.299, 0.587, 0.114)), 0.05);
			c.rgb = mix(c.rgb, c.rgb * mix(lo, hi, b0 * b0 * (3.0 - 2.0 * b0)), tone);
		}
		if (bold > 0.0) {
			vec2 g = (SCREEN_UV - src) * vec2(wide, 1.0);
			float near_src = 1.0 / (1.0 + dot(g, g) * 7.0);
			float room = 1.0 - dot(c.rgb, vec3(0.299, 0.587, 0.114));  // what is bright already takes less: nothing burns out
			float air = clamp(-px * 0.1, 0.0, 1.0) * clamp(1.0 - abs(px + 55.0) * 0.009, 0.0, 1.0);  // the air behind the fight, from the deck's top up: the fighters stand before its light
			c.rgb += src_c * (bold * room * (0.34 * near_src * near_src + 0.2 * air * (0.3 + 0.7 * near_src)));
		}
		c.rgb = mix(c.rgb, haze.rgb * tint.rgb, haze.a * clamp(1.0 - abs(px + 95.0) * 0.008, 0.0, 1.0) * clamp(-1.0 - px * 0.03846, 0.0, 1.0));
		c.rgb *= 1.0 - sky * clamp((-60.0 - px) * 0.006, 0.0, 1.0);  // from 60 px over the floor, in over 165 px
		c.rgb *= 1.0 - front * clamp((px - 14.0) * 0.0125, 0.0, 1.0);  // in over 80 px: flat steps showed as straight lines across the picture
		vec2 q = (SCREEN_UV - 0.5) * vec2(1.6667, 1.6129);
		float t = clamp((dot(q, q) - 0.25) * 1.0417, 0.0, 1.0);  // 0 inside the middle oval, 1 at the corners
		c.rgb *= 1.0 - edges * t * (0.5 + 0.5 * t);  // a smooth ramp: steps showed as rings on the painted maps
		// a sword cannot light a sky miles away: the far painting takes fighters' light only where it is a wall close by, mist and rain before it faintly
		// The far painting holds the sky and the ground at the deck's foot alike: over the floor line it is far, under it near.
		float low = clamp((px + 40.0) * 0.0125, 0.0, 1.0);  // from 40 px over the floor line to 40 under it, eased: a short straight ramp showed as a level band in the mist
		float takes = mix(mix(mix(0.3, 1.0, step(0.9, c.a)), 1.0, max(back, water)), mix(back, under, low * low * (3.0 - 2.0 * low)), far);
		float close = offing > 0.0 ? smoothstep(-offing, 60.0 - offing, px) : 1.0;
		if (glow.w > 0.0) {  // the attack light as it was, only where the moving lights are off
			vec2 g = (SCREEN_UV - glow.xy) * vec2(line.y * wide, line.y);
			float near_it = clamp(1.0 - dot(g, g) * glow.z, 0.0, 1.0);
			c.rgb += c.rgb * glow_c * (glow.w * near_it * near_it * takes * close);  // the map's own colours brighter: no wash of light over it
		}
		if (any_light * takes > 0.0 && all(greaterThanEqual(SCREEN_UV, lit.xy)) && all(lessThanEqual(SCREEN_UV, lit.zw + vec2(0.0, 0.28 * step(0.001, water))))) {  // nothing lit on the map, or this pixel beyond every light's reach: no read
			float bright = dot(c.rgb, vec3(0.299, 0.587, 0.114));
			vec4 both = texture(lights, SCREEN_UV);
			c.rgb *= 1.0 - shadows * both.a * max(takes, 0.5);  // the rays' trial: where a fighter stands between this place and the sun
			vec3 by = both.rgb * (3.0 * takes);  // read once: no loop over lights here; kept at a third (Lighting.KEPT), so a strong light keeps its colour
			if (water > 0.0) {  // no round patch and no film on water: the light above runs down it on the waves' own bright crests only, the dark water between takes next to none
				float crest = clamp((bright - 0.2) * 4.0, 0.0, 1.0);  // shortcut: crests by brightness, the wave's own facing when the sea hands its facing picture over
				by *= 0.2;
				if (crest > 0.0) {  // dark water: the three reads are skipped, most of a sea
					vec3 above = (texture(lights, SCREEN_UV - vec2(0.0, 0.07)).rgb + texture(lights, SCREEN_UV - vec2(0.0, 0.16)).rgb + texture(lights, SCREEN_UV - vec2(0.0, 0.28)).rgb);  // a third each, times the 3 it is kept by
					by = max(by * 5.0, above) * (0.2 + 1.8 * crest);
				}
			}
			by /= max(1.0, max(by.r, max(by.g, by.b)));  // capped as a whole, so it keeps its colour
			by *= close;  // after the cap: before it the strong light of a charge came in at once, on a level line
			c.rgb += ((c.rgb + vec3(0.10, 0.07, 0.04)) * by * (1.0 - bright * bright));  // capped as a whole, so it keeps its colour (channel by channel it went olive); what is bright already takes less: no burnt-out sky  // the map's own colours brighter and warmer; a breath of the light's own colour on what is dark
			c.b = mix(c.b, min(c.b, c.g), clamp(by.r - by.b, 0.0, 1.0));  // a fire on blue ground: amber or brown, never purple or pink. Blue goes out where the warm light lands
		}
		c.rgb *= day;
	}
	COLOR = vec4(c.rgb, c.a * fade);
}
