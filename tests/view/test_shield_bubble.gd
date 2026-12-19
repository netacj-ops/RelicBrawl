extends GutTest
## The shield bubble (art/shaders/shield_bubble.gdshader; the owner: "also the bubble shield looks bad", then "Yes, wire it"):
## shown only while shielding, sized and placed by Fighter.shield_circle(), darker as the shield weakens; its shimmer
## and its hit ripple run on sim frames.

const S := Fighter.State


func test_the_bubble_follows_the_shield() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game.count = 2
	game._restart()
	var f: Fighter = game.sim.fighters[0]
	game._draw_over()
	assert_false(game.bubbles[0].visible, "standing: no bubble")
	f.state = S.SHIELD
	f.shield_hp = game.sim.tuning.shield_max / 2
	game.sim.frame += 6
	game._draw_over()
	var b: ColorRect = game.bubbles[0]
	var c: Vector3i = f.shield_circle()
	var sub := float(Fighter.SUB)
	assert_true(f.shielding() and b.visible, "shielding: his bubble")
	assert_almost_eq(b.position + b.size / 2.0, Vector2(c.x, c.y) / sub, Vector2(0.01, 0.01), "centred on the shield")
	assert_almost_eq(b.size.x * game.VIEW_SCALE, roundf(4.0 * c.z / sub + 2.0), 0.01, "as wide as the shield")
	assert_almost_eq(float((b.material as ShaderMaterial).get_shader_parameter("health")), 0.5, 0.001, "half strength")
	assert_false(game.bubbles[1].visible or game.bubbles[2].visible, "nobody else's")
	f.state = S.OUT
	game._draw_over()
	assert_false(b.visible, "out: none")


func _game() -> Node2D:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game.count = 2
	game._restart()
	return game


## One frame of the view: the effects' step, then the bubbles. The sim itself stands still.
func _tick(game: Node2D, events: Array[Dictionary] = []) -> void:
	game.sim.frame += 1
	game.effects.step(events, game.sim.fighters, game.sim.frame)
	game._draw_over()


func _hit(f: Fighter, key: Variant = null, late := {}) -> Array[Dictionary]:
	var c: Vector3i = f.shield_circle()
	var e := {"type": "shield_hit", "attacker": 1, "target": 0, "x": c.x + c.z, "y": c.y, "damage": 5, "hitlag": 4, "key": key}
	var events: Array[Dictionary] = [e.merged(late)]
	return events


func _ask(game: Node2D, what: String) -> int:
	return int((game.bubbles[0].material as ShaderMaterial).get_shader_parameter(what))


## The owner: "also the sheild bubble should be animated". It opens over 5 frames, a little past its size, closes in 4, and a broken one just goes.
func test_the_bubble_opens_and_closes() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	_tick(game)
	f.state = S.SHIELD
	var full: float = roundf(4.0 * f.shield_circle().z / float(Fighter.SUB) + 2.0)
	var wide: Array[float] = []
	for k in 6:
		_tick(game)
		wide.append(game.bubbles[0].size.x * game.VIEW_SCALE)
	assert_lt(wide[0], full * 0.4, "small at first")
	assert_gt(wide[3], full, "a little past its size")
	assert_almost_eq(wide[5], full, 0.01, "then as wide as the shield")
	f.state = S.SHIELD_DROP
	for k in 4:
		f.shield_hp = game.sim.tuning.shield_max
		_tick(game)
		assert_true(game.bubbles[0].visible and game.bubbles[0].size.x * game.VIEW_SCALE < full, "closing, never growing")
	_tick(game)
	assert_false(game.bubbles[0].visible, "gone")
	f.state = S.SHIELD
	_tick(game)
	f.state = S.SHIELD_BREAK
	_tick(game)
	assert_false(game.bubbles[0].visible, "broken: no closing")


