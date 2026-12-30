extends GutTest
## The specials' base (core/fighter_special.gd, the "specials" list of core/moves.gd; research [07] 1.11), on plain test
## moves that no fighter has: until a fighter's own moves file lists specials, the Special and Taunt buttons do nothing.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const Lib := preload("res://tests/core/fuzz_lib.gd")
const Bot := preload("res://view/bot.gd")
const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const NSP := 16
const SSP := 17
const USP := 18
const DSP := 19

const SPECIALS := {
	"nspecial": {"kind": "special", "len": 30, "iasa": 28, "hold": {"at": 5, "max": 60}, "next": "again", "next_from": 14,
		"next_from_whiff": 20, "drift": 50, "hitboxes": [
		{"id": 0, "from": 10, "to": 12, "x": 16, "y": -20, "r": 10, "damage": 50, "angle": 45, "bkb": 20, "kbg": 20, "hitlag": 100, "flip": "F", "tags": []}]},
	"again": {"kind": "special", "len": 20, "iasa": 20, "hitboxes": []},
	"sspecial": {"kind": "special", "len": 30, "iasa": 30, "movement": [{"from": 4, "to": 12, "vx": 1200}], "hitboxes": []},
	"uspecial": {"kind": "special", "len": 34, "iasa": 34, "helpless": true, "air_once": true, "landing_lag": 24, "ledge_from": 12,
		"aim_frame": 4, "rehit": [10, 15, 20], "movement": [{"from": 5, "to": 24, "vx": 100, "vy": -900, "aim": "straight"},
		{"from": 5, "to": 24, "vx": 0, "vy": -1200, "aim": "up"}, {"from": 5, "to": 24, "vx": 900, "vy": -300, "aim": "down"}], "hitboxes": [
		{"id": 0, "from": 6, "to": 24, "x": 0, "y": -24, "r": 26, "damage": 10, "angle": 90, "bkb": 0, "kbg": 0, "hitlag": 50, "flip": "F", "tags": []}]},
	"dspecial": {"kind": "special", "len": 40, "iasa": 40, "no_body": {"from": 0, "to": 30}, "low": {"from": 5, "to": 20},
		"safe": {"from": 8, "to": 15}, "movement": [{"from": 4, "to": 20, "vx": 500}], "hitboxes": []},
}


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _moves(change := Callable()) -> Moves:
	var d: Dictionary = Fixture.DATA.duplicate(true)
	d["specials"] = SPECIALS.duplicate(true)
	d["taunt"] = 40
	if change.is_valid():
		change.call(d)
	return Moves.from_dict(d)


