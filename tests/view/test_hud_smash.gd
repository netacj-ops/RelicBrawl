extends GutTest
## What the screen tells besides (smash/PLAN.md part 5; view/hud.gd, view/match_clock.gd, view/tempest.gd, the pause
## panel's Camera row): the lens for a fighter off screen, the stock tally after a KO, the last five seconds counted, the
## cards under other rules (score, HP, team colours, a set's wins, a decider's bands). Written down, not painted.

const SUB := Fighter.SUB
const COLOURS: Array[Color] = [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN]


## A HUD that writes its drawing down, and takes the match's rules from `rules` (the sim may have none yet).
class Recorder extends Hud:
	var calls: Array = []
	var rules := {}
	var scores := PackedInt32Array()

	func rule(key: StringName, otherwise: Variant) -> Variant:
		return rules.get(String(key), otherwise)

	func _paint() -> void:
		calls.clear()  # the canvas may paint more than once
		super()

	func score(i: int) -> int:
		return scores[i] if i < scores.size() else 0

	func _text(at: Vector2, s: String, size: int, _colour: Color, _outline := Color.BLACK, _font: Font = null) -> void:
		calls.append(["text", s, size, at])

	func _edge(at: Vector2, s: String, size: int, _font: Font) -> void:
		calls.append(["edge", s, size, at])

	func _figures(at: Vector2, s: String, big: bool, _colour: Color) -> void:
		calls.append(["text", s, 40 if big else 20, at])

	func _pop(at: Vector2, s: String, size: int, colour: Color, age: int) -> void:
		calls.append(["pop", s, size, age, at, colour.a])

	func _fx(_fx_name: String, _at: Vector2, _age: int, _zoom := 1.0) -> void:
		pass

	func _band(_r: Rect2, _alpha := 0.5) -> void:
		pass

	func _lives(lives: int, _at: Vector2, _colour: Color, _face: Texture2D = null, _lost := -NEVER) -> void:
		calls.append(["lives", lives])

	func _stock(k: int, at: Vector2, colour: Color, _face: Texture2D, _lost := -1.0) -> Vector2:
		calls.append(["stock", k, at, colour, _alpha])
		return at

	func _dot(at: Vector2) -> void:
		calls.append(["dot", at])

	func _ring(at: Vector2, r: float, c: Color, warn := false) -> void:
		calls.append(["ring", at, r, c, warn])

	func of(kind: String) -> Array:
		return calls.filter(func(c: Array) -> bool: return c[0] == kind)

	func texts() -> PackedStringArray:
		return PackedStringArray(of("text").map(func(c: Array) -> String: return c[1]))


func _hud(fighters := 2, lives := 3, time_limit := 0) -> Recorder:
	var hud := Recorder.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(fighters, 1, lives, null, null, PackedStringArray(), "", time_limit)
	hud.colours = COLOURS
	hud.tags = PackedStringArray(["P1", "P2", "P3", "P4"]).slice(0, fighters)
	var s: Stage = hud.sim.stage  # the usual lines, whatever the tuning says today
	s.blast_left = -60 * SUB
	s.blast_right = 540 * SUB
	s.blast_top = -70 * SUB
	s.blast_bottom = 330 * SUB
	for i in fighters:
		_put(hud.sim.fighters[i], Vector2(200 + i * 40, 150))
	hud.tick()
	return hud


## Painted for real, inside the canvas's own draw: the cards draw on it.
func _paint(hud: Recorder) -> void:
	hud.calls.clear()
	hud._canvas.queue_redraw()
	await wait_process_frames(2)


func _put(f: Fighter, feet: Vector2) -> void:
	f.x = int(feet.x * SUB)
	f.y = int(feet.y * SUB)
	f.state = Fighter.State.IDLE


## What main.gd's lens_of hands over: [texture, region, offset, scale, material, modulate].
func _drawing(flip := 1.0) -> Array:
	return [PlaceholderTexture2D.new(), Rect2(192, 0, 192, 160), Vector2(-96, -150), Vector2(flip, 1.0), ShaderMaterial.new(), Color(1, 0.8, 0.8)]


# --- 5.1 the lens ---