## A hit ripples for 8 drawings of 2 frames from the side it landed, on the bubble that was hit and no other.
func test_a_hit_ripples_from_its_side_for_8_drawings() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	_tick(game)
	f.state = S.SHIELD
	game.sim.fighters[1].state = S.SHIELD
	_tick(game)
	assert_eq([_ask(game, "age"), _ask(game, "hit_age")], [0, -1], "just up: the half-dithered drawing, no ripple")
	var shown: Array[int] = []
	var events := _hit(f)
	for k in 16:
		_tick(game, events)
		events = []
		shown.append(_ask(game, "hit_age"))
	assert_eq(shown, [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7] as Array[int], "its 8 drawings")
	assert_gt(_ask(game, "age"), 0, "and the bubble is whole")
	var m := game.bubbles[0].material as ShaderMaterial
	assert_almost_eq(m.get_shader_parameter("hit_dir") as Vector2, Vector2.RIGHT, Vector2(0.01, 0.01), "from the side it was hit")
	assert_eq(int((game.bubbles[1].material as ShaderMaterial).get_shader_parameter("hit_age")), -1, "the other bubble is still")


## A pause (no step), his hitlag and the finish hold stop the shimmer; the ripple rests on its third drawing.
func test_a_freeze_holds_the_shimmer_and_the_ripple() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f.state = S.SHIELD_STUN
	f.hitlag = 20
	_tick(game, _hit(f))
	var tick := _ask(game, "tick")
	for k in 12:
		_tick(game)
	assert_eq([_ask(game, "tick"), _ask(game, "hit_age")], [tick, 2], "his hitlag")
	f.hitlag = 0
	game.effects.finish_hold = 5
	_tick(game)
	assert_eq([_ask(game, "tick"), _ask(game, "hit_age")], [tick, 2], "the finish hold")
	game.effects.finish_hold = 0
	game._draw_over()
	assert_eq([_ask(game, "tick"), _ask(game, "hit_age")], [tick, 2], "drawn again without a step, as in a pause")
	for k in 4:
		_tick(game)
	assert_eq([_ask(game, "tick"), _ask(game, "hit_age")], [tick + 2, 4], "then both go on")


## Online a hit can come late or be taken back; and a bubble that went down takes its ripple with it.
func test_a_late_a_withdrawn_and_a_dropped_hit() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f.state = S.SHIELD
	_tick(game, _hit(f, "k", {"f": game.sim.frame - 4}))
	assert_eq(_ask(game, "hit_age"), 2, "4 frames late: where it would be by now")
	game.effects.withdraw(["other"])
	game._draw_over()
	assert_eq(_ask(game, "hit_age"), 2, "another hit's key: it stays")
	game.effects.withdraw(["k"])
	game._draw_over()
	assert_eq(_ask(game, "hit_age"), -1, "taken back: no ripple")
	_tick(game, _hit(f))
	f.state = S.SPOT_DODGE
	_tick(game)
	assert_true(game.bubbles[0].visible, "dodged out: it closes")
	for k in 4:
		_tick(game)
	assert_false(game.bubbles[0].visible, "and is gone after 4 frames")
	f.state = S.SHIELD
	_tick(game)
	assert_eq([_ask(game, "age"), _ask(game, "hit_age")], [0, -1], "up again: a new bubble without the old ripple")
	game._restart()
	game.sim.fighters[0].state = S.SHIELD
	_tick(game)
	assert_eq([_ask(game, "age"), _ask(game, "tick")], [0, 0], "a rematch starts its clocks again")


## The shader counts cells itself: its sheets must stay the size it was written for (tools/art/fx/shield_fx.py).
func test_the_sheets_fit_the_shader() -> void:
	var sheets := Effects.load_sheets(Effects.FX_DIR)
	var code: String = (load("res://art/shaders/shield_bubble.gdshader") as Shader).code
	for s: Array in [["shield_twinkle", "t < %d &&", "t * %d + q.x", "q.y < %d"], ["shield_ripple", "hit_age < %d &&", "hit_age * %d + t.x", "t.y < %d"]]:
		var e: Dictionary = sheets[s[0]]
		assert_eq(e.tex.get_size(), Vector2(e.cell.x * e.frames, e.cell.y), s[0] + ": the file")
		for k in 3:
			assert_string_contains(code, s[k + 1] % [e.frames, e.cell.x, e.cell.y][k])
	assert_false(code.contains("TIME"), "no engine clock in the bubble")
