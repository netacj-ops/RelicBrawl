extends GutTest
## Drawn animation frames (view/frame_player.gd, made by tools/art/frames.py).

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_frame_player_no_controls_%d.json" % OS.get_process_id()  # main.gd loads it: missing, the defaults
	Bindings.players = Bindings.defaults()


func after_all() -> void:
	Bindings.path = _controls_path



func test_frame_at_holds_each_drawn_frame_until_the_next_one_starts() -> void:
	var smash := {"at": [0, 2, 7, 12, 14, 21, 29, 42], "len": 46, "loop": false}
	assert_eq(FramePlayer.frame_at(smash, 0), 0)
	assert_eq(FramePlayer.frame_at(smash, 13), 3, "the swing shows just before the hit")
	assert_eq(FramePlayer.frame_at(smash, 14), 4)
	assert_eq(FramePlayer.frame_at(smash, 20), 4, "the hit pose is held")
	assert_eq(FramePlayer.frame_at(smash, 99), 7, "a one-shot move stays on its last frame")
	var run := {"at": [0, 2, 5, 8, 10, 12, 15, 18], "len": 20, "loop": true}
	assert_eq(FramePlayer.frame_at(run, 21), 0, "a loop wraps")
	assert_eq(FramePlayer.frame_at(run, 19), 7)


## A fighter packed on sheets (tools/art/atlas/pack.py): every move of his has its animation, as long as the move, with a
## drawing that comes on each hit's first frame or up to 2 before it (the ancestor's blow is no drawing of his), his trail is out by
## then, and every drawing lies inside a sheet of at most 2048 px: a sheet is read whole when one drawing of it is first
## shown, and one of 4096 px stopped the fighter select for half a second. His idle, all the select shows, has a small sheet of its own.
func test_a_sheet_fighters_drawings_match_his_moves() -> void:
	var bad := PackedStringArray()
	var seen := 0
	for fighter in Sim.fighter_list():
		var man := _json("res://art/frames/%s/%s.json" % [fighter, fighter])
		if not man.has("sheets"):
			continue
		seen += 1
		var sizes := []
		for file: String in man.sheets:
			sizes.append(Vector2i((load("res://art/frames/%s/%s" % [fighter, file]) as Texture2D).get_size()))
			assert_true(sizes[-1].x <= 2048 and sizes[-1].y <= 2048, "%s %s is %s: run python -B tools/art/atlas/repack.py tools/art/atlas/%s.json" % [fighter, file, sizes[-1], fighter])
		var idle := {}
		for r: Array in man.anims.idle.rects:
			idle[int(r[0])] = true
		var lead: Vector2i = sizes[0]
		if idle.keys() != [0] or lead.x * lead.y * 4 > 8_000_000:
			bad.append("%s: idle is on sheets %s, the first %s: run python -B tools/art/atlas/repack.py tools/art/atlas/%s.json" % [fighter, idle.keys(), lead, fighter])
		for anim: String in man.anims:
			var e: Dictionary = man.anims[anim]
			if e.rects.size() != int(e.frames) or e.at.size() != int(e.frames):
				bad.append("%s %s: %d drawings, %d times" % [fighter, anim, e.rects.size(), e.at.size()])
			for r: Array in e.rects:
				if not Rect2i(Vector2i.ZERO, sizes[int(r[0])]).encloses(Rect2i(int(r[1]), int(r[2]), int(r[3]), int(r[4]))):
					bad.append("%s %s: %s is off its sheet" % [fighter, anim, r])
		var moves := Moves.from_file(Sim.MOVES_DIR + str(Sim.fighter_def(fighter).moves) + ".json")
		var slash: Dictionary = _json("res://art/fx/%s/slash.json" % fighter).get("slash", {})
		for mv in moves.list:
			if mv == null or mv.pet or mv.name in ["axe", "pot", "blast", "fist", "rain", "bottle", "beam", "beam_full", "falcon_stoop", "loose_horse", "pilum", "pilum_on", "isijula", "isijula_on", "herd", "horn_run", "horn_spear", "horns_shut"]:  # the thrown weapon's own move, or the monkey's
				continue
			var at := "%s %s" % [fighter, mv.name]
			var e: Dictionary = man.anims.get(mv.name, {})
			if e.is_empty():
				bad.append(at + ": no animation")
				continue
			if int(e.len) != mv.len + mv.bounce_turn * 2 - mv.bounce_open:  # a bounce has two whole turns of the ball, begun at any drawing (FighterProps.bounce_tick)
				bad.append("%s: the animation is %d frames long, the move %d" % [at, int(e.len), mv.len])
			for w: Array in _merged_windows(mv, true, fighter):
				if not e.at.any(func(t: float) -> bool: return int(t) <= w[0] and int(t) >= w[0] - 2):
					bad.append("%s: no drawing for the hit on frame %d" % [at, w[0]])
				if slash.has(mv.name) and int(slash[mv.name].start) > w[0]:
					bad.append("%s: the trail starts on frame %d, after the hit on %d" % [at, int(slash[mv.name].start), w[0]])
	assert_gt(seen, 0, "the Warchief")
	assert_true(bad.is_empty(), "\n".join(bad))