func test_off_screen_he_shows_in_a_lens_where_his_arrow_sat() -> void:
	var hud := _hud()
	var drawing: Array = _drawing(-1.0)
	hud.lens_of = func(_i: int) -> Array: return drawing
	assert_true(hud.lens(1).is_empty(), "on screen: no lens")
	_put(hud.sim.fighters[1], Vector2(-10, 150))  # his middle 10 px past the left edge, at world y 130
	var l: Dictionary = hud.lens(1)
	assert_eq(l.at, Vector2(Hud.LENS_IN, 260.0), "at his height, 28 screen px inside the edge")
	assert_almost_eq(float(l.r), lerpf(44.0, 28.0, 10.0 / 60.0), 0.01, "a sixth of the way to the blast line")
	assert_eq(l.colour, COLOURS[1], "his own colour")
	await _paint(hud)
	assert_eq(hud.of("ring"), [["ring", l.at, l.r, COLOURS[1], false]], "a ring, no triangle and no box")
	assert_true(hud.of("text").any(func(c: Array) -> bool: return c[1] == "P2" and c[3].y > l.at.y + l.r), "his tag under it")
	hud._place_lenses()
	var node: Hud.Lens = hud._lenses[1]
	assert_true(node.visible)
	assert_eq(node.clip_children, CanvasItem.CLIP_CHILDREN_ONLY, "cut to a circle: the node draws it and is not seen")
	assert_eq([node.position, node.r], [l.at, float(l.r) - 2.0], "inside the ring")
	assert_eq([node.body.texture, node.body.region_rect, node.body.offset, node.body.material, node.body.modulate], drawing.slice(0, 3) + drawing.slice(4), "his own drawing of this frame, lit and coloured as in the fight")
	assert_eq(node.body.scale, Vector2(-0.5, 0.5), "at half size, facing as he faces")
	assert_false(hud._lenses[0].visible, "nobody else has one")
	hud.lobby = true
	hud._place_lenses()
	assert_false(node.visible, "nor he in the online lobby")
	hud.lobby = false
	_put(hud.sim.fighters[1], Vector2(240, 150))
	hud._place_lenses()
	assert_false(node.visible, "back in view: gone")


func test_the_lens_shrinks_and_warns_toward_the_blast_line() -> void:
	var hud := _hud()
	hud.lens_of = func(_i: int) -> Array: return _drawing()
	_put(hud.sim.fighters[0], Vector2(480 + 44, 150))  # 44 of the 60 px to the right line: under three quarters
	assert_eq(hud.lens(0).colour, COLOURS[0])
	assert_false(hud.lens(0).warn)
	_put(hud.sim.fighters[0], Vector2(480 + 45, 150))  # three quarters
	assert_eq(hud.lens(0).colour, Hud.RED, "the last quarter: the HUD's warning red")
	assert_true(hud.lens(0).warn, "and a thicker ring edged in white: seat 1's own colour is a red")
	await _paint(hud)
	assert_true(hud.of("ring")[0][4])
	hud._place_lenses()
	assert_eq(hud._lenses[0].r, float(hud.lens(0).r) - Hud.RING_WARN, "his drawing inside it")
	_put(hud.sim.fighters[0], Vector2(480 + 60, 150))
	assert_almost_eq(float(hud.lens(0).r), Hud.LENS_R_FAR, 0.01, "smallest at the line")
	assert_eq(hud.lens(0).at.x, Hud.VIEW.x - Hud.LENS_IN)
	_put(hud.sim.fighters[0], Vector2(240, 270 + 20 + 30))  # below: his middle 30 of the 60 px down
	assert_almost_eq(float(hud.lens(0).r), 36.0, 0.01)
	assert_eq(hud.lens(0).at, Vector2(480, Hud.VIEW.y - Hud.LENS_IN))
	hud.sim.stage.blast_bottom = 300 * SUB  # a decider moved the line in: the same place is all the way now
	assert_eq(hud.lens(0).colour, Hud.RED, "the lens follows the moved line")
	assert_almost_eq(float(hud.lens(0).r), Hud.LENS_R_FAR, 0.01)


