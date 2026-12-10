class_name StageView
extends Node2D
## A stage's art (MVP §11): art/stages/<id>/stage.json in `fable-refine`'s format (its `_note`), its layers in order, in
## view px, behind the fighters and the effects. A layer with `scroll` or `scroll_y` moves that many px a game frame and
## wraps; `pulse` sets its alpha; `blend` "add" adds its light. `parallax` waits for a camera. The fight is the same on
## every stage: core/stage.gd's one layout, which each `geometry` must equal (tests/view/test_stages.gd).
# shortcut: the stage id never reaches the sim, since every layout is the same; when one differs, the Sim takes its
# geometry (and an online room sends the id) before that test is changed.

const IDS: PackedStringArray = ["colosseum", "fjord", "temple", "castle", "pyramid", "swamp"]  # the stage select's order: the Tempest's maps first, then the original (Game adds the causeway with its walk-off floor)
const DIR := "res://art/stages/%s/"
const SCREEN := Vector2(960, 540)
const OVERSCAN := 1.05  # the far plate (the first layer) is drawn this much larger, so the 12 px shake shows no edge


## Stage `id`'s stage.json, or {} if it cannot be read.
static func info(id: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR % id + "stage.json"))
	return v if v is Dictionary else {}


## Replaces the layers with stage `id`'s.
func show_stage(id: String) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var layers: Array = info(id).get("layers", [])
	for n in layers.size():
		var l: Dictionary = layers[n]
		var tex: Texture2D = load(DIR % id + String(l.file))
		if tex == null:
			continue  # Godot has printed which file; the rest of the stage still draws
		var layer := Layer.new(tex, l, n == 0)
		if l.get("blend", "") == "add":
			var add := CanvasItemMaterial.new()
			add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			layer.material = add
		add_child(layer)
	at_frame(0)


## Moves and fades the layers to game frame `f`: they follow the sim, so a pause stops them.
func at_frame(f: int) -> void:
	for c in get_children():
		(c as Layer).at_frame(f)


class Layer extends Node2D:
	var tex: Texture2D
	var at: Vector2
	var move: Vector2  # px a game frame
	var pulse: Dictionary
	var plate: bool
	var _shift := Vector2.ZERO

	func _init(t: Texture2D, l: Dictionary, first: bool) -> void:
		tex = t
		at = Vector2(l.at[0], l.at[1])
		move = Vector2(l.get("scroll", 0.0), l.get("scroll_y", 0.0))
		pulse = l.get("pulse", {})
		plate = first

	func at_frame(f: int) -> void:
		if not pulse.is_empty():
			var wave: float = 0.5 + 0.5 * sin(TAU * (f / float(pulse.period) + float(pulse.phase)))
			modulate.a = float(pulse.min) + (float(pulse.max) - float(pulse.min)) * wave
		if move != Vector2.ZERO:
			_shift = Vector2(fposmod(move.x * f, tex.get_width()), fposmod(move.y * f, tex.get_height()))
			queue_redraw()

	func _draw() -> void:
		if plate:
			var s: Vector2 = SCREEN * OVERSCAN
			draw_texture_rect(tex, Rect2(at - (s - SCREEN) / 2.0, s), false)
			return
		var size: Vector2 = tex.get_size()
		for ox: float in ([0.0, -size.x] if move.x != 0.0 else [0.0]):  # a moving layer wraps: drawn again a tile back
			for oy: float in ([0.0, -size.y] if move.y != 0.0 else [0.0]):
				draw_texture(tex, at + _shift + Vector2(ox, oy))
