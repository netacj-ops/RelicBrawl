// shield_bubble.gdshader: the held shield bubble (the owner: "also the bubble shield looks bad"). On a square quad
// round the bubble: a semi-transparent player-colour disc, clear in the middle and denser toward the edge, a crisp 1 px
// rim, a bright arc on its upper left, a slow pulse; it darkens toward red as it weakens (the quad shrinks with it, as
// Fighter.shield_circle() says). Pixel-clean: everything is worked out per art pixel (`px` art px across the quad).
// Same maths as tools/art/fx/shield_bubble.py. By fable-refine.
shader_type canvas_item;

uniform vec3 colour = vec3(0.85, 0.25, 0.25);  // the player's colour, sRGB
uniform float health : hint_range(0.0, 1.0) = 1.0;
uniform float px = 54.0;                       // art px across the quad (the bubble's diameter plus 2)
uniform float time = 0.0;                       // seconds, for the pulse

void fragment() {
	vec2 p = (floor(UV * px) + 0.5) - px * 0.5;      // this art pixel's centre, from the bubble's
	float r = px * 0.5 - 1.0;
	float d = length(p);
	vec4 c = vec4(0.0);
	if (d < r) {
		vec3 weak = vec3(0.55, 0.12, 0.10);
		vec3 col = mix(colour, weak, pow(1.0 - health, 1.5) * 0.7);
		float pulse = 1.0 + 0.08 * sin(time * 3.0);
		float k = d / r;
		float a = mix(0.07, 0.30, k * k * k) * pulse;             // the soft inner gradient: clear middle, denser edge
		a = floor(a * 16.0 + 0.5) / 16.0;                         // in steps, like the pixel art
		c = vec4(col, a);
		if (d >= r - 1.0) {                                       // the crisp 1 px rim
			c = vec4(mix(col, vec3(1.0), 0.45), 0.85);
		} else {
			float ang = atan(p.y, p.x);                           // y down: the top is -PI/2
			float mid = -2.2 + 0.15 * sin(time * 1.3);            // upper left, drifting a little
			float span = 1.0 - abs(ang - mid) / 0.75;
			if (d >= r - 4.0 && d < r - 2.0 && span > 0.0) {      // the arc highlight, 2 px in from the rim
				c = vec4(mix(col, vec3(1.0), 0.75), 0.55 * min(1.0, span * 2.0));
			}
		}
	}
	COLOR = c;
}