func test_a_lens_below_the_screen_stands_over_the_cards() -> void:
	var hud := _hud(4)
	hud.lens_of = func(_i: int) -> Array: return _drawing()
	var lifted := 0
	for x: int in range(-50, 540, 10):
		for y: int in [250, 292, 320, 345]:  # beside the screen's foot, and below it
			_put(hud.sim.fighters[2], Vector2(x, y))
			var l: Dictionary = hud.lens(2)
			if l.is_empty():
				continue
			var room := Rect2(l.at.x - l.r, l.at.y - l.r, l.r * 2.0, l.r * 2.0 + Hud.LENS_TAG)
			for k in 4:
				assert_false(room.intersects(hud.card(k)), "at %d, %d: clear of card %d" % [x, y, k])
			lifted += int(l.at.y < Hud.VIEW.y - Hud.LENS_IN and y > 290)
	assert_gt(lifted, 0)
	var two := _hud(2)
	two.lens_of = hud.lens_of
	_put(two.sim.fighters[0], Vector2(240, 320))
	assert_eq(two.lens(0).at.y, Hud.VIEW.y - Hud.LENS_IN, "no card there: at the foot as before")


func test_a_lens_at_the_top_stands_under_the_clock_and_the_corner() -> void:
	var clocked := _hud(2, 3, MatchClock.frames(3))
	var plain := _hud()
	for hud: Recorder in [clocked, plain]:
		hud.lens_of = func(_i: int) -> Array: return _drawing()
		_put(hud.sim.fighters[1], Vector2(240, -10))
	assert_eq([clocked.lens(1).at.y, plain.lens(1).at.y], [Hud.LENS_TOP, Hud.LENS_IN])
	plain.corner = "Replay"
	assert_eq(plain.lens(1).at.y, Hud.LENS_TOP)


func test_the_pause_camera_hides_lenses_arrows_and_the_tally() -> void:
	var hud := _hud()
	hud.lens_of = func(_i: int) -> Array: return _drawing()
	_put(hud.sim.fighters[1], Vector2(-10, 150))
	hud.heard([{"type": "ko", "player": 0, "attacker": 1}] as Array[Dictionary])
	hud.sim.frame += 10
	hud._place_lenses()
	assert_true(hud._lenses[1].visible)
	assert_gt(hud.tally_alpha(), 0.0)
	hud.look = "Move"
	hud._place_lenses()
	assert_false(hud._lenses[1].visible, "the view wanders: who is off it says nothing")
	assert_eq(hud.tally_alpha(), 0.0)
	await _paint(hud)
	assert_eq(hud.of("ring").size() + hud.of("stock").size(), 0)


func test_without_a_drawing_the_arrow_stays() -> void:
	var hud := _hud()
	_put(hud.sim.fighters[1], Vector2(-10, 150))
	assert_true(hud.lens(1).is_empty(), "nobody hands drawings over: as before")
	hud.lens_of = func(_i: int) -> Array: return []  # the paper doll shows
	assert_true(hud.lens(1).is_empty())
	assert_eq(hud.arrow(1).size(), 3)
	hud._place_lenses()
	assert_eq(hud._lenses.size(), 0, "and no node is made")


# --- 5.2 the stock tally ---

func test_a_ko_one_on_one_shows_both_stock_rows() -> void:
	var hud := _hud(2, 3)
	assert_eq(hud.tally_alpha(), 0.0, "nothing before a KO")
	hud.sim.frame = 500
	hud.sim.fighters[1].lives = 2
	hud.heard([{"type": "ko", "player": 1, "attacker": 0}] as Array[Dictionary])
	var seen := {}
	for age: int in [0, 5, 6, 53, 54, 65, 66]:
		hud.sim.frame = 500 + age
		seen[age] = roundi(hud.tally_alpha() * 1000.0)
	assert_eq(seen, {0: 133, 5: 800, 6: 800, 53: 800, 54: 800, 65: 67, 66: 0}, "6 in, 48 held, 12 out, at 0.8")
	hud.sim.frame = 520
	hud.calls.clear()
	hud._tally()
	var stocks: Array = hud.of("stock")
	assert_eq(stocks.size(), 5, "three for seat 1, two for seat 2")
	for c: Array in stocks:
		assert_eq([c[2].y, c[4]], [Hud.TALLY_Y, 0.8], "mid-screen at 96 screen px")
	assert_eq(stocks.filter(func(c: Array) -> bool: return c[2].x < 480.0).size(), 3, "seat 1's left of the dash")
	assert_true(hud.texts().has("-"))
	assert_eq(hud._alpha, 1.0, "the cards after it are not faded")
	hud.sim.frame = 499  # a rollback to before it
	assert_eq(hud.tally_alpha(), 0.0)


