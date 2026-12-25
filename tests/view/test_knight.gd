extends GutTest
## The Knight all the way through: every state and every move, as attacker and as victim, draws a strip of his own; and a
## player, a CPU, Random, a rematch and an online match can all use him.

const S := Fighter.State
const Fixture := preload("res://tests/core/combat_fixture.gd")
const N := InputFrame.NEUTRAL
const DIR := "res://art/frames/knight/"

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_knight_no_controls_%d.json" % OS.get_process_id()  # main.gd loads it: missing, the defaults
	Bindings.players = Bindings.defaults()


func after_all() -> void:
	Bindings.path = _controls_path


func _game(picks: Array) -> Node2D:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = picks.size()
	for i in picks.size():
		game.picks[i] = picks[i]
	game._restart()
	game.sim.start_left = 0
	return game


## "" when fighter i is drawn from the Knight's own strips this frame, else what is wrong.
func _off(game: Node2D, i: int, what: String) -> String:
	game._place(i)
	if game.finisher.has(i):
		return ""  # in pieces: the finishing blow draws him
	var drawn: FramePlayer = game.frames[i]
	if not drawn.visible or game.dolls[i].doll.visible:
		return what + ": no drawing"
	var tex: Texture2D = drawn.body.texture
	if tex == null or not tex.resource_path.begins_with(DIR):
		return "%s: shows %s" % [what, tex.resource_path if tex != null else "nothing"]
	return ""


func test_every_animation_is_drawn_from_his_own_sheets() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "knight.json"))
	for anim: String in man.anims:
		assert_eq(man.anims[anim].rects.size(), int(man.anims[anim].frames), anim)
	for file: String in man.sheets:
		assert_true(ResourceLoader.exists(DIR + file), file)
	var theirs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/huscarl/huscarl.json"))
	var others: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/monk/monk.json"))
	var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/moves/longsword.json"))
	for anim: String in theirs.anims:
		if not others.anims.has(anim) or anim == "ledge_attack":
			continue  # a move the Knight's file has not
		if anim == "taunt" and int(own.get("taunt", 0)) == 0:
			continue  # his button does nothing until his file has a taunt: then he needs the strip
		assert_true(man.anims.has(anim), "the Jarl and the Shaolin have a %s, so has he" % anim)


func test_every_state_draws_him() -> void:
	var game := _game(["knight", "knight"])
	var f: Fighter = game.sim.fighters[0]
	var g: Fighter = game.sim.fighters[1]
	var bad := PackedStringArray()
	for s: int in S.values():
		if s in [S.OUT, S.ATTACK, S.AIR_ATTACK]:  # gone; the moves are the next test
			continue
		for t in [0, 3, 12, 40, 200]:
			for kind in 4:  # the grab's and the throw's kinds
				f.state = s
				f.state_frame = t + (Fighter.RESPAWN_GONE if s == S.RESPAWN else 0)
				f.grab_kind = kind if s == S.THROW else mini(kind, 2)
				f.vy = 100 if kind % 2 == 0 else -100  # falls, rises
				f.vx = f.facing * 300
				f.partner = 2 if s == S.HELD else 0
				g.state = S.THROW if kind == 1 else (S.GRAB_PUMMEL if kind == 2 else S.GRAB_HOLD)
				g.hit_mask = 1 if kind == 2 else 0
				var off := _off(game, 0, "%s frame %d" % [S.keys()[s], t])
				if off != "" and not bad.has(off):
					bad.append(off)
	assert_eq("\n".join(bad), "")