## Player 1 at `px` on the ground, player 2 at `other`, both facing right.
func _sim(px := 240, other := 340, moves: Moves = null) -> Sim:
	var m: Moves = moves if moves != null else _moves()
	assert_eq(m.errors, PackedStringArray())
	var sim := Sim.new(2, 1, 99, Tuning.new(), m)
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = [px, other][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1
	return sim


func _step(sim: Sim, input: int, frames := 1, other := N) -> void:
	for k in frames:
		sim.step(PackedInt32Array([input, other]))


func _air(sim: Sim, up_px: int) -> Fighter:
	var f: Fighter = sim.fighters[0]
	f.y -= up_px * SUB
	f.ground = -1
	f.state = S.AIR
	return f


func test_the_four_presses_on_the_ground_and_in_the_air() -> void:
	for c: Array in [[0, 0, NSP, 1], [127, 0, SSP, 1], [-127, 0, SSP, -1], [0, -127, USP, 1], [0, 127, DSP, 1], [70, 0, NSP, 1],
			[-70, 0, NSP, -1], [90, -80, SSP, 1], [80, -90, USP, 1], [-80, 90, DSP, -1]]:
		for high: int in [0, 60]:
			var sim := _sim()
			var f: Fighter = _air(sim, high) if high > 0 else sim.fighters[0]
			_step(sim, _in(SP, c[0], c[1]))
			assert_eq([f.state, f.move, f.facing], [S.SPECIAL, c[2], c[3]], "stick %d, %d, %d px up" % [c[0], c[1], high])


func test_the_special_stick() -> void:
	for c: Array in [[InputFrame.C_UP, USP, 1], [InputFrame.C_DOWN, DSP, 1], [InputFrame.C_LEFT, SSP, -1], [InputFrame.C_RIGHT, SSP, 1]]:
		var sim := _sim()
		_step(sim, _in(SP) | (c[0] << 24))
		assert_eq([sim.fighters[0].move, sim.fighters[0].facing], [c[1], c[2]])


func test_without_specials_the_buttons_do_nothing() -> void:
	for buttons: int in [SP, InputFrame.TAUNT]:
		var with := Sim.new(2, 1, 99, Tuning.new(), Fixture.moves())
		with.start_left = 0
		var bare := Sim.new(2, 1, 99, Tuning.new(), Fixture.moves())
		bare.start_left = 0
		for t in 200:
			var on: int = buttons if t % 20 < 10 else 0
			_step(with, _in(on, 127 if t % 60 < 30 else -100, -127 if t % 45 == 0 else 0))
			_step(bare, _in(0, 127 if t % 60 < 30 else -100, -127 if t % 45 == 0 else 0))
			var a: Fighter = with.fighters[0]
			var b: Fighter = bare.fighters[0]
			assert_eq([a.x, a.y, a.state, a.state_frame, a.vx], [b.x, b.y, b.state, b.state_frame, b.vx])


## A missing special of a fighter who has others.
func test_a_special_he_does_not_have() -> void:
	var sim := _sim(240, 340, _moves(func(d: Dictionary) -> void: d.specials.erase("sspecial")))
	_step(sim, _in(SP, 127))
	assert_ne(sim.fighters[0].state, S.SPECIAL)


func test_out_of_a_shield_only_the_up_special() -> void:
	for wait: int in [0, 1, 2]:  # Special with the stick, or the stick a little late
		var sim := _sim()
		_step(sim, _in(InputFrame.SHIELD), 10)
		if wait > 0:
			_step(sim, _in(InputFrame.SHIELD | SP), wait)
		_step(sim, _in(InputFrame.SHIELD | SP, 0, -127))
		assert_eq(sim.fighters[0].move, USP, "%d late" % wait)
	var sim2 := _sim()
	_step(sim2, _in(InputFrame.SHIELD), 10)
	_step(sim2, _in(InputFrame.SHIELD | SP, 0, 0), 10)
	_step(sim2, _in(InputFrame.SHIELD | SP, 0, -127), 20)
	assert_eq(sim2.fighters[0].state, S.SHIELD, "held first it is the lock: the stick only tilts the shield")
	_step(sim2, _in(InputFrame.SHIELD | SP, 127, 0), 10)
	assert_eq(sim2.fighters[0].state, S.SHIELD)


func test_out_of_a_jumpsquat_a_dash_and_a_run() -> void:
	var sim := _sim()
	_step(sim, _in(InputFrame.JUMP))
	_step(sim, _in(InputFrame.JUMP | SP, 0, -127))
	assert_eq(sim.fighters[0].move, USP, "the jumpsquat")
	for c: Array in [[3, 127, 0, SSP], [3, 0, -127, USP], [3, 0, 127, -1], [25, 0, 127, DSP], [25, 127, 0, SSP], [25, 40, 0, NSP]]:
		sim = _sim(140)
		_step(sim, _in(0, 127), c[0])
		assert_true(sim.fighters[0].state in [S.DASH, S.RUN])
		_step(sim, _in(SP, c[1], c[2]))
		assert_eq(sim.fighters[0].move, c[3], "%s" % [c])


func test_the_reverse_turns_him_and_his_speed() -> void:
	for late: int in [1, 4, 6]:
		var sim := _sim()
		var f: Fighter = _air(sim, 80)
		f.vx = 400
		_step(sim, _in(SP), late)
		var was: int = f.vx
		_step(sim, _in(SP, -127))
		assert_eq([f.facing, signi(f.vx)], [-1, -1] if late <= 4 else [1, 1], "%d frames in, from %d" % [late, was])


## A special that is another move in the air turns there too; the move that a second press goes on to does not.
func test_the_reverse_of_a_special_that_is_another_in_the_air() -> void:
	var m := _moves(func(d: Dictionary) -> void:
		d.specials.dspecial["air"] = "drop"
		d.specials["drop"] = {"kind": "special", "len": 40, "iasa": 40, "drift": 50, "next": "again", "next_from": 2, "next_from_whiff": 2, "hitboxes": []})
	for late: int in [1, 4, 6]:
		var sim := _sim(240, 340, m)
		var f: Fighter = _air(sim, 80)
		f.vx = 400
		_step(sim, _in(SP, 0, 127))
		_step(sim, N, late - 1)
		_step(sim, _in(0, -127))
		assert_eq([f._now().name, f.facing, signi(f.vx)], ["drop", -1, -1] if late <= 4 else ["drop", 1, 1], "%d frames in" % late)
	var sim := _sim(240, 340, m)
	var f: Fighter = _air(sim, 80)
	_step(sim, _in(SP, 0, 127))
	_step(sim, N, 4)
	_step(sim, _in(SP))
	_step(sim, _in(0, -127), 3)
	assert_eq([f._now().name, f.facing], ["again", 1])


func test_every_fighters_air_specials_can_be_reversed() -> void:
	for c: Array in [["huscarl", 127, 0, "airleap"], ["monk", 0, 127, "dive"], ["knight", 0, 127, "plunge"], ["shinobi", 0, 0, "nspecial_air"],
			["shinobi", 127, 0, "throw_air"], ["shinobi", 0, 127, "toss_air"], ["shinobi", 0, -127, "uspecial_air"]]:
		var sim := Sim.new(2, 1, 99, Tuning.new(), null, PackedStringArray([c[0], "gladiator"]))
		sim.start_left = 0
		var f: Fighter = sim.fighters[0]
		f.spawn(0, 0)
		f.x = 240 * SUB
		f.y = sim.stage.floor_y - 120 * SUB
		f.ground = -1
		f.state = S.AIR
		f.facing = 1
		_step(sim, _in(SP, c[1], c[2]))
		_step(sim, N, 2)
		assert_eq([f._now().name, f.facing], [c[3], 1])
		_step(sim, _in(0, -127))
		assert_eq([f._now().name, f.facing], [c[3], -1])
		var from: int = f.x
		_step(sim, N, 10)
		if c[3] in ["airleap", "dive"]:
			assert_lt(f.x, from, "%s goes the new way" % c[3])


func test_holding_and_letting_go() -> void:
	for held: int in [1, 30, 100]:
		var sim := _sim()
		var f: Fighter = sim.fighters[0]
		var ended := 0
		for t in range(1, 200):
			_step(sim, _in(SP) if t <= held else N)
			if f.state != S.SPECIAL:
				ended = t
				break
		assert_eq(ended, 31 + {1: 0, 30: 24, 100: 60}[held], "held %d: it waits on frame 5 while held, 60 frames at most" % held)


func test_a_second_press_goes_on() -> void:
	var sim := _sim()
	_step(sim, _in(SP))
	_step(sim, N, 14)
	assert_eq(sim.fighters[0].move, NSP)
	_step(sim, _in(SP))
	_step(sim, N, 7)
	assert_eq([sim.fighters[0].state, sim.fighters[0]._moves.names[sim.fighters[0].move]], [S.SPECIAL, "again"])


func test_the_path_rises_and_mirrors() -> void:
	for aim: Array in [[0, Moves.Aim.STRAIGHT, 100, -900], [-127, Moves.Aim.UP, 0, -1200], [127, Moves.Aim.DOWN, 900, -300]]:
		for way: int in [1, -1]:
			for high: int in [0, 60]:
				var sim := _sim()
				var f: Fighter = _air(sim, high) if high > 0 else sim.fighters[0]
				f.facing = way
				_step(sim, _in(SP, 0, -127))
				_step(sim, _in(0, 0, aim[0]), 4)
				assert_eq(f.aim, aim[1])
				_step(sim, N)
				var x: int = f.x
				var y: int = f.y
				_step(sim, N, 10)
				assert_eq([(f.x - x) * way, f.y - y, f.ground], [aim[2] * 10, aim[3] * 10, -1], "%s way %d from %d" % [aim, way, high])


func test_helpless_until_he_lands() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, -127))
	_step(sim, N, 34)
	assert_eq([f.state, f.ground], [S.HELPLESS, -1])
	var jumps: int = f.jumps_left
	for buttons: int in [InputFrame.JUMP, InputFrame.ATTACK, InputFrame.SHIELD, InputFrame.GRAB]:
		_step(sim, _in(buttons, 60))
		assert_eq([f.state, f.jumps_left], [S.HELPLESS, jumps], "nothing but drift")
	assert_ne(f.air_used, 0)
	while f.state == S.HELPLESS:
		_step(sim, N)
	assert_eq([f.state, f.land_lag, f.air_used], [S.LANDING, 24, 0])
	_step(sim, N, 23)
	assert_eq(f.state, S.LANDING)
	_step(sim, N)
	assert_eq(f.state, S.IDLE)


