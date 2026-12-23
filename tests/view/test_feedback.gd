extends GutTest
## Smash part 6 (view/feedback.gd and its lines in view/effects.gd): a hit's sound in four sizes, the tech's tick and
## dust, the wall jump's, steam from 100 %, the sky twinkle, the crowd's gasp, the dust in the ground's colour, and
## the sound test page.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const SUB := Fighter.SUB
const DUSTS := {"colosseum": "ffffff", "pyramid": "ffffff", "fjord": "e8eef5", "temple": "efe6e0", "castle": "b9b5b0",
	"causeway": "9aa39a", "swamp": "8f9a80"}  # each stage's "dust"; none is white


func _effects() -> Effects:
	var fx := Effects.new()
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	fx.colours = colours
	add_child_autofree(fx)
	return fx


func _sim() -> Sim:
	var sim := Sim.new(2, 1, 3, Tuning.new(), Fixture.moves())
	sim.start_left = 0
	return sim


## `frames` steps of the view on a sim that stands still: the events go with the first.
func _run(fx: Effects, sim: Sim, frames := 1, events: Array[Dictionary] = [], confirmed := FightCamera.OFFLINE) -> void:
	var none: Array[Dictionary] = []
	for k in frames:
		fx.step(events if k == 0 else none, sim.fighters, sim.frame)
		fx.feedback.heard(events if k == 0 else none, sim, confirmed)
		sim.frame += 1


func _kinds(fx: Effects, kind: String) -> Array:
	return fx._fx.filter(func(e: Dictionary) -> bool: return e.kind == kind)


func test_a_hit_sounds_in_four_sizes_by_its_knockback() -> void:
	assert_eq(Effects.hit_sounds(59), [["metal_tick", -16.0, 1.1]], "small: the tick, 6 dB under and higher")
	assert_eq(Effects.hit_sounds(60), [["metal_tick", -10.0, 1.0]], "medium: the tick as it was")
	assert_eq(Effects.hit_sounds(179), [["metal_ring", -5.5, 1.0], ["thump", 0.0, 1.0]], "large: the ring and the thump, as before")
	assert_eq(Effects.hit_sounds(180), [["metal_ring", -3.5, 0.92], ["thump", 2.0, 0.92], ["whiff_heavy", -8.0, 0.92]],
		"extra: 2 dB up, lower, with the heavy swish")
	assert_eq(Effects.hit_sounds(100, PackedStringArray(["sweetspot"])), Effects.hit_sounds(150), "a sweet spot sounds one size up")
	assert_eq(Effects.hit_sounds(300, PackedStringArray(["sweetspot"])), Effects.hit_sounds(300), "and no size is over the biggest")
	var meteor: Array = Effects.hit_sounds(40, PackedStringArray(["meteor"]))
	assert_eq(meteor.map(func(l: Array) -> String: return l[0]), ["metal_tick", "thump"], "a meteor has the thump at any size")
	assert_almost_eq(float(meteor[0][2]), 1.1 * 0.84, 0.0001, "and sounds lower")