## Each of his 16 moves from start to end on each fighter, then each of theirs on him: it hits, and every frame draws him.
## The sword goes up to his shoulder as a walk starts and comes down as it stops; anything else he does drops that at once.
func test_the_steps_between_his_stand_and_his_walk() -> void:
	var game := _game(["knight", "knight"])
	var f: Fighter = game.sim.fighters[0]
	var got: Array = []
	for s: Array in [[S.IDLE, 20], [S.WALK, 0], [S.WALK, 3], [S.WALK, 4], [S.IDLE, 0], [S.IDLE, 6], [S.WALK, 1], [S.CROUCH, 0], [S.IDLE, 0]]:
		f.state = s[0]
		f.state_frame = s[1]
		got.append(game._anim(0, f)[0])
	assert_eq(got, ["idle", "walk_start", "walk_start", "walk", "walk_stop", "idle", "walk_start", "crouch", "idle"])


## A short dash let go: he brakes in the drawings of a stop, he does not slide in his stand.
func test_a_short_dash_ends_in_a_stop() -> void:
	var game := _game(["knight", "knight"])
	var f: Fighter = game.sim.fighters[0]
	var got: Array = []
	for s: Array in [[S.DASH, 9], [S.IDLE, 0], [S.IDLE, 8], [S.IDLE, 9]]:
		f.state = s[0]
		f.state_frame = s[1]
		got.append(game._anim(0, f)[0])
	assert_eq(got, ["dash", "dash_stop", "dash_stop", "idle"])


func test_his_down_air_still_spikes() -> void:
	var spikes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/moves/longsword.json")).moves.dair.hitboxes.filter(func(h: Dictionary) -> bool: return int(h.angle) == 270)
	assert_eq([spikes.size(), int(spikes[0].from), int(spikes[0].to)], [1, 18, 19])


## Every press shows at once: the drawing on the next frame is clearly another one, from a stand, a walk or the air.
func test_every_press_shows_on_the_next_frame() -> void:
	var b := InputFrame
	var presses := {"jab": [b.ATTACK, 0, 0], "ftilt": [b.ATTACK, 62, 0], "fsmash": [b.ATTACK, 127, 0],
		"jump": [b.JUMP, 0, 0], "shield": [b.SHIELD, 0, 0], "grab": [b.GRAB, 0, 0], "dash": [0, 127, 0], "turn": [0, -62, 0],
		"crouch": [0, 0, 127], "walk": [0, 62, 0]}
	var late := PackedStringArray()
	var game := _game(["knight", "knight"])  # one, with a rematch a press
	for from: String in ["stand", "walk", "air"]:
		for press: String in presses:
			if (from == "walk" and press in ["walk", "dash"]) or (from == "air" and press in ["shield", "dash", "turn", "crouch", "walk", "ftilt", "fsmash"]):
				continue
			game._restart()
			game.sim.start_left = 0
			for t in 80:
				_tick(game, b.pack(0, 62, 0) if from == "walk" and t > 74 else N)
			if from == "air":
				_tick(game, b.pack(b.JUMP, 0, 0))
				for t in 12:
					_tick(game, N)
			var was := _shown(game)
			_tick(game, b.pack(presses[press][0], presses[press][1], presses[press][2]))
			if _differ(was, _shown(game)) < 1300:  # texels: 3.3 to a game px
				late.append("%s from %s: %s, %d px" % [press, from, S.keys()[game.sim.fighters[0].state], _differ(was, _shown(game))])
	assert_eq("\n".join(late), "")


func _tick(game: Node2D, pad: int) -> void:
	game.sim.step(PackedInt32Array([pad, N]))
	game._after_step()
	game._place(0)


func _shown(game: Node2D) -> Image:
	return _drawing(game.frames[0])


## The drawing a player shows, laid on one canvas by its ground point (300, 400).
func _drawing(drawn: FramePlayer) -> Image:
	var sheet: Image = drawn.body.texture.get_image()
	if sheet.is_compressed():
		sheet.decompress()
	sheet.convert(Image.FORMAT_RGBA8)
	var out := Image.create_empty(600, 480, false, Image.FORMAT_RGBA8)
	out.blit_rect(sheet, Rect2i(drawn.body.region_rect), Vector2i(300, 400) + Vector2i(drawn.body.offset))
	return out