func test_once_until_he_lands_takes_a_ledge_or_is_hit() -> void:
	var free := _moves(func(d: Dictionary) -> void: d.specials.uspecial.helpless = false)
	var sim := _sim(240, 340, free)
	var f: Fighter = _air(sim, 100)
	_step(sim, _in(SP, 0, -127))
	_step(sim, N, 34)
	assert_eq(f.state, S.AIR)
	_step(sim, _in(SP, 0, -127))
	assert_eq(f.state, S.AIR, "spent")
	_step(sim, N, 12)
	_step(sim, _in(SP))
	assert_eq(f.move, NSP, "another one is not")
	f.take_hit(20000, 9000, 2, 1, 5)
	assert_eq(f.air_used, 0, "a hit gives it back")


func test_the_ledge_catches_him_from_ledge_from() -> void:
	for way: int in [1, -1]:
		var sim := _sim()
		var f: Fighter = sim.fighters[0]
		f.x = sim.stage.surface_end(0, way) + 16 * SUB * way
		f.y = sim.stage.floor_y + 90 * SUB
		f.ground = -1
		f.state = S.AIR
		f.facing = -way
		_step(sim, _in(SP, 0, -127))
		var at := -1
		for t in 40:
			_step(sim, N)
			if f.state == S.LEDGE_HANG:
				at = t
				break
		assert_gt(at, 8, "way %d: on the way up" % way)
		assert_eq(f.air_used, 0)


