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
uniform float day = 1.0;            // the sun or moon behind a passing cloud: the whole map this bright
uniform float back = 1.0;           // how much of a fighter's or a hit's light the far painting takes: 1 a wall close behind, 0 open sky and far land (view/lighting.gd)
uniform float far = 0.0;            // 1 on the far painting's layer (view/stage_view.gd)
uniform float tuft = 0.0;           // 1 on a layer of grass tufts or reeds (view/stage_view.gd sets it): UV.y 0 is the tip, 1 the root
uniform float water = 0.0;          // 1 on a layer of water: a light over it is drawn down it in a streak, on the crests
uniform float wide = 1.7778;        // the screen's width over its height
uniform vec2 line = vec2(2.0, 1.0);  // the floor line on the screen (SCREEN_UV) and how many art px the screen is tall there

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
	// Every layer's every pixel runs this, so it is kept to a few multiplications: no pow, no root, no branch
	c.rgb = mix(c.rgb, vec3(dot(c.rgb, vec3(0.299, 0.587, 0.114))), grade.x);
	c.rgb = mix(c.rgb, c.rgb * c.rgb * (3.0 - 2.0 * c.rgb), grade.y) * (1.0 - grade.z);
	float px = (SCREEN_UV.y - line.x) * line.y;  // art px under the floor line
	c.rgb = mix(c.rgb, haze.rgb * tint.rgb, haze.a * clamp(1.0 - abs(px + 95.0) * 0.008, 0.0, 1.0) * clamp(-1.0 - px * 0.03846, 0.0, 1.0));
	c.rgb *= 1.0 - sky * clamp((-60.0 - px) * 0.006, 0.0, 1.0);  // from 60 px over the floor, in over 165 px
	c.rgb *= 1.0 - front * clamp((px - 14.0) * 0.0125, 0.0, 1.0);  // in over 80 px: flat steps showed as straight lines across the picture
	vec2 q = (SCREEN_UV - 0.5) * vec2(1.6667, 1.6129);
	float t = clamp((dot(q, q) - 0.25) * 1.0417, 0.0, 1.0);  // 0 inside the middle oval, 1 at the corners
	c.rgb *= 1.0 - edges * t * (0.5 + 0.5 * t);  // a smooth ramp: steps showed as rings on the painted maps
	vec2 g = (SCREEN_UV - glow.xy) * vec2(line.y * wide, line.y);
	float near_it = clamp(1.0 - dot(g, g) * glow.z, 0.0, 1.0);
	// a sword cannot light a sky miles away: the far painting takes fighters' light only where it is a wall close by, mist and rain before it faintly
	// The far painting holds the sky and the ground at the deck's foot alike: over the floor line it is far, under it near.
	float takes = mix(mix(mix(0.3, 1.0, step(0.9, c.a)), 1.0, max(back, max(tuft, water))), mix(back, 1.0, clamp((px + 10.0) * 0.025, 0.0, 1.0)), far);
	c.rgb += c.rgb * glow_c * (glow.w * near_it * near_it * takes);  // the map's own colours brighter: no wash of light over it
	float bright = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 by = texture(lights, SCREEN_UV).rgb * (3.0 * takes);  // read once: no loop over lights here; kept at a third (Lighting.KEPT), so a strong light keeps its colour
	if (tuft > 0.0) {  // grass by a light: the tips catch it, the roots hardly; the edge on the light's side a rim
		float side = texture(lights, SCREEN_UV + vec2(0.02, 0.0)).r - texture(lights, SCREEN_UV - vec2(0.02, 0.0)).r;
		float open = 1.0 - texture(TEXTURE, UV + vec2(sign(side), 0.0) / size).a;
		by = max(by, texture(lights, SCREEN_UV - vec2(0.0, 0.14)).rgb * 2.4);  // grass before and under the deck's edge sees the fire over it
		by *= tuft * (0.8 + 2.4 * (1.0 - UV.y) + 1.5 * open * step(0.004, abs(side)));
	}
	vec3 tips = tuft * by / max(1.0, max(by.r, max(by.g, by.b))) * (0.06 + 0.3 * (1.0 - UV.y));  // on grass the light is laid on as its own colour, most at the tips: times a nearly black blade it was nothing
	if (water > 0.0) {  // no round patch on water: the light above runs down it, broken by the waves' own bright crests
		vec3 above = (texture(lights, SCREEN_UV - vec2(0.0, 0.07)).rgb + texture(lights, SCREEN_UV - vec2(0.0, 0.16)).rgb + texture(lights, SCREEN_UV - vec2(0.0, 0.28)).rgb);  // a third each, times the 3 it is kept by
		float crest = clamp((dot(c.rgb, vec3(0.299, 0.587, 0.114)) - 0.12) * 5.0, 0.0, 1.0);
		by = mix(by, max(by, above) * (0.2 + 1.8 * crest), water);  // shortcut: crests by brightness, the wave's own facing when the sea hands its facing picture over
	}
	c.rgb = (c.rgb + (c.rgb + vec3(0.10, 0.07, 0.04)) * by / max(1.0, max(by.r, max(by.g, by.b))) * (1.0 - bright * bright) + tips) * day;  // capped as a whole, so it keeps its colour (channel by channel it went olive); what is bright already takes less: no burnt-out sky  // the map's own colours brighter and warmer; a breath of the light's own colour on what is dark
	COLOR = c;
}