## How many px of two pictures are not the same.
func _differ(a: Image, b: Image) -> int:
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			n += int(a.get_pixel(x, y) != b.get_pixel(x, y))
	return n


## A mirror match's second Knight changes his whole surcoat, marked in his sheets (tools/art/atlas/cloth.py), and no steel.
func test_his_other_colours_take_the_surcoat_and_leave_the_steel() -> void:
	var alt: Dictionary = preload("res://view/main.gd").ALTS.knight
	for ramp: String in ["oxblood", "indigo", "olive"]:
		assert_eq((alt[ramp] as Array).size(), 1, ramp)
	var p: FramePlayer = autofree(FramePlayer.new("knight"))
	for anim: String in ["idle", "nair", "fsmash"]:
		p.play(anim, 12)
		var img := _drawing(p)
		var cloth := 0
		var kept := 0
		var steel := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a < 0.99:
					continue
				var on := c.a8 == 254
				if c.r - c.b > 0.13 and c.v > 0.7:
					cloth += 1
					kept += int(not on)
				elif c.r - c.b < 0.03:
					steel += int(on)
		assert_gt(cloth, 1000, anim + ": his surcoat is there")
		assert_lt(kept * 50, cloth, anim + ": of it, left in its own colour")
		assert_eq(steel, 0, anim + ": steel recoloured")


## His blade comes down on the floor in front of him: dust there, once a swing.
func test_the_forward_smash_kicks_up_dust_at_its_point() -> void:
	var game := _game(["knight", "knight"])
	var seen: Array = []
	for i in 100:
		if i == 60:  # they have landed
			game.effects._fx.clear()
			game.sim.fighters[0].facing = 1
			game.sim.fighters[0]._start_attack(Moves.id_of("fsmash"), 1)
			seen.clear()
		game.sim.step(PackedInt32Array([N, N]))
		game._after_step()
		for fx: Dictionary in game.effects._fx:
			if fx.kind == "land_dust" and not seen.has(fx.at):
				seen.append(fx.at)
	assert_eq(seen.size(), 1)
	assert_almost_eq(float(seen[0].x) - float(game.sim.fighters[0].x) / Fighter.SUB, 37.0, 1.0)


## Near a ledge the point comes down past the floor: no dust hangs in the air there.
func test_no_dust_past_the_ledge() -> void:
	var game := _game(["knight", "knight"])
	for i in 100:
		if i == 60:  # they have landed
			game.effects._fx.clear()
			var f: Fighter = game.sim.fighters[0]
			f.x = game.sim.stage.floor_right - 10 * Fighter.SUB
			f.facing = 1
			f._start_attack(Moves.id_of("fsmash"), 1)
		game.sim.step(PackedInt32Array([N, N]))
		game._after_step()
		if i >= 60:
			assert_false(game.effects._fx.any(func(fx: Dictionary) -> bool: return fx.kind == "land_dust"), "frame %d" % (i - 60))