func test_no_tally_in_a_crowd_at_the_end_or_in_a_time_match() -> void:
	var ko: Array[Dictionary] = [{"type": "ko", "player": 1, "attacker": 0}]
	var crowd := _hud(3)
	crowd.heard(ko)
	crowd.sim.frame += 10
	assert_eq(crowd.tally_alpha(), 0.0, "three fighters")
	var last := _hud(2, 1)
	last.heard(ko)
	last.sim.fighters[1].lives = 0
	last.sim.fighters[1].state = Fighter.State.OUT
	last.sim.frame += 10
	assert_ne(last.sim.winner(), -1)
	assert_eq(last.tally_alpha(), 0.0, "the KO that ends the match")
	var timed := _hud()
	timed.rules = {"mode": Hud.MODE_TIME}
	timed.heard(ko)
	timed.sim.frame += 10
	assert_eq(timed.tally_alpha(), 0.0, "no stocks to tally")
	timed.rules = {}
	assert_gt(timed.tally_alpha(), 0.0)
	Training.on = true
	assert_eq(timed.tally_alpha(), 0.0, "not in training: the dummy falls all the time")
	Training.on = false
	timed.reset()
	assert_eq(timed.tally_alpha(), 0.0, "a new match starts clean")


# --- 5.3 the last five seconds ---

func test_the_last_five_seconds_are_counted() -> void:
	var limit: int = MatchClock.frames(3)
	var hud := _hud(2, 3, limit)
	var seen := {}
	for left: int in [301, 300, 241, 240, 60, 1, 0]:
		hud.sim.frame = limit - left
		seen[left] = MatchClock.final_count(hud.sim)
	assert_eq(seen, {301: ["", 0], 300: ["5", 0], 241: ["5", 59], 240: ["4", 0], 60: ["1", 0], 1: ["1", 59], 0: ["", 0]})
	assert_eq(MatchClock.final_count(Sim.new(2, 1, 3)), ["", 0], "no clock: nothing")
	hud.sim.frame = limit - 170
	hud.tick()
	assert_eq(hud._final_heard, "3", "ticked once a numeral")
	await _paint(hud)
	var pops: Array = hud.of("pop")
	assert_eq(pops.size(), 1)
	assert_eq(pops[0].slice(1, 4), ["3", 43, 10], "the countdown's numeral at 60 % of its 72")
	assert_lt(pops[0][4].y, Hud.VIEW.y / 3.0, "in the upper third")
	assert_almost_eq(float(pops[0][5]), 0.7, 0.001)
	hud.banner = "Waiting"
	await _paint(hud)
	assert_eq(hud.of("pop").size(), 0, "not over a card")


# --- 5.4 the rules on the cards ---

func test_a_sim_without_rules_reads_as_todays_game() -> void:
	var hud := Hud.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(2, 1, 3)
	hud.colours = COLOURS
	if hud.sim.get(&"rules") == null:  # before the rules are in the sim
		assert_eq(hud.rule(&"mode", 7), 7)
	assert_eq([hud.mode(), hud.hp_left(0), hud.score(0), hud.seat_colour(1), hud.bands()], [0, -1, 0, COLOURS[1], []])


func test_a_time_match_shows_the_signed_score_for_the_stocks() -> void:
	var hud := _hud(3)
	hud.rules = {"mode": Hud.MODE_TIME}
	hud.scores = PackedInt32Array([2, -1, 0])
	await _paint(hud)
	assert_eq(hud.of("lives").size(), 0, "no stock heads")
	for s: String in ["+2", "-1", "0"]:
		assert_true(hud.texts().has(s), s)
	hud.rules = {}
	await _paint(hud)
	assert_eq(hud.of("lives").size(), 3, "stocks as ever")