func test_repeat_hits() -> void:
	var sim := _sim(240, 256)
	_step(sim, _in(SP, 0, -127))
	var hits := 0
	for t in 80:
		_step(sim, N)
		sim.fighters[1].x = sim.fighters[0].x + 10 * SUB
		sim.fighters[1].y = sim.fighters[0].y
		for e in sim.events:
			hits += 1 if e.type == "hit" else 0
	assert_eq(hits, 4, "one, then one on each rehit frame")


func test_a_box_for_one_aim_only() -> void:
	var m := _moves(func(d: Dictionary) -> void:
		d.moves.fair["aim_frame"] = 5
		d.moves.fair.hitboxes[0]["aim"] = "up"
		d.moves.fair.hitboxes[1]["aim"] = "down")
	for c: Array in [[-60, 1, 0], [0, 0, -1], [60, 1, 1]]:
		var sim := _sim(240, 340, m)
		var f: Fighter = _air(sim, 90)
		_step(sim, _in(InputFrame.ATTACK, 127))
		_step(sim, _in(0, 40, c[0]), 8)
		var out: Array = sim.hitboxes(0)
		assert_eq(out.size(), c[1], "stick %d" % c[0])
		if c[1] == 1:
			assert_eq(out[0][5], c[2])
		assert_eq(Moves.NAMES[f.move], "fair")


func test_the_body_switches() -> void:
	var sim := _sim(240, 262)
	var f: Fighter = sim.fighters[0]
	var stand: int = f.hurtboxes()[2][3]
	_step(sim, _in(SP, 0, 127))
	var low := false
	var safe := 0
	for t in 38:
		_step(sim, N)
		low = low or f.hurtboxes()[2][3] > stand
		safe += 1 if f.intangible() else 0
	assert_gt(f.x, sim.fighters[1].x, "through him")
	assert_true(low)
	assert_eq(safe, 8)
	_step(sim, N, 40)
	assert_true(absi(f.x - sim.fighters[1].x) >= 16 * SUB - 2, "and apart after it")


func test_a_special_without_landing_lag_goes_on_when_he_lands() -> void:
	var sim := _sim()
	var f: Fighter = _air(sim, 3)
	_step(sim, _in(SP))
	_step(sim, N, 12)
	assert_eq([f.state, f.ground], [S.SPECIAL, 0])


func test_the_taunt() -> void:
	var sim := _sim()
	_step(sim, _in(InputFrame.TAUNT))
	assert_eq(sim.fighters[0].state, S.TAUNT)
	_step(sim, _in(InputFrame.JUMP, 127), 39)
	assert_eq(sim.fighters[0].state, S.TAUNT, "to its end")
	_step(sim, N)
	assert_ne(sim.fighters[0].state, S.TAUNT)


## Random presses of everything: every special ends, a rolled-back step ends the same, helpless always ends.
func test_specials_roll_back_and_end() -> void:
	var m := _moves()
	var a := _sim(200, 260, m)
	var b := _sim(200, 260, m)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen := {}
	var held: Array[int] = [N, N]
	var longest := 0
	for t in 3000:
		for p in 2:
			if rng.randi_range(0, 4) == 0:
				held[p] = _in([0, SP, SP, InputFrame.JUMP, InputFrame.ATTACK, InputFrame.SHIELD, InputFrame.TAUNT][rng.randi_range(0, 6)],
					[0, 127, -127, 60][rng.randi_range(0, 3)], [0, -127, 127, 0][rng.randi_range(0, 3)])
		var s := b.save_state()
		_step(b, _in(SP, 0, -127), 3, held[0])
		b.load_state(s)
		_step(a, held[0], 1, held[1])
		_step(b, held[0], 1, held[1])
		if a.checksum() != b.checksum():
			fail_test("frame %d differs" % t)
			return
		for f: Fighter in a.fighters:
			seen[f.state] = true
			longest = maxi(longest, f.state_frame if f.state in [S.SPECIAL, S.HELPLESS] else 0)
			if f.attacking():
				seen["m%d" % f.move] = true
	for key: Variant in [S.SPECIAL, S.HELPLESS, S.TAUNT, "m16", "m17", "m18", "m19", "m20"]:
		assert_true(seen.has(key), "%s came up" % key)
	assert_lt(longest, 400)