## The move's hitbox windows as [first, last] frames, merged where they touch or overlap.
## `own`: the blows of his own drawings: not the ancestor's, nor the Jarl's arms, which only catch before his axe comes down.
static func _merged_windows(mv: Moves.Move, own := false, who := "") -> Array:
	var out := []
	for f in mv.len:
		var on := false
		for h in mv.hitboxes:
			on = on or (f >= h.first and f <= h.last and not (own and (h.ghost or (who == "pirate" and _drawn_apart(mv, h)) or (mv.seize_blows and h.first < mv.hitboxes[0].first))))
		if on and not out.is_empty() and out[-1][1] == f - 1:
			out[-1][1] = f
		elif on:
			out.append([f, f])
	return out


## Blackbeard's blows that are a picture of their own (content/move_fx.json): the ball of fire before his pistol, and the ghost ship as it
## comes over him ahead of his cutlass.
static func _drawn_apart(mv: Moves.Move, h: Moves.Hitbox) -> bool:
	return h.burn > 0 or (mv.name == "utilt" and h.first == 13)


static func _json(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return data if data is Dictionary else {}


func test_a_warrior_without_frames_plays_nothing() -> void:
	var p := FramePlayer.new("nobody")
	add_child_autofree(p)
	assert_false(p.play("run", 0))


func test_a_fighter_shows_his_own_frames_or_the_stand_in() -> void:
	var p := FramePlayer.new("ronin")
	add_child_autofree(p)
	assert_eq(p.warrior, "ronin")
	assert_true(p.play("idle", 0), "his own")


## MVP §8.6: the bound, lying, the lock and every getup show their own drawings (the owner's "kind aclunky").
func test_lying_and_getting_up_show_their_drawings() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var f: Fighter = game.sim.fighters[0]
	var S := Fighter.State
	var getup_at: float = 7.0 * game._len(0, "getup") / game.sim.tuning.getup_frames  # the strip stretched to the getup
	f.land_lag = Fighter.TECH_ROLL_FRAMES  # a tech's roll: the strip stretched to it, no standing still at its end
	var rolled: float = 1.0 / f.land_lag
	var cases := [[S.KNOCKDOWN, 10, "knockdown", 10.0], [S.KNOCKDOWN, 30, "down_wait", 5.0],
		[S.DOWN_DAMAGE, 4, "knockdown", float(game._len(0, "knockdown") - 1)], [S.GETUP, 7, "getup", getup_at],
		[S.GETUP_ROLL_F, 12, "getup_roll_f", 12.0 * game._len(0, "getup_roll_f") * rolled], [S.GETUP_ROLL_B, 3, "getup_roll_b", 3.0 * game._len(0, "getup_roll_b") * rolled]]
	for c: Array in cases:
		f.state = c[0]
		f.state_frame = c[1]
		var a: Array = game._anim(0, f)
		assert_eq(a[0], c[2], "state %d, frame %d" % [c[0], c[1]])
		assert_almost_eq(float(a[1]), float(c[3]), 0.001, "state %d, frame %d" % [c[0], c[1]])
	f.state = S.ATTACK
	f.move = Moves.id_of("getup_attack")
	f.state_frame = 18
	assert_eq(game._anim(0, f).slice(0, 2), ["getup_attack", 18.0])
	f.state = S.SHIELD_DROP
	f.parry_lock = 0
	f.state_frame = 0
	assert_eq(game._anim(0, f).slice(0, 2), ["parry", 0.0], "the parry has its own drawing")
	f.state_frame = game.sim.tuning.parry_frames
	assert_eq(game._anim(0, f)[0], "idle", "after the window the shield is down")


## MVP §8.6: a grab plays the catch (its frame 0 is the snap's halfway point), then the hang from its first drawing.
func test_a_ledge_grab_plays_the_catch_then_the_hang() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var f: Fighter = game.sim.fighters[0]
	f.state = Fighter.State.LEDGE_HANG
	assert_eq(game._len(0, "ledge_catch"), 12, "fable-refine's 12 drawings")
	for c: Array in [[0, "ledge_catch", 0.0], [11, "ledge_catch", 11.0], [12, "ledge_hang", 0.0], [40, "ledge_hang", 28.0]]:
		f.state_frame = c[0]
		assert_eq(game._anim(0, f).slice(0, 2), [c[1], c[2]], "state_frame %d" % c[0])
	game.use_doll = true  # the doll has no catch: the hang from the grab
	f.state_frame = 5
	assert_eq(game._anim(0, f).slice(0, 2), ["ledge_hang", 5.0])


## The full audit's ANIM-2. MVP §8.6: a roll's or spot dodge's strip is stretched to the dodge's length (Ultimate slows a staled roll's animation, research
## 03 §1.11), so no drawing is held after the strip is over. Six rolls in a row, by Shield and a flick to the centre.
func test_a_staled_roll_plays_its_strip_over_its_whole_length() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var f: Fighter = game.sim.fighters[0]
	var S := Fighter.State
	var none := InputFrame.NEUTRAL
	var shield: int = InputFrame.pack(InputFrame.SHIELD, 0, 0)
	game.sim.start_left = 0  # no countdown: the rolls begin at once (core/sim.gd)
	for k in 20:
		game.sim.step(PackedInt32Array([none, none]))
	var lengths: Array[int] = []
	var held: Array[int] = []  # game frames on which the strip was already over
	var ends: Array[bool] = []  # the roll's last frame shows the strip's last drawing
	for roll in 6:
		for k in 6:
			game.sim.step(PackedInt32Array([shield, none]))
		var to_centre: int = 127 if f.x < 240 * Fighter.SUB else -127
		game.sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SHIELD, to_centre, 0), none]))
		var st: int = f.state
		assert_true(st == S.ROLL_F or st == S.ROLL_B, "roll %d began" % roll)
		if st != S.ROLL_F and st != S.ROLL_B:
			return
		var entry: Dictionary = game.frames[0].anims[game.ANIMS[st]]
		var frames := 0
		var over := 0
		var shown := -1
		while f.state == st and frames < 200:
			var a: Array = game._anim(0, f)
			if roll == 0:
				assert_eq(a[1], float(f.state_frame), "a fresh roll plays one strip frame a game frame")
			over += int(int(a[1]) >= int(entry.len))
			shown = FramePlayer.frame_at(entry, int(a[1]))
			frames += 1
			game.sim.step(PackedInt32Array([shield, none]))
		lengths.append(frames)
		held.append(over)
		ends.append(shown == int(entry.frames) - 1)
	assert_eq(lengths.max(), 38, "the sixth is a fully stale forward roll: %s" % [lengths])
	assert_eq(held, [0, 0, 0, 0, 0, 0], "frames each roll (%s long) held its last drawing after its strip was over" % [lengths])
	assert_eq(ends, [true, true, true, true, true, true], "each roll ends on its strip's last drawing")