func test_every_move_as_attacker_and_victim() -> void:
	var bad := PackedStringArray()
	for pair: Array in [["knight", "gladiator"], ["knight", "ronin"], ["knight", "knight"], ["gladiator", "knight"], ["ronin", "knight"]]:
		var game := _game(pair)  # one a pair, a rematch a move: loading the whole game 75 times took minutes
		for id in Moves.NAMES.size():
			game._restart()
			game.sim.start_left = 0
			var a: Fighter = game.sim.fighters[0]
			var v: Fighter = game.sim.fighters[1]
			var mv: Moves.Move = a._moves.get_move(id)
			var air: bool = mv.kind == Moves.Kind.AERIAL
			var up: int = 60 if air else 0
			var ahead: int = {"bair": -24, "dair": 4, "uair": 4, "utilt": 8, "usmash": 8, "dash_attack": 55}.get(mv.name, 24)
			for f: Fighter in [a, v]:
				f.state = S.AIR if air else S.IDLE
				f.ground = -1 if air else 0
				f.vx = 0
				f.vy = 0
				f.y = game.sim.stage.floor_y - up * Fighter.SUB
			a.x = 240 * Fighter.SUB
			a.facing = 1
			v.x = a.x + ahead * Fighter.SUB
			v.facing = -1
			a._start_attack(id, 1)
			if air:
				a.state = S.AIR_ATTACK
			var hit := false
			for t in mv.len + 30:
				game.sim.step(PackedInt32Array([N, N]))
				game._after_step()
				for e: Dictionary in game.sim.events:
					hit = hit or (e.type == "hit" and e.attacker == 0)
				for i in 2:
					if pair[i] == "knight":
						var off := _off(game, i, "%s's %s, seat %d" % [pair[0], mv.name, i])
						if off != "" and not bad.has(off):
							bad.append(off)
			if not hit:
				bad.append("%s's %s missed the %s %d px ahead" % [pair[0], mv.name, pair[1], ahead])
		game.free()
	assert_eq("\n".join(bad), "")


func test_a_person_picks_him_and_random_can_be_him() -> void:
	var names := PlayerNames.path
	PlayerNames.path = "user://test_knight_names_%d.json" % OS.get_process_id()  # confirm() saves the names
	var seen := {}
	for k in 40:
		var screen := FighterSelect.new(PackedStringArray(["knight", FighterSelect.RANDOM, "gladiator", "gladiator"]), func() -> Array[bool]: return [false, true] as Array[bool])
		add_child_autofree(screen)
		screen.set_physics_process(false)
		assert_eq(screen._ids[screen.cursor[0]], "knight", "offered")
		watch_signals(screen)
		screen.feed(0, N | InputFrame.ATTACK)
		screen.feed(0, N)
		screen.feed(0, N | InputFrame.ATTACK)
		var picks: PackedStringArray = get_signal_parameters(screen, "chosen")[0]
		assert_eq(picks[0], "knight")
		seen[picks[1]] = true
	assert_true(seen.has("knight"), "the CPU's Random gave him at least once in 40: %s" % [seen.keys()])
	DirAccess.remove_absolute(PlayerNames.path)
	PlayerNames.path = names


func test_the_cpu_fights_as_him_to_the_end_and_again() -> void:
	var game := _game(["knight", "knight"])
	for again in 2:
		game.lives_arg = 1
		game._restart()
		var hits := 0
		var bad := ""
		for t in 12000:
			game.sim.step(PackedInt32Array([Bot.think(game.sim, 0, Bot.Mode.FIGHT, 9), Bot.think(game.sim, 1, Bot.Mode.FIGHT, 3)]))
			game._after_step()
			for e: Dictionary in game.sim.events:
				hits += int(e.type == "hit")
			for i in 2:
				if bad == "" and not game.sim.fighters[i].state in [S.OUT, S.RESPAWN]:
					bad = _off(game, i, "frame %d, %s" % [t, S.keys()[game.sim.fighters[i].state]])
			if game.sim.winner() != -1:
				break
		assert_eq(bad, "")
		assert_gt(hits, 3, "they fight")
		assert_ne(game.sim.winner(), -1, "match %d is decided" % again)
		assert_eq(_off(game, game.sim.winner(), "his victory"), "")
		assert_eq(game.sim.fighter_names, PackedStringArray(["knight", "knight"]))