func test_the_loader_names_every_mistake() -> void:
	for c: Array in [
		["ftilt, movement 1: only a special has a \"vy\".", func(d: Dictionary) -> void: d.moves.ftilt["movement"] = [{"from": 1, "to": 2, "vx": 0, "vy": 5}]],
		["uspecial: \"landing_lag\"", func(d: Dictionary) -> void: d.specials.uspecial.landing_lag = 0],
		["uspecial: a helpless fall needs a \"landing_lag\".", func(d: Dictionary) -> void: d.specials.uspecial.erase("landing_lag")],
		["nspecial: \"next\" is \"nothing\", which is not a move.", func(d: Dictionary) -> void: d.specials.nspecial.next = "nothing"],
		["nspecial: \"next\" must be another special.", func(d: Dictionary) -> void: d.specials.nspecial.next = "jab1"],
		["sspecial: \"kind\" must be \"special\".", func(d: Dictionary) -> void: d.specials.sspecial.kind = "tilt"],
		["uspecial: a movement entry has an \"aim\", but the move has no \"aim_frame\".", func(d: Dictionary) -> void: d.specials.uspecial.erase("aim_frame")],
		["dspecial, movement 1: \"aim\" must be one of straight, up, down.", func(d: Dictionary) -> void: d.specials.dspecial.movement[0]["aim"] = "left"],
		["\"jab1\" in \"specials\" is the name of an attack.", func(d: Dictionary) -> void: d.specials["jab1"] = {}],
		["There are 59 moves", func(d: Dictionary) -> void:
			for i in 38:
				d.specials["more%d" % i] = d.specials.again]]:
		var errors: PackedStringArray = _moves(c[1]).errors
		assert_true("\n".join(errors).contains(c[0]), "%s: %s" % [c[0], errors])


## The CPU gets home with it: out of jumps and past an air dodge's reach, on both sides.
func test_the_cpu_uses_the_up_special_to_get_home() -> void:
	for way: int in [-1, 1]:
		for c: Array in [[70, 30], [60, 40], [30, 60]]:
			var home := {}
			for with: bool in [true, false]:
				var sim := _sim(240, 340, null if with else Fixture.moves())
				var f: Fighter = sim.fighters[0]
				f.x = sim.stage.surface_end(0, way) + c[0] * SUB * way
				f.y = sim.stage.floor_y + c[1] * SUB
				f.ground = -1
				f.state = S.AIR
				f.jumps_left = 0
				f.dodged = 1
				home[with] = false
				for t in 200:
					_step(sim, Bot.think(sim, 0, Bot.Mode.FIGHT))
					if f.state == S.LEDGE_HANG or f.ground >= 0:
						home[with] = true
					if home[with] or f.state == S.OUT or f.state == S.RESPAWN:
						break
			assert_eq(home, {true: true, false: false}, "%d px out, %d under, side %d" % [c[0], c[1], way])


## The fuzz checker's rules hold with specials in the moveset, on every one of its input mixes.
func test_fuzz_with_specials() -> void:
	var keep: Moves = Lib._fix_moves
	Lib._fix_moves = _moves()
	for mix in Lib.MIX_NAMES.size():
		var r: Dictionary = Lib.run_match(mix, 2 + mix % 3, 77 + mix, 1500, 0, false)
		assert_eq(r.checker.count, 0, r.checker.report())
	Lib._fix_moves = keep


## A press he has no special for is used up: it must not come out as another one when the stick moves on.
func test_a_refused_press_is_used_up() -> void:
	var gone := func(d: Dictionary) -> void: d.specials.erase("dspecial")
	for c: Array in [[null, -127], [_moves(gone), 127]]:
		var sim := _sim(240, 340, c[0])
		var f: Fighter = _air(sim, 120)
		f.air_used = 1 << 2
		_step(sim, _in(SP, 0, c[1]), 3)
		_step(sim, _in(SP), 3)
		_step(sim, N, 12)
		assert_eq(f.state, S.AIR)


func test_a_special_on_the_ground_clanks() -> void:
	for id: int in [NSP, Moves.id_of("jab1")]:
		var sim := _sim(240, 262)
		var a: Fighter = sim.fighters[0]
		var b: Fighter = sim.fighters[1]
		b.facing = -1
		if id == NSP:
			_step(sim, _in(SP), 1, N)
			_step(sim, N, 5)
			_step(sim, N, 1, _in(InputFrame.ATTACK))
		else:
			_step(sim, _in(InputFrame.ATTACK), 1, _in(InputFrame.ATTACK))
		var clanks := 0
		for t in 20:
			_step(sim, N)
			for e in sim.events:
				clanks += 1 if e.type == "clank" else 0
		assert_eq([clanks, a.percent, b.percent], [1, 0, 0], "move %d against a jab" % id)