## ronin-pipeline's grab and footstool drawings (docs/handoff/grab-anims.md): every grab, hold, pummel, throw, victim
## and footstool state shows its own strip, at the engine's own timing.
func test_grabs_throws_and_footstools_show_their_drawings() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var S := Fighter.State
	var f: Fighter = game.sim.fighters[0]
	var g: Fighter = game.sim.fighters[1]
	f.state_frame = 3
	f.state = S.GRAB
	for k in 3:
		f.grab_kind = k
		var a: Array = game._anim(0, f)
		assert_eq(a.slice(0, 2), [["grab", "grab_dash", "grab_pivot"][k], 3.0])
		assert_eq(a[2], -f.facing if k == 2 else f.facing, "the pivot grab is drawn turned")
	f.state = S.GRAB_HOLD
	assert_eq(game._anim(0, f).slice(0, 2), ["grab_hold", 3.0], "a hold of more than one drawing moves")
	f.state = S.GRAB_PUMMEL
	assert_eq(game._anim(0, f).slice(0, 2), ["grab_pummel", 3.0])
	f.state = S.THROW
	for k in 4:
		f.grab_kind = k
		assert_eq(game._anim(0, f).slice(0, 3), [["throw_f", "throw_b", "throw_u", "throw_d"][k], 3.0, f.facing], "no flip")
	g.state = S.HELD
	g.partner = 1
	assert_eq(game._anim(1, g)[0], "thrown", "his holder is throwing")
	f.state = S.GRAB_PUMMEL
	f.hit_mask = 0
	assert_eq(game._anim(1, g)[0], "held", "the pummel has not hit yet")
	f.hit_mask = 1 << 1
	assert_eq(game._anim(1, g).slice(0, 2), ["held_hit", 3.0])
	g.state = S.STOOLED
	g.state_frame = 4
	assert_eq(game._anim(1, g).slice(0, 2), ["stooled", 4.0])
	g.state = S.TREAD_FALL
	assert_eq(game._anim(1, g).slice(0, 2), ["tread_fall", 4.0])
	f.state = S.AIR
	f.vy = -100
	f.stool_wait = Fighter.STOOL_WAIT - 4
	assert_eq(game._anim(0, f)[0], "footstool_jump")
	f.stool_wait = 0
	assert_ne(game._anim(0, f)[0], "footstool_jump", "then the usual air drawing")