func test_a_stamina_match_shows_hp_never_under_0() -> void:
	var hud := _hud()
	hud.rules = {"mode": Hud.MODE_STAMINA, "hp": 150}
	hud.sim.fighters[0].percent = 12300  # 12.3 % taken
	hud.sim.fighters[1].percent = 163000
	assert_eq([hud.hp_left(0), hud.hp_left(1)], [138, 0])
	hud.sim.fighters[1].percent = 149950
	assert_eq(hud.hp_left(1), 1, "0 only once it is all gone")
	await _paint(hud)
	var t: PackedStringArray = hud.texts()
	assert_eq(Array(t).count("HP"), 2)
	assert_true(t.has("138") and t.has("1"))
	assert_false(t.has("12") or t.has(".3%"), "no % beside it")


func test_teams_wear_seat_ones_and_seat_twos_colours() -> void:
	var teams := PackedInt32Array([0, 1, 1, 0])
	assert_eq(range(4).map(func(i: int) -> Color: return Tempest.seat_colour(COLOURS, teams, i)), [COLOURS[0], COLOURS[1], COLOURS[1], COLOURS[0]])
	assert_eq(Tempest.seat_colour(COLOURS, PackedInt32Array(), 2), COLOURS[2], "free for all: his own")
	assert_eq(Tempest.seat_colour(COLOURS, PackedInt32Array([0, 7]), 1), COLOURS[1], "a wrong team reads as B")
	var hud := _hud(4)
	hud.rules = {"teams": teams}
	assert_eq(hud.seat_colour(3), COLOURS[0])
	hud.lens_of = func(_i: int) -> Array: return _drawing()
	_put(hud.sim.fighters[2], Vector2(-10, 150))
	assert_eq(hud.lens(2).colour, COLOURS[1], "his lens too")
	assert_eq(hud._won(1), "TEAM B WINS", "as the results say it")


func test_a_cards_name_stands_on_a_dark_edge() -> void:
	var hud := _hud()
	await _paint(hud)
	var edges: Array = hud.of("edge")
	assert_eq(edges.size(), 2, "one under each card's name")
	for e: Array in edges:
		assert_true(hud.calls.has(["text", e[1], e[2], e[3]]), "the same words, size and place as the name: %s" % e[1])
	assert_gt(Hud.NAME_EDGE, 3, "wider than the letters' own")


func test_a_sets_wins_are_dots_under_the_card() -> void:
	var hud := _hud()
	await _paint(hud)
	assert_eq(hud.of("dot").size(), 0, "none at first to 1")
	hud.wins = PackedInt32Array([2, 0])
	await _paint(hud)
	var dots: Array = hud.of("dot")
	assert_eq(dots.size(), 2)
	var card: Rect2 = hud.card(0)
	for d: Array in dots:
		assert_true(d[1].y > card.end.y and d[1].y < Hud.VIEW.y - 2.0 and d[1].x > card.position.x and d[1].x < card.end.x, "under seat 1's card, on the screen")


## The match flow counts a set by team when teams are on: `wins` is [team A's, team B's, 0, 0].
func test_a_sets_wins_with_teams_stand_under_each_of_the_team() -> void:
	var hud := _hud(4)
	hud.rules = {"teams": PackedInt32Array([1, 0, 1, 0])}
	hud.wins = PackedInt32Array([2, 1, 0, 0])
	assert_eq(range(4).map(hud.set_wins), [1, 2, 1, 2], "seats 1 and 3 are team B")
	await _paint(hud)
	assert_eq(hud.of("dot").size(), 6)
	hud.rules = {"teams": PackedInt32Array()}
	assert_eq(range(4).map(hud.set_wins), [2, 1, 0, 0], "free for all: by seat")


func test_a_decider_shades_from_the_edge_to_a_line_that_came_in() -> void:
	var hud := _hud()
	var s: Stage = hud.sim.stage
	s.blast_left = 30 * SUB
	s.blast_top = 40 * SUB
	assert_eq(hud.bands(), [], "any other match: none")
	hud.rules = {"sudden": true}
	assert_eq(hud.bands(), [Rect2(0, 0, 60, 540), Rect2(60, 0, 900, 80)], "left and top; right and bottom are still off screen")
	assert_eq(Hud.BAND_ALPHA, 0.35)


# --- 5.5 the pause panel's Camera row ---