func test_armour_counts_in_a_special() -> void:
	for kb: int in [0, 200]:
		var m := _moves(func(d: Dictionary) -> void:
			if kb > 0:
				d.specials.sspecial["armour"] = {"from": 0, "to": 29, "kb": kb}
			d.specials.sspecial.erase("movement"))
		var sim := _sim(240, 262, m)
		sim.fighters[1].facing = -1
		_step(sim, _in(SP, 127), 1, _in(InputFrame.ATTACK))
		_step(sim, N, 16)
		assert_gt(sim.fighters[0].percent, 0)
		assert_eq(sim.fighters[0].state == S.SPECIAL, kb > 0)


func test_the_cpu_recovers_from_a_tumble() -> void:
	for way: int in [-1, 1]:
		var sim := _sim()
		var f: Fighter = sim.fighters[0]
		f.x = sim.stage.surface_end(0, way) + 60 * SUB * way
		f.y = sim.stage.floor_y + 40 * SUB
		f.ground = -1
		f.state = S.TUMBLE
		f.jumps_left = 0
		f.dodged = 1
		var home := false
		for t in 200:
			_step(sim, Bot.think(sim, 0, Bot.Mode.FIGHT))
			home = home or f.state == S.LEDGE_HANG or f.ground >= 0
		assert_true(home, "side %d" % way)


func test_an_early_hold_turns_him_once() -> void:
	var sim := _sim(240, 340, _moves(func(d: Dictionary) -> void: d.specials.nspecial.hold.at = 2))
	var turns := 0
	var was := 1
	_step(sim, _in(SP))
	for t in 40:
		_step(sim, _in(SP, -127 if t % 4 < 2 else 127))
		turns += 1 if sim.fighters[0].facing != was else 0
		was = sim.fighters[0].facing
	assert_lt(turns, 3)


func test_no_body_in_an_aerial() -> void:
	var sim := _sim(240, 340, _moves(func(d: Dictionary) -> void: d.moves.nair["no_body"] = {"from": 0, "to": 20}))
	var f: Fighter = _air(sim, 60)
	assert_true(f.pushes_in_air())
	_step(sim, _in(InputFrame.ATTACK))
	assert_eq([f.state, f.pushes_in_air()], [S.AIR_ATTACK, false])


func test_an_aimed_aerial_does_not_fast_fall() -> void:
	for at: int in [2, 3, 4, 5]:
		var sim := _sim(240, 340, _moves(func(d: Dictionary) -> void: d.moves.fair["aim_frame"] = 5))
		var f: Fighter = _air(sim, 90)
		f.vy = 200
		_step(sim, _in(InputFrame.ATTACK, 127))
		_step(sim, N, at - 1)
		_step(sim, _in(0, 0, 127), 10)
		assert_eq([f.aim, f.fast_fall], [Moves.Aim.DOWN, 0], "down on step %d" % at)


## "held" on a hitbox: which one comes out goes by how long he held it.
func test_a_hitbox_by_the_length_of_the_hold() -> void:
	var m := _moves(func(d: Dictionary) -> void:
		var weak: Dictionary = d.specials.nspecial.hitboxes[0]
		weak["held"] = {"from": 0, "to": 23}
		var strong: Dictionary = weak.duplicate(true)
		strong["held"] = {"from": 24}
		strong.damage = 200
		d.specials.nspecial.hitboxes.append(strong))
	var got: Array[int] = []
	for held: int in [1, 30, 40]:
		var sim := _sim(240, 262, m)
		_step(sim, _in(SP), held)
		_step(sim, N, 20)
		got.append(sim.fighters[1].percent)
	assert_gt(got[0], 0)
	assert_lt(got[0], got[1])
	assert_eq(got[1], got[2])