func test_an_online_match_with_him_stays_in_sync() -> void:
	var hub: Dictionary = LoopbackTransport.hub(31, 2, 2, 50)
	var games: Array[NetGame] = []
	for seat in 2:
		games.append(NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(hub, seat), Bot.think.bind(Bot.Mode.FIGHT)))
	games[0].fighter = "huscarl"
	games[1].fighter = "knight"
	for t in 700:
		if t == 60:
			games[0].confirm()
		LoopbackTransport.step(hub)
		for g in games:
			g.tick(Bot.think(g.session.sim, g.me, Bot.Mode.FIGHT) if g.session != null else N)
	var same := 0
	for g in games:
		assert_eq(g.over, "")
		assert_eq(g.session.sim.fighter_names, PackedStringArray(["huscarl", "knight"]))
		assert_eq(g.session.sim.fighters[1]._t.weight, 130, "his own tuning")
		for f: int in g.session.sums:
			if games[0].session.sums.has(f):
				same += 1
				assert_eq(g.session.sums[f], games[0].session.sums[f], "frame %d" % f)
	assert_gt(same, 10, "sync checks were compared")


## The owner: "give him multiple art for getting hit". The launch picks it; without the drawings his one reaction plays.
func test_the_launch_picks_his_reaction() -> void:
	var game := _game(["knight", "knight"])
	var f: Fighter = game.sim.fighters[0]
	var anims: Dictionary = game.frames[0].anims
	var shown := func() -> Array:
		var got: Array = []
		f.ground = 0  # on the floor; in the air he has drawings of their own (the test below)
		for c: Array in [[S.HITSTUN, 8800, 0, 10], [S.HITSTUN, 3800, 5, 5], [S.HITSTUN, 14200, 5, 20], [S.TUMBLE, 4000, 9, 40], [S.TUMBLE, 4000, 10, 39]]:
			f.state = c[0]
			f.kb_angle = c[1]
			f.state_frame = c[2]
			f.stun = c[3]
			got.append(game._anim(0, f).slice(0, 2))
		return got
	var keep := {}
	for anim: String in ["hurt_high", "hurt_low", "hurt_heavy"]:
		keep[anim] = anims.get(anim)
		anims.erase(anim)
	assert_eq(shown.call().map(func(a: Array) -> String: return a[0]), ["hit", "hit", "hit", "tumble", "tumble"])
	for anim: String in keep:
		anims[anim] = {"len": 10}
	var got: Array = shown.call()
	for anim: String in keep:  # the manifest is shared by every test
		if keep[anim] == null:
			anims.erase(anim)
		else:
			anims[anim] = keep[anim]
	assert_eq(got.map(func(a: Array) -> String: return a[0]), ["hurt_high", "hit", "hurt_low", "hurt_heavy", "tumble"])
	assert_eq(int(got[4][1]), 0, "the tumble starts at its first drawing")


## Hit in the air he is drawn in the air (hurt_air, hurt_spike: hurt_heavy's and the tumble's drawings), not standing.
func test_hit_in_the_air_he_is_drawn_in_the_air() -> void:
	var game := _game(["knight", "knight"])
	var f: Fighter = game.sim.fighters[0]
	f.state = S.HITSTUN
	f.state_frame = 0
	f.stun = 20
	f.ground = -1
	f.kb_angle = 4000
	assert_eq(game._anim(0, f)[0], "hurt_air")
	f.kb_angle = 27000
	assert_eq(game._anim(0, f)[0], "hurt_spike", "sent straight down")
	f.ground = 0
	assert_eq(game._anim(0, f)[0], "hurt_low", "on the floor he keeps his standing drawings")


## The swarm's repairs to his strips: the jump no longer starts standing on the floor, the light hit lost its tall
## front-on drawing, and the getup attack's sweep comes on the rear hit's first frame (longsword.json: 18).
func test_his_jump_starts_off_the_floor_and_his_getup_sweep_comes_with_the_hit() -> void:
	var p: FramePlayer = autofree(FramePlayer.new("knight"))
	p.play("jump", 0)
	assert_lt((_drawing(p).get_used_rect().end.y - 400) * p._zoom, -3.0, "his feet are over the ground on the jump's first drawing")
	assert_eq(int(p.anims.jump.len), 14, "as long as before")
	assert_eq(int(p.anims.hit.frames), 5)
	assert_has(p.anims.getup_attack.at, 18.0, "a new drawing on the rear hit's first frame")
