extends GutTest
## view/hud.gd's drawing, written down instead of painted: what lies over what, and that the key hint keeps to the
## 960 px screen (the full audit's VIEW-5).

## The longest pad line main.gd's _pad_hint() makes with four real pads: wider than the screen at the hint's size 12.
const FOUR_PADS := "Gamepads: P1 Nintendo Switch Pro Controller,  P2 Nintendo Switch Pro Controller,  P3 Nintendo Switch Pro Controller,  P4 Nintendo Switch Pro Controller   (another joins with any button; Start restarts after a win)"


## A HUD that writes its drawing calls down instead of making them.
class Recorder extends Hud:
	var calls: Array = []

	func _arrow(i: int) -> void:
		calls.append(["arrow", i])

	func _meter(i: int) -> void:
		calls.append(["meter", i])

	func _band(_r: Rect2, _alpha := 0.5) -> void:
		pass

	func _text(at: Vector2, s: String, size: int, _colour: Color, _outline := Color.BLACK, _font_: Font = null) -> void:
		calls.append(["text", at, s, size])


func _hud(fighters: int) -> Recorder:
	var hud := Recorder.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(fighters, 1, 3)
	return hud


## With 3 or 4 fighters the meters stand where a fighter falling beside a ledge has his arrow (the bottom edge, view x
## 104 to 280 and 680 to 856 with 4). Each arrow was drawn before its own meter, so the meter covered it.
func test_the_arrows_are_drawn_over_the_meters() -> void:
	var hud := _hud(4)
	hud._paint()
	var order := PackedStringArray()
	for c: Array in hud.calls:
		order.append(c[0])
	assert_eq(" ".join(order), "meter meter meter meter arrow arrow arrow arrow")


## Every line of the key hint ends inside the screen's 10 px margin: the pad line with four long pad names too, smaller
## if it must be. A line that fits keeps the hint's size, 12. The keys and dev keys show only with the F1 overlay
## (debug); without it the pad line stands alone, small, and fits too.
func test_every_hint_line_fits_the_screen() -> void:
	var hud := _hud(4)
	hud.hint = true
	hud.pad_hint = FOUR_PADS
	for debug: bool in [true, false]:
		hud.debug = debug
		for online: bool in [false, true]:
			hud.online = online
			hud.calls.clear()
			hud._paint()
			var lines := 0
			for c: Array in hud.calls:
				if c[0] != "text":
					continue
				lines += 1
				var right: float = c[1].x + hud._font.get_string_size(c[2], HORIZONTAL_ALIGNMENT_LEFT, -1, c[3]).x
				assert_lte(right, Hud.VIEW.x - 10.0, "size %d ends at %.0f px: %s" % [c[3], right, c[2]])
				if c[2] != FOUR_PADS:
					assert_eq(c[3], 12, "it fits at 12: %s" % c[2])
			assert_eq(lines, 3 if debug else 1, "three lines with F1, else the pad line")