## "in" and "steer": the Gladiator's spin rises only from the air and is steered; "air_len" ends it sooner there.
func test_ground_and_air_in_one_move() -> void:
	var m := _moves(func(d: Dictionary) -> void:
		d.specials.uspecial = {"kind": "special", "len": 40, "iasa": 40, "air_len": 25, "helpless": true, "landing_lag": 16,
			"helpless_drift": 50, "movement": [{"from": 5, "to": 20, "vx": 0, "vy": -500, "steer": 560, "in": "air"},
			{"from": 5, "to": 20, "vx": 0, "steer": 300, "in": "ground"}], "hitboxes": [
			{"id": 0, "from": 8, "to": 9, "x": 0, "y": -20, "r": 20, "damage": 30, "angle": 45, "bkb": 0, "kbg": 0, "hitlag": 50, "flip": "F", "tags": [], "in": "ground"},
			{"id": 0, "from": 8, "to": 9, "x": 0, "y": -40, "r": 20, "damage": 60, "angle": 45, "bkb": 0, "kbg": 0, "hitlag": 50, "flip": "F", "tags": [], "in": "air"}]})
	for high: int in [0, 60]:
		for way: int in [1, -1]:
			var sim := _sim(240, 340, m)
			var f: Fighter = _air(sim, high) if high > 0 else sim.fighters[0]
			_step(sim, _in(SP, 0, -127))
			_step(sim, N, 4)
			var x: int = f.x
			var y: int = f.y
			_step(sim, _in(0, 127 * way), 4)
			assert_eq([(f.x - x) * way, f.y - y], [2240, -2000] if high > 0 else [1200, 0])
			assert_eq(sim.hitboxes(0).map(func(b: PackedInt32Array) -> int: return b[5]), [1] if high > 0 else [0])
			_step(sim, N, 17)
			assert_eq(f.state, S.HELPLESS if high > 0 else S.SPECIAL)


func test_the_helpless_drift() -> void:
	var speed: Array[int] = []
	for percent: int in [100, 50]:
		var sim := _sim(240, 340, _moves(func(d: Dictionary) -> void: d.specials.uspecial["helpless_drift"] = percent))
		var f: Fighter = _air(sim, 100)
		_step(sim, _in(SP, 0, -127))
		_step(sim, _in(0, 0, 0), 34)
		assert_eq(f.state, S.HELPLESS)
		_step(sim, _in(0, 127), 40)
		speed.append(f.vx)
	assert_almost_eq(speed[1] * 2, speed[0], 2)


## "aim_turn": a back stick on the aim frame turns him; "next_attack" and "on_land": the Knight's crash.
func test_the_turn_the_attack_press_and_the_landing() -> void:
	var m := _moves(func(d: Dictionary) -> void:
		d.specials.uspecial["aim_turn"] = true
		d.specials.uspecial.merge({"next": "crash", "next_from": 10, "next_attack": true})
		d.specials["crash"] = {"kind": "special", "len": 200, "iasa": 200, "on_land": "boom", "ledge_front_from": 5,
			"movement": [{"from": 5, "to": 199, "vx": 0, "vy": 1792}], "hitboxes": []}
		d.specials["boom"] = {"kind": "special", "len": 30, "iasa": 30, "hitboxes": []})
	for back: int in [0, -127]:
		for button: int in [SP, InputFrame.ATTACK]:
			var sim := _sim(240, 340, m)
			var f: Fighter = sim.fighters[0]
			_step(sim, _in(SP, 0, -127))
			_step(sim, N, 3)
			_step(sim, _in(0, back))
			_step(sim, N, 10)
			assert_eq([f.facing, f.aim], [-1 if back < 0 else 1, Moves.Aim.STRAIGHT])
			_step(sim, _in(button))
			var saw: Array[String] = []
			for t in 90:
				_step(sim, N)
				var name: String = f._moves.names[f.move] if f.move >= 0 else ""
				if saw.is_empty() or saw.back() != name:
					saw.append(name)
			assert_eq(saw, ["crash", "boom", ""] as Array[String])


## "ledge_front_from": only the ledge he faces.
func test_the_ledge_in_front_only() -> void:
	for faces: bool in [true, false]:
		var m := _moves(func(d: Dictionary) -> void:
			d.specials.uspecial.erase("ledge_from")
			d.specials.uspecial["ledge_front_from"] = 0
			d.specials.uspecial.movement = [{"from": 1, "to": 33, "vx": 0, "vy": -900}])
		var sim := _sim(240, 340, m)
		var f: Fighter = sim.fighters[0]
		f.x = sim.stage.surface_end(0, 1) + 10 * SUB
		f.y = sim.stage.floor_y + 90 * SUB
		f.ground = -1
		f.state = S.AIR
		f.facing = -1 if faces else 1
		_step(sim, _in(SP, 0, -127))
		var caught := false
		for t in 30:
			_step(sim, N)
			caught = caught or f.state == S.LEDGE_HANG
		assert_eq(caught, faces)


