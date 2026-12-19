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
	var drawn: FramePlayer = game.frames[i]
	if not drawn.visible or game.dolls[i].doll.visible:
		return what + ": no drawing"
	if drawn.texture == null or not drawn.texture.resource_path.begins_with(DIR):
		return "%s: shows %s" % [what, drawn.texture.resource_path if drawn.texture != null else "nothing"]
	return ""


func test_every_strip_is_his_own_file() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "knight.json"))
	for anim: String in man.anims:
		assert_false(str(man.anims[anim].png).contains("/"), "%s: %s" % [anim, man.anims[anim].png])
		assert_true(ResourceLoader.exists(DIR + str(man.anims[anim].png)), anim)
	var theirs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/gladiator/gladiator.json"))
	for anim: String in theirs.anims:
		assert_true(man.anims.has(anim), "the Gladiator has a %s, so has he" % anim)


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
	for s: Array in [[S.IDLE, 20], [S.WALK, 0], [S.WALK, 6], [S.WALK, 7], [S.IDLE, 0], [S.IDLE, 6], [S.WALK, 1], [S.CROUCH, 0], [S.IDLE, 0]]:
		f.state = s[0]
		f.state_frame = s[1]
		got.append(game._anim(0, f)[0])
	assert_eq(got, ["idle", "walk_start", "walk_start", "walk", "walk_stop", "idle", "walk_start", "crouch", "idle"])


func test_his_down_air_still_spikes() -> void:
	var spikes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/moves/longsword.json")).moves.dair.hitboxes.filter(func(h: Dictionary) -> bool: return int(h.angle) == 270)
	assert_eq([spikes.size(), int(spikes[0].from), int(spikes[0].to)], [1, 17, 18])


## A mirror match's second Knight changes every cloth colour keys.py draws, by exact colour.
func test_every_cloth_colour_has_its_swap() -> void:
	var from: Array = preload("res://view/main.gd").ALTS.knight.from
	for ramp: String in ["oxblood", "indigo", "olive"]:
		assert_eq((preload("res://view/main.gd").ALTS.knight[ramp] as Array).size(), from.size())
	assert_string_contains((load("res://art/shaders/fighter_light.gdshader") as Shader).code, "alt_from[%d]" % from.size())
	var strip := (load("res://art/frames/knight/nair.png") as Texture2D).get_image()
	if strip.is_compressed():
		strip.decompress()
	var left := {}
	for y in strip.get_height():
		for x in strip.get_width():
			var c := strip.get_pixel(x, y)
			if c.a > 0.5 and c.r - c.b > 0.09 and c.get_luminance() > 0.47 and not from.has(c.to_html(false)):
				left[c.to_html(false)] = true
	assert_eq(left.keys(), [])


## His blade comes down on the floor in front of him: dust there, once a swing.
func test_the_forward_smash_kicks_up_dust_at_its_point() -> void:
	var game := _game(["knight", "knight"])
	var seen: Array = []
	for i in 90:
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


func test_every_move_as_attacker_and_victim() -> void:
	var bad := PackedStringArray()
	for pair: Array in [["knight", "gladiator"], ["knight", "ronin"], ["knight", "knight"], ["gladiator", "knight"], ["ronin", "knight"]]:
		for id in Moves.NAMES.size():
			var game := _game(pair)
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
		assert_eq(g.session.sim.fighter_names, PackedStringArray(["gladiator", "knight"]))
		assert_eq(g.session.sim.fighters[1]._t.weight, 118, "his own tuning")
		for f: int in g.session.sums:
			if games[0].session.sums.has(f):
				same += 1
				assert_eq(g.session.sums[f], games[0].session.sums[f], "frame %d" % f)
	assert_gt(same, 10, "sync checks were compared")
