shader_type canvas_item;
render_mode blend_disabled;
// One picture of a map's loop (view/stage_view.gd "loop") in its own colours, drawn once each time it changes, so the map
// reads one finished picture for each px of the screen instead of up to four numbers and four colours.
// Each px of the sheet is a number (0 = clear), its colour stands in the palette.
uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform sampler2D palette : filter_nearest, repeat_disable;
uniform vec2 cell = vec2(1.0);
uniform vec2 corner = vec2(0.0);  // the picture's, on its sheet

void fragment() {
	int n = int(texelFetch(sheet, ivec2(UV * cell) + ivec2(corner), 0).r * 255.0 + 0.5);
	vec4 k = n == 0 ? vec4(0.0) : texelFetch(palette, ivec2(n, 0), 0);
	COLOR = vec4(k.rgb * k.a, k.a);  // by their weight, so they meet right when the picture is shown larger
}
