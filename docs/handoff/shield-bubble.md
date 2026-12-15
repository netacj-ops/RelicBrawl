# The new shield bubble: files and wiring (fable-refine, 2026-12-10)

The owner: "also the bubble shield looks bad"; on the old-vs-new sample (art/previews/fx/shield_sample.gif): "Yes, wire it".
A clear, semi-transparent player-colour bubble: clear in the middle and denser toward the edge, a crisp 1 px rim, a
bright arc on its upper left, a slow pulse; it shrinks (as now) and darkens toward dull red as it weakens. The
shield-hit flash and the break stay the pixelfx sheets.

## Files

- `art/shaders/shield_bubble.gdshader` (mine, new). Checked in a real opengl3 render against the sample's maths
  (`tools/art/fx/shield_bubble.py`): within 1 colour step at full and at 40% health.
- The view change below is yours (sent as hunks, against origin/master a3a4deb; view/main.gd has other edits in the
  main checkout, so I did not cut a patch file).

## view/main.gd

Next to the other preloads/consts:

```gdscript
const BUBBLE := preload("res://art/shaders/shield_bubble.gdshader")
```

Next to `var over := Node2D.new()`:

```gdscript
var bubbles: Array[ColorRect] = []  # the shield bubbles, one a player, children of `over` (world px)
```

In `_ready`, right after `add_child(over)`:

```gdscript
	for i in MAX_PLAYERS:
		var b := ColorRect.new()
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.visible = false
		var m := ShaderMaterial.new()
		m.shader = BUBBLE
		var c: Color = PLAYER_COLOURS[i]
		m.set_shader_parameter("colour", Vector3(c.r, c.g, c.b))
		b.material = m
		over.add_child(b)
		bubbles.append(b)
```

In `_draw_over`, replace the two draw lines of the shield:

```gdscript
		if f.shielding() and sim.winner() == -1:
			var c: Vector3i = f.shield_circle()
			var centre := Vector2(c.x, c.y) / sub
			over.draw_circle(centre, c.z / sub, Color(PLAYER_COLOURS[i], 0.35))
			over.draw_arc(centre, c.z / sub, 0.0, TAU, 32, PLAYER_COLOURS[i].lightened(0.5), -1.0)
```

with:

```gdscript
		var b: ColorRect = bubbles[i]
		b.visible = f.shielding() and sim.winner() == -1
		if b.visible:
			var c: Vector3i = f.shield_circle()
			var px: float = roundf(4.0 * c.z / sub + 2.0)  # art px across: the diameter at 2 art px a world px, plus 2
			b.size = Vector2(px, px) / VIEW_SCALE
			b.position = Vector2(c.x, c.y) / sub - b.size / 2.0
			var m := b.material as ShaderMaterial
			m.set_shader_parameter("px", px)
			m.set_shader_parameter("health", f.shield_health())
			m.set_shader_parameter("time", Time.get_ticks_msec() / 1000.0)
```

and hide the bubbles of a fighter that is OUT (its `continue` skips the line above): before that `continue`, add
`bubbles[i].visible = false`. Players past `count` never show theirs (they start hidden).

## core/fighter.gd (a one-line getter, yours)

```gdscript
## The shield's strength, 0 to 1 (the view's bubble darkens as it falls).
func shield_health() -> float:
	return float(shield_hp) / _t.shield_max
```

## Not covered

- `time` is wall-clock (cosmetic only: the pulse and the highlight's drift), so it is not part of the deterministic sim.
- A test, if you want one: the bubble is visible only while shielding, and its size follows shield_circle().