func test_a_blow_plays_its_size() -> void:
	var sim := _sim()
	var hit := {"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 50, "kb": 40, "angle": 0, "move": 0, "tags": PackedStringArray()}
	var plays := []
	for kb: int in [40, 150, 200]:
		var fx := _effects()
		hit.kb = kb
		fx.step([hit] as Array[Dictionary], sim.fighters, 5)
		plays.append(fx.plays)
	assert_eq(plays, [3, 4, 5], "swish and blade, then the tick; the ring and the thump; and the heavy swish over a light move")


func test_a_tech_ticks_and_is_no_body_falling() -> void:
	var sim := _sim()
	var fx := _effects()
	var land := {"type": "land", "player": 1, "x": sim.fighters[1].x, "y": sim.fighters[1].y, "state": S.GETUP}
	_run(fx, sim, 1, [land] as Array[Dictionary])
	assert_eq(fx.plays, 1, "lying down from a tumble: the body falls")
	sim.fighters[1].state = S.GETUP
	_run(fx, sim, 2, [land, {"type": "tech", "player": 1, "kind": 0}] as Array[Dictionary])
	assert_eq(fx.plays, 2, "a tech: the tick alone")
	assert_true(fx.feedback.teched.has(1), "while he stands up from it main.gd shows his tech drawing")
	sim.fighters[1].state = S.IDLE
	_run(fx, sim)
	assert_false(fx.feedback.teched.has(1), "up: the usual strips again")
	assert_eq(_kinds(fx, "land_dust").size(), 2, "the floor tech keeps the landing's dust and adds none")
	assert_false(fx.feedback.teched.has(1), "off a wall there is no standing up")
	fx.clear()
	sim.fighters[1].x = sim.stage.floor_left - 10 * SUB
	_run(fx, sim, 1, [{"type": "tech", "player": 1, "kind": 1}] as Array[Dictionary])
	var dust: Array = _kinds(fx, "land_dust")
	assert_eq(dust.size(), 1, "off the wall: the small dust")
	if dust.size() == 1:
		assert_almost_eq(float(dust[0].angle), -PI / 2.0, 0.001, "left of the stage it puffs out to the left")
		assert_gt(int(dust[0].age), 0, "from its soft cells")
	fx.clear()
	_run(fx, sim, 1, [{"type": "tech", "player": 1, "kind": 2}] as Array[Dictionary])
	dust = _kinds(fx, "land_dust")
	assert_eq([dust.size(), fx.plays], [1, 4], "under the stage too, each with its tick")
	if dust.size() == 1:
		assert_eq(dust[0].at.y, float(sim.fighters[1].y) / SUB - Fighter.HEIGHT_PX, "at his head")


func test_a_wall_jump_sounds_and_dusts_the_wall() -> void:
	var sim := _sim()
	var fx := _effects()
	var f: Fighter = sim.fighters[0]
	_run(fx, sim, 1, [{"type": "walljump", "player": 0, "side": -1}] as Array[Dictionary])
	var dust: Array = _kinds(fx, "land_dust")
	assert_eq([fx.plays, dust.size()], [1, 1], "the jump's sound, one puff")
	if dust.size() == 1:
		assert_gt(dust[0].at.x, float(f.x) / SUB, "off the stage's left face the wall is on his right")
		assert_almost_eq(float(dust[0].angle), -PI / 2.0, 0.001, "puffing away from it")


func test_online_a_sound_waits_for_its_frame_and_a_withdrawn_guess_is_silent() -> void:
	var sim := _sim()
	var fx := _effects()
	sim.frame = 100
	_run(fx, sim, 1, [{"type": "tech", "player": 1, "kind": 1, "f": 100, "key": "tech/1/100"}] as Array[Dictionary], 95)
	assert_eq([fx.plays, _kinds(fx, "land_dust").size()], [0, 1], "a guessed tech: its dust shows, its tick waits")
	_run(fx, sim, 2, [] as Array[Dictionary], 99)
	assert_eq(fx.plays, 0, "not confirmed yet")
	_run(fx, sim, 1, [] as Array[Dictionary], 100)
	assert_eq(fx.plays, 0, "confirmed on this tick: the rollback that confirmed it may still take it back")
	_run(fx, sim, 1, [] as Array[Dictionary], 101)
	assert_eq(fx.plays, 1, "then it sounds, once")
	_run(fx, sim, 3, [] as Array[Dictionary], 104)
	assert_eq(fx.plays, 1)
	_run(fx, sim, 1, [{"type": "walljump", "player": 0, "side": 1, "f": 106, "key": "walljump/0/106"}] as Array[Dictionary], 100)
	var guessed := func(e: Dictionary) -> bool: return e.key == "walljump/0/106"
	assert_eq(fx._fx.filter(guessed).size(), 1, "the guessed wall jump's dust")
	fx.withdraw(["walljump/0/106"])
	assert_eq(fx._fx.filter(guessed).size(), 0, "taken back: its young dust goes")
	_run(fx, sim, 4, [] as Array[Dictionary], 110)
	assert_eq(fx.plays, 1, "and it never sounds")


func test_steam_rises_from_a_fighter_at_100_percent() -> void:
	var sim := _sim()
	var fx := _effects()
	sim.fighters[0].percent = 99900
	_run(fx, sim, 48)
	assert_eq(_kinds(fx, "mist_pale").size(), 0, "under 100 %: none")
	sim.fighters[0].percent = 100000
	var seen := 0
	var first := {}
	for k in 48:
		_run(fx, sim)
		var puffs: Array = _kinds(fx, "mist_pale")
		if first.is_empty() and puffs.size() == 1:
			first = puffs[0]
			assert_eq(first.at, Vector2(sim.fighters[0].x, sim.fighters[0].y - Fighter.HEIGHT) / SUB, "at his head")
			assert_almost_eq(first.colour.a * float(fx.sheets.mist_pale.alpha), Feedback.STEAM_ALPHA, 0.001, "thin")
		seen = maxi(seen, puffs.size())
	assert_eq(seen, 1, "one puff every 24 frames, gone in 20: never two")
	assert_false(first.is_empty())
	if not first.is_empty():
		assert_almost_eq(float(first.at.y), float(sim.fighters[0].y - Fighter.HEIGHT) / SUB - 19 * Feedback.STEAM_RISE, 0.01, "it rose 0.3 px a frame")
	sim.fighters[0].percent = 150000
	seen = 0
	for k in 48:
		_run(fx, sim)
		seen = maxi(seen, _kinds(fx, "mist_pale").size())
	assert_eq(seen, 2, "every 12 frames from 150 %")
	assert_eq(fx.plays, 0, "silent")
	assert_true(_kinds(fx, "mist_pale").all(func(e: Dictionary) -> bool: return e.steam == 0), "the other fighter has none")


func test_a_ko_off_the_top_twinkles_in_the_sky_unless_the_blood_sprays() -> void:
	var sim := _sim()
	var fx := _effects()
	var ko := {"type": "ko", "player": 1, "target": 1, "x": 300 * SUB, "y": -80 * SUB, "lives": 1, "line": Sim.Line.TOP, "dx": 0, "dy": -2000, "attacker": -1}
	_run(fx, sim, 1, [ko] as Array[Dictionary])
	assert_eq(_kinds(fx, "ko_edge").size(), 1, "the blood sprays in")
	var bled: int = fx.plays
	for k in 40:
		_run(fx, sim)
		assert_eq(_kinds(fx, "fastfall_glint").size(), 0, "no twinkle in it")
	assert_eq(fx.plays, bled, "and no chime")
	fx.clear()
	fx.sheets.erase("ko_edge")
	_run(fx, sim, 1, [ko] as Array[Dictionary])
	var plays: int = fx.plays
	_run(fx, sim, Feedback.TWINKLE_WAIT - 1)
	assert_eq(_kinds(fx, "fastfall_glint").size(), 0, "not before 20 frames")
	_run(fx, sim, 2)
	var glint: Array = _kinds(fx, "fastfall_glint")
	assert_eq([glint.size(), fx.plays], [1, plays + 1], "one glint, one high chime")
	if glint.size() == 1:
		assert_eq(glint[0].at, Vector2(300, fx.view.position.y + 24), "where he left, 24 px under the top")
		assert_almost_eq(float(glint[0].colour.a), 0.8, 0.001)
	for other: Dictionary in [{"lives": 0}, {"line": Sim.Line.LEFT}, {"line": Sim.Line.BOTTOM}]:
		fx.clear()
		var e: Dictionary = ko.duplicate()
		e.merge(other, true)
		_run(fx, sim, 30, [e] as Array[Dictionary])
		assert_eq(_kinds(fx, "fastfall_glint").size(), 0, "not for %s" % other)


func test_the_crowd_gasps_when_he_lives_at_the_edge() -> void:
	var sim := _sim()
	var fx := _effects()
	var f: Fighter = sim.fighters[1]
	var hit := {"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 0, "kb": 130, "angle": 0}
	var fly := func(near: bool) -> void:
		f.hitlag = 0
		f.stun = 30
		_run(fx, sim, 1, [hit] as Array[Dictionary])
		f.x = sim.stage.blast_left + (30 if near else 60) * SUB
		_run(fx, sim, 3)
		f.x = sim.stage.floor_left + 40 * SUB
		f.stun = 0
		_run(fx, sim, 1)
	fly.call(false)
	var plays: int = fx.plays
	_run(fx, sim, 40)
	assert_eq(fx.plays, plays, "60 px from the line: no gasp")
	fly.call(true)
	plays = fx.plays
	_run(fx, sim, Feedback.GASP_WAIT - 1)
	assert_eq(fx.plays, plays, "not before 20 frames")
	_run(fx, sim, 2)
	assert_eq(fx.plays, plays + 1, "within 40 px and back in control: one gasp")
	fly.call(true)
	plays = fx.plays
	_run(fx, sim, 40)
	assert_eq(fx.plays, plays, "at most one in 600 frames")
	sim.frame += Feedback.GASP_EVERY
	fly.call(true)
	f.lives -= 1  # he fell after all
	plays = fx.plays
	_run(fx, sim, 40)
	assert_eq(fx.plays, plays, "a stock lost in those 20 frames: the KO's crowd, no gasp")
	hit.kb = 100
	fly.call(true)
	plays = fx.plays
	_run(fx, sim, 40)
	assert_eq(fx.plays, plays, "a blow under 120: none")
	hit.merge({"type": "throw", "kb": 130}, true)
	sim.frame += Feedback.GASP_EVERY
	fly.call(true)
	plays = fx.plays
	_run(fx, sim, 40)
	assert_eq(fx.plays, plays + 1, "a throw that launches him as hard: a gasp too")
	assert_true(fx.sound.takes.has("crowd_gasp"), "art/sfx/crowd_gasp_0.wav")


func test_dust_takes_the_grounds_colour() -> void:
	var fx := _effects()
	var tint := Effects.dust_of({"dust": "#8f9a80"})
	assert_eq([tint, Effects.dust_of({}), Effects.dust_of({"dust": 5})], [Color("8f9a80"), Color.WHITE, Color.WHITE], "none or a bad one: white")
	fx.dust_tint = tint
	var events: Array[Dictionary] = [{"type": "land", "player": 0, "x": 0, "y": 0, "state": S.LANDING},
		{"type": "edge_slip", "player": 0, "x": 0, "y": 0, "facing": 1}, {"type": "throw", "attacker": 0, "x": 0, "y": 0, "facing": 1, "kb": 0, "damage": 0},
		{"type": "shield_break", "target": 1, "x": 0, "y": 0}]
	fx.step(events)
	var colours := {}
	for e in fx._fx:
		colours[e.kind] = e.colour
	assert_eq([colours.get("land_dust"), colours.get("edge_slip"), colours.get("dash_dust")], [Color.WHITE, tint, Color.WHITE], "the slip; the ground sheets have their own colours (Effects.GROUNDS)")
	assert_eq(colours.get("shield_break"), Effects.BREAK_TINT, "nothing else")
	for id: String in DUSTS:
		assert_eq(Effects.dust_of(StageView.info(id)).to_html(false), DUSTS[id], "art/stages/%s/stage.json" % id)


func test_the_sound_test_plays_every_piece_and_effect() -> void:
	var page: SoundTest = add_child_autofree(SoundTest.new())
	var texts := PackedStringArray()
	for b: Button in page.find_children("*", "Button", true, false):
		texts.append(b.text)
	assert_gt(SoundTest.pieces().size(), 0, "art/music/adaptive.json's pieces")
	for row: String in ["Calm", "Close", "Last stock"]:
		assert_eq(Array(texts).count(row), SoundTest.pieces().size(), "a %s button a piece" % row)
	for slot: String in Sfx.SLOTS:
		assert_true(texts.has(slot.replace("_", " ")), slot)
	page.play_effect("parry")
	assert_eq(page.last, "parry")
	var id: String = SoundTest.pieces()[0]
	page.play_music(id, "close")
	var m: Music = Music.player()
	assert_eq([m.held, m.piece, m.state, m.intensity], [true, id, "close", 1.0], "the piece is held at the row, its tension up")
	m.hear("menu", null)
	assert_eq(m.state, "close", "the menu's own row waits")
	page.stop()
	m.hear("menu", null)
	assert_eq([m.held, m.state], [false, "menu"], "Esc gives the music back to the screen")
	watch_signals(page)
	page.play_music(id, "last_stock")
	page._leave()
	assert_signal_emitted(page, "back")
	assert_false(m.held, "leaving stops it")
	m.queue_free()  # the next Music.follow() makes its own


func test_the_sound_test_takes_wasd_and_finds_its_buttons_again() -> void:
	var page: SoundTest = add_child_autofree(SoundTest.new())
	await wait_process_frames(3)
	var press := func(code: Key) -> void:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = true
		page._input(e)
	press.call(KEY_D)
	assert_ne(get_viewport().gui_get_focus_owner(), page._first, "D: to the right")
	get_viewport().gui_release_focus()
	press.call(KEY_DOWN)
	assert_eq(get_viewport().gui_get_focus_owner(), page._first, "after a click on the backdrop")


## All that is not inside a list is on the 960 x 540 screen, clear of the hint bar at the foot (y = 506).
func _assert_fits(page: SoundTest, when: String) -> void:
	for c: Control in page.find_children("*", "Control", true, false):
		if c is Menu.HintBar or c.size == Vector2(960, 540) or not c.is_visible_in_tree() or page.find_children("*", "ScrollContainer", true, false).any(
				func(s: Node) -> bool: return s.is_ancestor_of(c)):
			continue
		var r: Rect2 = c.get_global_rect()
		assert_true(r.position.x >= 0.0 and r.position.y >= 0.0 and r.end.x <= 950.0 and r.end.y <= 506.0, "%s, %s: %s" % [when, c, r])


func test_the_sound_test_fits_the_screen_and_its_rows_lead_to_the_effects() -> void:
	var page: SoundTest = add_child_autofree(SoundTest.new())
	await wait_process_frames(3)
	_assert_fits(page, "today's pieces")
	var lists: Array = page.find_children("*", "ScrollContainer", true, false)
	assert_eq(lists.size(), 2, "the music and the effects")
	var starts := {}
	for b: Button in lists[0].find_children("*", "Button", true, false):
		if b.text == "Last stock":
			starts[b.global_position.x] = true
			var next: Control = b.find_valid_focus_neighbor(SIDE_RIGHT)
			assert_true(next != null and lists[1].is_ancestor_of(next), "Right of Last stock: %s" % next)
	assert_eq(starts.size(), 1, "the rows line up")
	for k in 10:
		Menu.add_button(lists[0].get_child(0), "One more piece", page.stop)
	await wait_process_frames(3)
	_assert_fits(page, "ten more pieces")
	var last: Button = lists[0].get_child(0).get_child(-1)
	last.grab_focus()
	await wait_process_frames(3)
	assert_true(lists[0].get_global_rect().encloses(last.get_global_rect()), "the list follows the focus down")