func test_the_loader_on_holds_and_misspelt_slots() -> void:
	for c: Array in [
		["it moves, hits, aims or is safe on the frame it is held on (5)", func(d: Dictionary) -> void: d.specials.nspecial["movement"] = [{"from": 4, "to": 6, "vx": 0, "vy": -900}]],
		["it moves, hits, aims or is safe on the frame it is held on (5)", func(d: Dictionary) -> void: d.specials.nspecial["safe"] = {"from": 4, "to": 6}],
		["it moves, hits, aims or is safe on the frame it is held on (5)", func(d: Dictionary) -> void: d.specials.nspecial["rehit"] = [5]],
		["it moves, hits, aims or is safe on the frame it is held on (5)", func(d: Dictionary) -> void: d.specials.nspecial["aim_frame"] = 5],
		["longer than he can hold it", func(d: Dictionary) -> void: d.specials.nspecial.hitboxes[0]["held"] = {"from": 601}],
		["ends it before it is held or hits", func(d: Dictionary) -> void: d.specials.nspecial["air_len"] = 5],
		["\"on_land\" is the move itself", func(d: Dictionary) -> void: d.specials.dspecial["on_land"] = "dspecial"],
		["\"next_attack\" needs \"next\"", func(d: Dictionary) -> void: d.specials.dspecial["next_attack"] = true],
		["\"helpless_drift\" needs \"helpless\"", func(d: Dictionary) -> void: d.specials.dspecial["helpless_drift"] = 50],
		["\"aim_turn\" needs \"aim_frame\"", func(d: Dictionary) -> void: d.specials.dspecial["aim_turn"] = true],
		["\"dspecail\" is not one of", func(d: Dictionary) -> void:
			d.specials["dspecail"] = d.specials.dspecial
			d.specials.erase("dspecial")],
		["two hitboxes with id 0 cannot share a frame", func(d: Dictionary) -> void: d.specials.nspecial.hitboxes.append(d.specials.nspecial.hitboxes[0])],
		["\"on_land\" is \"nowhere\", which is not a special", func(d: Dictionary) -> void: d.specials.dspecial["on_land"] = "nowhere"]]:
		var errors: PackedStringArray = _moves(c[1]).errors
		assert_true("\n".join(errors).contains(c[0]), "%s: %s" % [c[0], errors])


## All of a fighter's buttons but Special and Taunt play the same with a Special or a Taunt press thrown in.
func test_the_buttons_do_nothing_whatever_else_he_does() -> void:
	var sims: Array[Sim] = []
	for k in 2:
		sims.append(Sim.new(2, 1, 99, Tuning.new(), Fixture.moves()))
		sims[k].start_left = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var held := N
	for t in 3000:
		if rng.randi_range(0, 5) == 0:
			held = _in([0, 0, InputFrame.JUMP, InputFrame.ATTACK, InputFrame.GRAB][rng.randi_range(0, 4)],
				[0, 127, -127, 60][rng.randi_range(0, 3)], [0, -127, 127, 0][rng.randi_range(0, 3)])
		var f: Fighter = sims[0].fighters[0]
		var free: bool = f.state != S.KNOCKDOWN and f.state != S.DIZZY and f.state != S.HELD and f.state != S.RESPAWN  # Special counts there
		_step(sims[0], held, 1, _in(InputFrame.ATTACK if t % 40 == 0 else 0, -127 if t % 200 < 100 else 127))
		_step(sims[1], held | ((SP | InputFrame.TAUNT) if free and t % 7 < 3 else 0), 1, _in(InputFrame.ATTACK if t % 40 == 0 else 0, -127 if t % 200 < 100 else 127))
		for i in 2:
			var a: Fighter = sims[0].fighters[i]
			var b: Fighter = sims[1].fighters[i]
			if [a.x, a.y, a.vx, a.vy, a.state, a.state_frame, a.percent, a.move] != [b.x, b.y, b.vx, b.vy, b.state, b.state_frame, b.percent, b.move]:
				fail_test("frame %d: %s against %s" % [t, S.find_key(a.state), S.find_key(b.state)])
				return
	pass_test("the same")


## A hitbox already out when he turns round does not sweep through his body.
func test_a_turn_does_not_sweep() -> void:
	var sim := _sim(240, 340, _moves(func(d: Dictionary) -> void:
		d.specials.uspecial["aim_frame"] = 8
		d.specials.uspecial["aim_turn"] = true
		d.specials.uspecial.hitboxes = [{"id": 0, "from": 1, "to": 20, "x": 50, "y": -20, "r": 5, "damage": 30, "angle": 45,
			"bkb": 0, "kbg": 0, "hitlag": 50, "flip": "F", "tags": []}]))
	_step(sim, _in(SP, 0, -127))
	for t in 12:
		_step(sim, _in(0, -127))
		for b in sim.hitboxes(0):
			assert_lt(absi(b[0] - b[2]), 40 * SUB, "step %d" % t)
	assert_eq(sim.fighters[0].facing, -1)