func test_the_pause_panel_has_a_camera_button() -> void:
	var p: PausePanel = add_child_autofree(PausePanel.new(0, [0, 1]))  # with both players' controls cards
	watch_signals(p)
	var rows: Array = p.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Camera")
	assert_eq(rows.size(), 1)
	rows[0].pressed.emit()
	assert_signal_emitted(p, "camera")
	await wait_physics_frames(2)
	Training.add_rows(p, Bot.Mode.STAND, func(_m: int) -> void: pass)
	assert_eq(p.lines.map(func(b: Button) -> String: return b.text), ["Resume", "Training options", "Restart", "Change fighters", "Camera",
		"Controls", "Moves", "Menu", "Music", "Effects", "Full screen (F11)"])
	assert_lt(p.rect_of(p.lines.size() - 1).end.y, Hud.VIEW.y - Hud.METER.y - 8.0, "training's row too: over the damage cards")


# --- with the sim's own rules (part 2 of the plan) ---

## The displays against the real MatchRules and Sim.score, not the stand-ins above. Read by name: before part 2 is
## joined there is neither the class nor the argument, and this file must still load.
func test_the_displays_read_the_sims_own_rules() -> void:
	if not ResourceLoader.exists("res://core/match_rules.gd"):
		pending("core/match_rules.gd is not joined yet")
		return
	var made := func(fighters: int, rules: Dictionary) -> Hud:
		var hud: Hud = add_child_autofree(Hud.new())
		hud.sim = (Sim as GDScript).callv("new", [fighters, 1, 3, null, null, PackedStringArray(), "", 0, load("res://core/match_rules.gd").from_dict(rules)])
		hud.colours = COLOURS
		hud.tick()
		return hud
	var timed: Hud = made.call(3, {"mode": Hud.MODE_TIME})
	timed.sim.get("score")[1] = -2
	assert_eq([timed.mode(), timed.score(0), timed.score(1), timed.hp_left(0)], [Hud.MODE_TIME, 0, -2, -1])
	var stamina: Hud = made.call(2, {"mode": Hud.MODE_STAMINA, "hp": 200})
	stamina.sim.fighters[1].percent = 12300
	assert_eq([stamina.hp_left(0), stamina.hp_left(1)], [200, 188])
	var teams: Hud = made.call(4, {"teams": [1, 0, 1, 0]})
	teams.wins = PackedInt32Array([1, 0, 0, 0])
	assert_eq(range(4).map(teams.seat_colour), [COLOURS[1], COLOURS[0], COLOURS[1], COLOURS[0]])
	assert_eq(range(4).map(teams.set_wins), [0, 1, 0, 1])
	var decider: Hud = made.call(2, {"mode": Hud.MODE_TIME, "sudden": true})
	assert_eq(decider.mode(), 0, "a decider of a time match is played for the stock")
	assert_eq(decider.bands(), [], "its lines start off the screen")
	for n in 3000:
		decider.sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	assert_gt(decider.bands().size(), 0, "and come in")
	for hud: Hud in [timed, stamina, teams, decider]:
		hud._canvas.queue_redraw()
	await wait_process_frames(2)
	assert_engine_error_count(0)


## The kill lines went out on every map, the view only on those painted that far: whoever is off the picture and still
## alive has his lens, on every map, at any distance, on all four sides.
func test_nobody_is_lost_between_the_picture_and_the_kill_lines() -> void:
	var drawing: Array = _drawing()
	for id: String in StageView.IDS:
		var hud := _hud()
		hud.sim = Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray(), id)
		hud.lens_of = func(_i: int) -> Array: return drawing
		var cam := FightCamera.new()
		cam.span = StageView.span(id)
		var st: Stage = hud.sim.stage
		var lines := Rect2(Vector2(st.blast_left, st.blast_top) / SUB, Vector2(st.blast_right - st.blast_left, st.blast_bottom - st.blast_top) / SUB)
		_put(hud.sim.fighters[0], Vector2(240, 150))
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			for far in range(0, 480, 20):
				var feet := Vector2(240, 150) + way * far
				if not lines.has_point(feet):
					break
				_put(hud.sim.fighters[1], feet)
				cam.reset(hud.sim)
				hud.world = cam.transform()
				var at_mid := feet - Vector2(0, Fighter.HEIGHT_PX / 2.0)
				if not cam.view.has_point(at_mid):
					assert_false(hud.lens(1).is_empty(), "%s: no lens at %s" % [id, feet])
