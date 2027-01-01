extends GutTest
## The players' own things (smash plan, part 8): each seat's pick of his fighter's four colours (view/fighter_select.gd,
## view/main.gd alt_of), names as profiles whose controls follow them (view/player_names.gd, view/bindings.gd), a pad's
## buttons by that pad's own names, keyboard 2's taunt key and the tips (content/tips.json, view/versus_screen.gd,
## view/moves_screen.gd). Everything saves to this test's own files.

const Main = preload("res://view/main.gd")
const N := InputFrame.NEUTRAL
const ATTACK := InputFrame.NEUTRAL | InputFrame.ATTACK
const RIGHT := 127
const LEFT := -127

var _paths := {}
var cpu: Array[bool] = [false, false]
var screen: FighterSelect


func before_all() -> void:
	_paths = {"names": PlayerNames.path, "controls": Bindings.path, "rumble": Rumble.path, "last": Main.last_path}
	PlayerNames.path = "user://test_players_names_%d.json" % OS.get_process_id()
	Bindings.path = "user://test_players_controls_%d.json" % OS.get_process_id()
	Rumble.path = "user://test_players_rumble_%d.json" % OS.get_process_id()


func before_each() -> void:
	_fresh()
	cpu = [false, false]


func after_each() -> void:
	for path: String in [PlayerNames.path, Bindings.path, Rumble.path, Main.last_path]:
		if path != "" and path.begins_with("user://test_players_") and FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Main.last_path = _paths.last
	_fresh()


func after_all() -> void:
	PlayerNames.path = _paths.names
	Bindings.path = _paths.controls
	Rumble.path = _paths.rumble


## Every static these tests change, as a new game has it.
func _fresh() -> void:
	PlayerNames.list = PackedStringArray(["", "", "", ""])
	PlayerNames.names = PlayerNames.PRESETS.slice(1)
	Bindings.players = Bindings.defaults()
	Bindings.named = {}
	Bindings.joy_names = {}
	Rumble.on = true
	Rumble._loaded = true
	FighterSelect.alts.fill(-1)
	InputReader.seats.fill(-1)
	InputReader.keys_used.fill(-InputReader.KEYS_FRESH - 1)


func _select(picks: Array = ["knight", "knight", "knight", "knight"]) -> FighterSelect:
	screen = FighterSelect.new(PackedStringArray(picks), func() -> Array[bool]: return cpu)
	add_child_autofree(screen)
	screen.set_physics_process(false)  # the test feeds the inputs
	return screen


func _tap(p: int, input: int) -> void:
	screen.feed(p, input)
	screen.feed(p, N)


func _write(path: String, data: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


# --- 8.1 the colour pick ---

func test_a_dropped_chip_takes_the_first_free_colour_and_steps_past_one_held() -> void:
	_select()
	_tap(0, ATTACK)
	assert_eq(FighterSelect.alts[0], 0, "the first on a fighter: as drawn")
	_tap(1, InputFrame.pack(0, RIGHT, 0))
	assert_eq(FighterSelect.alts[1], -1, "a chip in the hand has none; the stick moves it")
	_tap(1, InputFrame.pack(0, LEFT, 0))
	_tap(1, ATTACK)
	assert_eq(FighterSelect.alts[1], 1, "the second on the same fighter: the first one free")
	_tap(1, InputFrame.pack(0, RIGHT, 0))
	assert_eq(FighterSelect.alts[1], 2, "right: the next")
	assert_eq(screen._ids[screen.cursor[1]], "knight", "and his chip stays down")
	_tap(0, InputFrame.pack(0, RIGHT, 0))
	assert_eq(FighterSelect.alts[0], 1)
	_tap(0, InputFrame.pack(0, RIGHT, 0))
	assert_eq(FighterSelect.alts[0], 3, "past the one player 2 holds")
	for k in 5:
		_tap(0, InputFrame.pack(0, RIGHT, 0))
	assert_eq(FighterSelect.alts[0], 0, "through all eight and round")
	_tap(0, InputFrame.pack(0, LEFT, 0))
	assert_eq(FighterSelect.alts[0], 7, "left: back")


func test_another_fighter_holds_no_colour_against_him_and_a_lifted_chip_keeps_its_own() -> void:
	_select(["knight", "huscarl", "knight", "knight"])
	_tap(0, ATTACK)
	_tap(1, ATTACK)
	assert_eq(Array(FighterSelect.alts).slice(0, 2), [0, 0], "two fighters: both as drawn")
	_tap(1, InputFrame.pack(0, RIGHT, 0))
	_tap(1, InputFrame.pack(0, RIGHT, 0))
	_tap(1, InputFrame.NEUTRAL | InputFrame.SPECIAL)  # lifted
	_tap(1, ATTACK)
	assert_eq(FighterSelect.alts[1], 2, "dropped again on his fighter: the colour he had")


func test_the_computer_players_and_random_get_a_free_colour_too() -> void:
	cpu = [false, true, true]
	_select()
	for p in [1, 2]:
		screen.cursor[p] = screen._ids.find("knight")
	_tap(0, ATTACK)
	screen._show()
	var got: Array = Array(FighterSelect.alts).slice(0, 3)
	got.sort()
	assert_eq(got, [0, 1, 2], "three on one fighter, three colours")
	assert_eq(FighterSelect.alts[0], 0, "the person's is his own")
	_tap(0, InputFrame.pack(0, RIGHT, 0))
	assert_eq(FighterSelect.alts[0], 1, "a CPU's colour does not stop him")
	got = Array(FighterSelect.alts).slice(0, 3)
	got.sort()
	assert_eq(got.size(), 3)
	assert_true(got[0] != got[1] and got[1] != got[2], "the CPU that had it moved to a free one: %s" % [got])
	cpu = [false, false]
	_select(["knight", "random", "knight", "knight"])
	FighterSelect.alts.fill(-1)
	_tap(0, ATTACK)
	_tap(1, ATTACK)
	assert_eq(FighterSelect.alts[1], -1, "Random: no fighter yet, no colour")
	watch_signals(screen)
	screen.confirm()
	var chose: PackedStringArray = get_signal_parameters(screen, "chosen")[0]
	assert_eq(FighterSelect.alts[1], 1 if chose[1] == "knight" else 0, "dealt on the confirm, clear of player 1's")
	assert_eq(Array(FighterSelect.alts).slice(2), [-1, -1, -1, -1, -1, -1], "an empty seat has none")


func test_his_figure_on_the_select_wears_it() -> void:
	_select()
	_tap(0, ATTACK)
	_tap(0, InputFrame.pack(0, RIGHT, 0))
	var m := screen._previews[0].body.material as ShaderMaterial
	assert_gt(m.get_shader_parameter("alt_cloth"), 0.0, "the Knight's cloth is swapped")
	assert_eq((m.get_shader_parameter("alt_to") as PackedVector3Array)[0], Main.alt_look("knight", 1).to[0], "to the second colour")
	_tap(0, InputFrame.pack(0, LEFT, 0))
	assert_eq(m.get_shader_parameter("alt_cloth"), 0.0, "back to the first: as drawn")


## The owner: "the colors on the campfire menu do not work": the seated pictures' cloth was marked in the wrong places or hardly
## at all, so a colour picked was not to be seen. Each has as much of it as was marked when they were put right.
func test_every_seated_picture_has_cloth_to_dye() -> void:
	_select()
	var least := {"knight": 900, "chief": 1800, "huscarl": 800, "monk": 1600, "shinobi": 3000, "medjay": 250, "jaguar": 250, "celtic_champion": 1300}
	for id: String in Seated.pictures:
		var who := id.trim_suffix("_pick").left(-2)
		if not Main.ALTS.has(who):
			continue
		var data := (Seated.pictures[id] as Texture2D).get_image()
		data.convert(Image.FORMAT_RGBA8)
		var bytes := data.get_data()
		var cloth := 0
		var second := 0
		for k in range(3, bytes.size(), 4):
			cloth += int(bytes[k] == 254)
			second += int(bytes[k] == 253)
		assert_gt(cloth, int(least.get(who, 250)), id + ": his cloth is marked")
		if Main.alt_look(who, 1).to.size() > 1 and who != "shinobi":  # his few steel buckles are a dot or two, or behind his arm
			assert_gt(second, 0, id + ": and what takes his second colour")


## Nothing of a man, not a raised blade or a feather, reaches the band over them, whoever sits where.
func test_nobody_at_the_fire_reaches_into_the_band() -> void:
	_select()
	for id: String in Seated.pictures:
		var data := (Seated.pictures[id] as Texture2D).get_image()
		if data.is_compressed():
			data.decompress()
		var wide: int = data.get_width() / 3
		var side: String = id.trim_suffix("_pick").right(2)
		for n in range(1, 9):
			for p in n:
				if side != ("_c" if SelectScene.behind(p, n) else ("_l" if p % 2 == 0 else "_r")):
					continue
				var top: int = data.get_region(Rect2i(wide * SelectScene.cut(p, n), 0, wide, data.get_height())).get_used_rect().position.y
				var at: float = SelectScene.seat(p, n).y + Seated.UNDER - data.get_height() + top
				assert_gte(at, FighterSelect.BANNER.end.y, "%s in seat %d of %d" % [id, p, n])


## Every colour of every fighter who sits there: the man on the log and the man in the fight wear the same one.
func test_the_man_at_the_fire_wears_what_the_fight_will_show() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	for id: String in ["knight", "chief", "huscarl", "monk", "shinobi", "medjay", "jaguar", "celtic_champion", "pirate", "ronin", "han_vanguard", "immortal", "legionary", "impi"]:
		FighterSelect.alts.fill(-1)
		_select([id, id, "knight", "knight"])
		_tap(0, ATTACK)
		_tap(1, ATTACK)
		game.sim = Sim.new(2, 1, 3)
		game.sim.fighter_names = PackedStringArray([id, id])
		for k in Main.alt_count(id):
			for p in 2:
				var m := screen._previews[p].body.material as ShaderMaterial
				var gold := Main._rgb(Main.DYES.gold)  # warmer by the fire: the night's light would make it olive
				var to: Array = Array(game.alt_swap(p).to).map(func(c: Vector3) -> Vector3: return Main._rgb(Seated.GOLD) if c == gold else c)
				assert_eq(Array(m.get_shader_parameter("alt_to")), to, "%s, seat %d, colour %d" % [id, p, FighterSelect.alts[p]])
				assert_eq(m.get_shader_parameter("alt_cloth") > 0.0, FighterSelect.alts[p] > 0)
			assert_ne(FighterSelect.alts[0], FighterSelect.alts[1], "two of one fighter: two colours")
			_tap(0, InputFrame.pack(0, RIGHT, 0))
		var wore: int = FighterSelect.alts[0]
		_tap(0, InputFrame.NEUTRAL | InputFrame.SPECIAL)
		_tap(0, ATTACK)
		assert_eq(FighterSelect.alts[0], wore, "lifted and put down again: kept")


func test_everybody_has_eight_colours_and_the_shinobis_steel_takes_an_accent() -> void:
	assert_eq([Main.alt_count("shinobi"), Main.alt_count("medjay"), Main.alt_count("jaguar"), Main.alt_count("gladiator"), Main.alt_count("nobody")], [8, 8, 8, 4, 4])
	for who: String in Main.ALTS:
		for dyes: String in Main.ALTS[who].dyes:
			assert_eq(dyes.split(" ").size(), Main.ALTS[who].base.size(), who + ": a dye for each cloth of his")
			assert_true(Array(dyes.split(" ")).all(func(d: String) -> bool: return Main.DYES.has(d)), dyes)
	assert_eq(Main.alt_look("gladiator", 4), {}, "no white for him")
	_select(["shinobi", "gladiator", "gladiator", "gladiator"])
	_tap(0, ATTACK)
	var m := screen._previews[0].body.material as ShaderMaterial
	assert_false(m.get_shader_parameter("alt_gold"), "as drawn")
	_tap(0, InputFrame.pack(0, LEFT, 0))
	assert_eq(FighterSelect.alts[0], 7, "one back from the first is the last")
	assert_true(m.get_shader_parameter("alt_gold"))
	_tap(0, InputFrame.pack(0, RIGHT, 0))
	assert_false(m.get_shader_parameter("alt_gold"), "as drawn again")


func test_the_fight_and_the_versus_screen_wear_the_picked_colour() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.sim = Sim.new(4, 1, 3)
	game.sim.fighter_names = PackedStringArray(["knight", "knight", "huscarl", "knight"])
	assert_eq(game.alt_swap(1).is_empty(), false, "nothing picked: dealt out as before")
	assert_eq(game.alt_swap(0), {}, "and the first as drawn")
	FighterSelect.alts = PackedInt32Array([2, 0, 3, -1])
	var c := Color(Main.DYES.blue)
	assert_eq(game.alt_swap(0).to[0], Vector3(c.r, c.g, c.b), "P1 picked blue, though he is the first Knight")
	var own: Dictionary = game.alt_swap(1)
	assert_false(own.is_empty(), "P2 picked his fighter as drawn: no tint washes him (main.gd alt_tint is for {})")
	assert_eq((own.to as PackedVector3Array).size(), 0, "and nothing is swapped")
	c = Color(Main.DYES.gold)
	assert_eq(game.alt_swap(2).to[0], Vector3(c.r, c.g, c.b), "the only Jarl in his third")
	assert_eq(game.alt_of(3), -1, "P4 picked none: dealt")
	c = Color(Main.DYES.red)
	assert_eq(game.alt_swap(3).to[0], Vector3(c.r, c.g, c.b), "the first colour neither other Knight picked, never one of theirs")
	assert_eq(Main.alt_look("nobody", 1), {}, "a fighter with no ramps")
	assert_eq(Main.alt_look("knight", 9), {})
	game.net = NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(LoopbackTransport.hub(5, 0, 0, 0), 0), Bot.think.bind(Bot.Mode.FIGHT))
	assert_eq(game.alt_of(0), -1, "online the pick waits for the rules to carry it (MatchRules.alts)")
	game.net = null


## The solo ladder's last foe is his own fighter, and the select's picks may be left over from another match.
func test_two_seats_on_one_fighter_never_look_the_same_whatever_was_picked() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.sim = Sim.new(2, 1, 3)
	game.sim.fighter_names = PackedStringArray(["knight", "knight"])
	FighterSelect.alts = PackedInt32Array([0, 0, -1, -1])
	assert_eq((game.alt_swap(0).to as PackedVector3Array).size(), 0, "he keeps the colour he picked")
	var c := Color(Main.DYES.red)
	assert_eq(game.alt_swap(1).to[0], Vector3(c.r, c.g, c.b), "the foe takes the first one free")
	game.sim = Sim.new(4, 1, 3)
	for id: String in Main.ALTS:
		game.sim.fighter_names = PackedStringArray([id, id, id, id])
		for alts: Array in [[0, 0, 0, 0], [3, 3, 3, 3], [1, -1, 1, -1], [-1, 0, 0, 2], [2, 0, 2, 1], [-1, -1, -1, -1]]:
			FighterSelect.alts = PackedInt32Array(alts)
			var looks := {}
			for i in 4:
				looks[str(game.alt_swap(i).get("to", PackedVector3Array()))] = true
			assert_eq(looks.size(), 4, "%s picked %s" % [id, alts])
	FighterSelect.alts = PackedInt32Array([-1, 0, 0, 2])
	assert_eq((game.alt_swap(1).to as PackedVector3Array).size(), 0, "the first seat to ask for a colour gets it")


## A rematch's rules carry the select's picks; a pad that joined after the select has none and is dealt a free colour.
func test_a_player_who_joins_late_is_dealt_a_free_colour_by_the_real_rules() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	FighterSelect.alts = PackedInt32Array([2, 0, -1, -1])
	game._save_last()
	FighterSelect.alts.fill(1)  # only the rules count from here on
	for seats: int in [3, 4]:
		game.sim = Sim.new(seats, 1, 3, null, null, PackedStringArray(["knight", "knight", "knight", "knight"]).slice(0, seats), "colosseum", 0, game._match_rules())
		assert_eq(Array(game.sim.rules.alts), [2, 0, -1, -1])
		assert_eq(range(seats).map(game.alt_of), [2, 0, -1, -1].slice(0, seats))
		for i in range(2, seats):
			var c := Color([Main.DYES.red, Main.DYES.green][i - 2])
			assert_eq(game.alt_swap(i).to[0], Vector3(c.r, c.g, c.b), "of %d, player %d joined late" % [seats, i + 1])


func test_the_results_wear_the_colours_they_fought_in() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	FighterSelect.alts = PackedInt32Array([1, 2, -1, -1])
	game._save_last()
	game.picks = PackedStringArray(["knight", "knight", "knight", "knight"])
	game._want = 2
	game._restart()
	game.sim.fighters[1].lives = 0
	assert_eq(game.sim.winner(), 0)
	game._won_at = game.sim.frame
	game.hud.bots = [false, true] as Array[bool]
	game.hud.tags = PackedStringArray(["P1", "CPU 2"])
	game._open_results()
	var ink := func(f: FramePlayer) -> Vector3: return (f.body.material as ShaderMaterial).get_shader_parameter("alt_to")[0]
	var c := Color(Main.DYES.red)
	assert_eq(ink.call(game.results._figure), Vector3(c.r, c.g, c.b), "the winner in red")
	c = Color(Main.DYES.blue)
	assert_eq(ink.call(game.results.men[1]), Vector3(c.r, c.g, c.b), "the beaten in blue")


func test_the_colours_are_kept_in_the_last_file_and_an_old_file_still_loads() -> void:
	Main.last_path = "user://test_players_last_%d.json" % OS.get_process_id()
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	FighterSelect.alts = PackedInt32Array([5, 4, 0, -1, 7, -1, -1, -1])
	StageSelect.random_out = PackedStringArray(["fjord"])
	game._save_last()
	FighterSelect.alts.fill(2)
	StageSelect.random_out = PackedStringArray()
	game._load_last()
	assert_eq(StageSelect.random_out, PackedStringArray(["fjord"]), "and the stages Random leaves out")
	StageSelect.random_out = PackedStringArray()
	assert_eq(FighterSelect.alts, PackedInt32Array([5, 4, 0, -1, 7, -1, -1, -1]))
	_write(Main.last_path, {"picks": ["huscarl", "huscarl", "knight", "knight"], "lives": 2, "stage": "fjord"})
	game._load_last()
	assert_eq(FighterSelect.alts, PackedInt32Array([-1, -1, -1, -1, -1, -1, -1, -1]), "a file from before the colours: dealt out")
	assert_eq([game.picks[0], game.lives_arg, game.stage_id], ["huscarl", 2, "fjord"], "and the rest of it is read")
	for bad: Variant in [[0, 1, 2], [0, 1, 2, 8], [0, 1, 2, 0.5], "0123", [0, 1, 2, "3"]]:
		_write(Main.last_path, {"alts": bad})
		game._load_last()
		assert_eq(FighterSelect.alts, PackedInt32Array([-1, -1, -1, -1, -1, -1, -1, -1]), "not the seats' colours: %s" % [bad])


# --- 8.2 names with their controls ---

func test_the_saved_list_takes_typed_names_up_to_sixteen() -> void:
	assert_eq(PlayerNames.names.size(), 9, "the presets to begin with")
	for n in 7:
		PlayerNames.rename(0, "Name %d" % n)
	assert_eq(PlayerNames.names.size(), PlayerNames.KEPT)
	PlayerNames.rename(1, "Late")
	assert_eq(PlayerNames.names.size(), PlayerNames.KEPT, "full: one goes")
	assert_false("ACE" in PlayerNames.names, "the oldest that nobody is called")
	assert_true("Name 6" in PlayerNames.names and "Late" in PlayerNames.names, "never one in a seat")
	PlayerNames.rename(1, "Late")
	assert_eq(Array(PlayerNames.names).count("Late"), 1, "a name is in it once")
	assert_true(PlayerNames.save_file())
	var kept := PlayerNames.names.duplicate()
	_fresh()
	PlayerNames.load_file()
	assert_eq(PlayerNames.names, kept, "the list is saved, in its order")
	assert_eq(PlayerNames.list, PackedStringArray(["Name 6", "Late", "", "", "", "", "", ""]), "and who sat where")
	PlayerNames.cycle(2, -1)
	assert_eq(PlayerNames.list[2], "Late", "a pad steps through it")


## The names of an older slate go once; what a seat played with under one stays with the seat.
func test_old_names_go_once_and_the_controls_stay() -> void:
	for old: Variant in [["Bo", "", "ACE", ""], {"version": 2, "seats": ["Bo", "", "ACE"], "names": ["Bo", "Late"]}]:
		_fresh()
		PlayerNames.list = PackedStringArray(["Bo", "", "ACE", ""])
		Bindings.players[1].pad.binds.attack = ["joy:%d" % JOY_BUTTON_Y]
		for seat in [0, 2]:
			assert_true(Bindings.give(seat))
			Bindings.device(seat, "pad").binds.attack = ["joy:%d" % [JOY_BUTTON_X, 0, JOY_BUTTON_B][seat]]
		Bindings.device(0, "keys").binds.attack = ["key:%d" % KEY_F]
		Bindings.named["Bo"].rumble = false
		assert_true(Bindings.save_file())
		_write(PlayerNames.path, old)
		PlayerNames.load_file()
		Bindings.load_file()  # as view/main.gd does after it
		assert_eq([PlayerNames.list, PlayerNames.names], [PlayerNames._nobody(), PlayerNames.PRESETS.slice(1)])
		assert_eq(range(3).map(func(p: int) -> Array: return Bindings.device(p, "pad").binds.attack), [["joy:%d" % JOY_BUTTON_X], ["joy:%d" % JOY_BUTTON_Y], ["joy:%d" % JOY_BUTTON_B]])
		assert_eq([Bindings.device(0, "keys").binds.attack, Bindings.rumble(0)], [["key:%d" % KEY_F], false])
		PlayerNames.rename(0, "New")
		assert_true(PlayerNames.save_file())
		PlayerNames.load_file()
		assert_eq(PlayerNames.list[0], "New", "the second start keeps it")


func test_a_names_file_of_seats_alone_reads_as_the_presets_and_a_bad_list_is_cleaned() -> void:
	_write(PlayerNames.path, {"slate": Records.SLATE, "seats": ["Bo", "", "ACE", ""]})
	PlayerNames.load_file()
	assert_eq(PlayerNames.list, PackedStringArray(["Bo", "", "ACE", "", "", "", "", ""]))
	assert_eq(PlayerNames.names, PlayerNames.PRESETS.slice(1) + PackedStringArray(["Bo"]), "the presets, and the name it held")
	var many := []
	for n in 40:
		many.append("N%d" % n)
	_write(PlayerNames.path, {"version": 2, "slate": Records.SLATE, "seats": ["<i>x</i>", 7], "names": ["ok", 5, "<i>x</i>", "ok", ""] + many})
	PlayerNames.load_file()
	assert_eq(PlayerNames.list, PackedStringArray(["ixi", "", "", "", "", "", "", ""]))
	assert_eq(PlayerNames.names.size(), PlayerNames.KEPT, "never more than sixteen")
	assert_eq(Array(PlayerNames.names).slice(0, 3), ["ok", "ixi", "N0"], "cleaned, once each, none empty")


func test_a_names_controls_follow_him_to_any_seat() -> void:
	PlayerNames.list[0] = "Bo"
	assert_true(Bindings.of_name(0).is_empty(), "a name alone: the seat's controls")
	Bindings.device(0, "pad").binds.jump = ["joy:%d" % JOY_BUTTON_A]  # the seat's own, before he asks for his
	assert_true(Bindings.give(0))
	Bindings.device(0, "pad").binds.attack = ["joy:%d" % JOY_BUTTON_X]
	Bindings.device(0, "keys").binds.attack = ["key:%d" % KEY_F]
	assert_eq(Bindings.players[0].pad.binds.attack, Bindings.PAD_DEFAULT.attack, "the seat's own are not touched")
	PlayerNames.list[0] = ""
	assert_eq(Bindings.device(0, "pad").binds.attack, Bindings.PAD_DEFAULT.attack, "another sits there: the seat's")
	PlayerNames.list[3] = "Bo"
	assert_eq(Bindings.device(3, "pad").binds.attack, ["joy:%d" % JOY_BUTTON_X], "Bo on seat 4: his pad buttons")
	assert_eq(Bindings.device(3, "pad").binds.jump, ["joy:%d" % JOY_BUTTON_A], "begun as a copy of the seat he made them on")
	assert_eq(Bindings.device(3, "keys"), {}, "seat 4 has no keyboard")
	PlayerNames.list[3] = ""
	PlayerNames.list[1] = "Bo"
	assert_eq(Bindings.device(1, "keys").binds.attack, Bindings.defaults()[1]["keys"].binds.attack, "on keyboard 2 he has keyboard 2's keys: never keyboard 1's on top of player 1")
	assert_eq(InputFrame.buttons(InputReader.pad_frame(Bindings.device(1, "pad"), func(code: String) -> bool: return code == "joy:%d" % JOY_BUTTON_X,
		func(_axis: int) -> int: return 0)) & InputFrame.ATTACK, InputFrame.ATTACK, "and the reader plays them")
	assert_false(Bindings.give(2), "a seat with no name gets none")


func test_cycling_the_name_on_the_select_loads_its_controls_at_once() -> void:
	PlayerNames.list[1] = "ACE"
	Bindings.give(1)
	Bindings.device(1, "pad").binds.special = ["joy:%d" % JOY_BUTTON_Y]
	PlayerNames.list[1] = ""
	_select()
	_tap(1, ATTACK)
	assert_eq(Bindings.device(1, "pad").binds.special, Bindings.PAD_DEFAULT.special)
	_tap(1, InputFrame.pack(0, 0, 127))
	assert_eq(PlayerNames.list[1], "ACE", "down: the first name")
	assert_eq(Bindings.device(1, "pad").binds.special, ["joy:%d" % JOY_BUTTON_Y], "and its controls with it")


func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## The key that stepped to the name is still held when his own controls take over: it is no press in them.
func test_the_key_held_while_the_name_changes_is_no_press_in_his_controls() -> void:
	for action: String in ["attack", "special", "right", "up"]:
		_fresh()
		PlayerNames.list[0] = "ACE"
		Bindings.give(0)
		var binds: Dictionary = Bindings.device(0, "keys").binds
		binds.down = ["key:%d" % KEY_W] if action == "up" else []
		binds[action] = ["key:%d" % KEY_S]  # the seat's Down
		PlayerNames.list[0] = ""
		cpu = [false, true]
		_select(["gladiator", "ronin", "gladiator", "gladiator"])
		watch_signals(screen)
		_tap(0, ATTACK)
		assert_true(screen.all_ready())
		_key(KEY_S, true)
		for n in 3:
			screen.feed(0, InputReader.read(0))
		assert_eq(PlayerNames.list[0], "ACE", "%s: one step, to the first name" % action)
		assert_signal_not_emitted(screen, "chosen", action)
		assert_true(screen.picked[0], action)
		assert_eq(FighterSelect.alts[0], 0, action)
		_key(KEY_S, false)
		screen.feed(0, InputReader.read(0))
		if action == "attack":
			_key(KEY_S, true)
			screen.feed(0, InputReader.read(0))
			assert_signal_emitted(screen, "chosen", "pressed afresh it is his Attack")
			_key(KEY_S, false)


func test_online_every_pad_plays_with_player_ones_name() -> void:
	PlayerNames.list = PackedStringArray(["ACE", "BLADE", "", ""])
	Bindings.give(1)
	Bindings.device(1, "pad").binds.attack = ["joy:%d" % JOY_BUTTON_Y]
	InputReader.seats[1] = 77
	var press := InputEventJoypadButton.new()
	press.device = 77
	press.button_index = JOY_BUTTON_B
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	assert_true(InputFrame.held(InputReader.read_online(), InputFrame.ATTACK), "BLADE sat in seat 2 last, but he is not online: the seat's own")
	Bindings.give(0)
	Bindings.device(0, "pad").binds.attack = []
	Bindings.device(0, "pad").binds.special = ["joy:%d" % JOY_BUTTON_B]
	assert_eq(InputFrame.buttons(InputReader.read_online()), InputFrame.SPECIAL, "ACE has controls of his own: his, on any pad")
	press = press.duplicate()
	press.pressed = false
	Input.parse_input_event(press)
	Input.flush_buffered_events()


func test_the_controls_file_keeps_the_names_sets_and_an_old_one_loads_as_before() -> void:
	PlayerNames.list[0] = "Bo"
	Bindings.give(0)
	Bindings.device(0, "pad").binds.grab = ["joy:%d" % JOY_BUTTON_Y]
	Bindings.named.Bo.rumble = false
	assert_true(Bindings.save_file())
	var kept: Dictionary = Bindings.named.duplicate(true)
	Bindings.named = {}
	assert_eq(Bindings.load_file(), "")
	assert_eq(Bindings.named, kept, "the name's set, its rumble switch too")
	var old := Bindings.defaults()
	old[1]["keys"].binds.taunt = []  # as a file saved before keyboard 2 had a taunt key
	old[0].pad.binds.attack = ["joy:%d" % JOY_BUTTON_X]
	_write(Bindings.path, {"version": 1, "players": old})
	assert_eq(Bindings.load_file(), "", "a version 1 file is read")
	assert_eq(Bindings.players, old, "whole, and keyboard 2 keeps the taunt it saved: none")
	assert_eq(Bindings.named, {}, "it has no names")
	var good: Dictionary = kept.Bo.duplicate(true)
	var short: Dictionary = kept.Bo.duplicate(true)
	short.keyboards.pop_back()
	var odd: Dictionary = kept.Bo.duplicate(true)
	odd.pad.binds.attack = ["key:65"]
	_write(Bindings.path, {"version": 2, "players": Bindings.defaults(), "names": {"Bo": good, "Al": short, "Cy": odd, "<b>": good, "": good, "Di": 5}})
	assert_eq(Bindings.load_file(), "")
	assert_eq(Bindings.named.keys(), ["Bo"], "a set that is not whole, or under no clean name, is left out alone")
	_write(Bindings.path, {"version": 3, "players": Bindings.defaults()})
	assert_ne(Bindings.load_file(), "", "a newer file: the defaults, and it says so")


## What a line of the controls screen stands on.
static func _choice(c: ControlsScreen, id: String) -> String:
	var has: Array = c._choices(id)
	return has[0][has[1]]


func test_the_controls_screen_gives_a_name_its_own_controls_and_its_rumble() -> void:
	var c: ControlsScreen = add_child_autofree(ControlsScreen.new())
	assert_eq(_choice(c, "whose"), "P1")
	c._step("whose", 1)
	assert_string_contains(c.message.text, "no name", "nobody to give them to")
	assert_true(Bindings.named.is_empty())
	PlayerNames.list[0] = "Bo"
	c._step("whose", 1)
	assert_eq(_choice(c, "whose"), "Bo")
	assert_true(Bindings.named.has("Bo"))
	c._switch_rumble(false)
	assert_false(Bindings.rumble(0), "the switch is Bo's now")
	assert_true(Rumble.on, "not everybody's")
	assert_eq(_choice(c, "rumble"), "Off")
	c._pick_player(1)
	assert_eq(_choice(c, "rumble"), "On", "player 2 has no name: everybody's switch")
	assert_true(Bindings.rumble(1))
	PlayerNames.list[1] = "Bo"
	assert_false(Bindings.rumble(1), "Bo on seat 2: his switch came with him")
	PlayerNames.list[1] = ""
	c._pick_player(0)
	c._reset()
	assert_true(Bindings.named.has("Bo"), "reset: his set stays his, at the defaults")
	assert_eq(Bindings.device(0, "pad"), Bindings.defaults()[0].pad)
	Bindings.named = {}
	assert_eq(Bindings.load_file(), "")
	assert_true(Bindings.named.has("Bo"), "saved as it changed")
	c._step("whose", 1)
	assert_eq(_choice(c, "whose"), "P1", "pressed again: the seat's are shown")
	assert_true(Bindings.named.has("Bo"), "and his set is kept")
	assert_false(c._delete.visible, "the seat's set cannot be deleted")
	c._pick_kind("pad")
	c._dev().tap_jump = false
	assert_eq([Bindings.players[0].pad.tap_jump, Bindings.named.Bo.pad.tap_jump], [false, true], "what is changed now is the seat's")
	c._reset()
	assert_eq(Bindings.players[0], Bindings.defaults()[0], "reset too")
	Bindings.named.Bo.pad.tap_jump = false
	c._reset()
	assert_false(Bindings.named.Bo.pad.tap_jump, "never Bo's")
	c._switch_rumble(false)
	assert_false(Rumble.on, "the seat's switch is everybody's")
	Rumble.on = true
	c._step("whose", 1)
	assert_eq(_choice(c, "whose"), "Bo", "and back to his, as he left them")
	assert_false(Bindings.device(0, "pad").tap_jump)


func test_a_names_controls_are_deleted_only_on_a_second_press() -> void:
	PlayerNames.list[0] = "Bo"
	Bindings.give(0)
	var c: ControlsScreen = add_child_autofree(ControlsScreen.new())
	assert_true(c._delete.visible)
	assert_eq(c._delete.text, "Delete Bo's")
	c._delete.pressed.emit()
	assert_true(Bindings.named.has("Bo"), "one press asks")
	assert_eq(c.message.text, "Press again to delete Bo's controls")
	c._pick_kind("pad")
	c._delete.pressed.emit()
	assert_true(Bindings.named.has("Bo"), "something else was pressed between: it asks again")
	c._say("")  # the question has gone from the screen (_process)
	c._delete.pressed.emit()
	assert_true(Bindings.named.has("Bo"), "and again")
	c._delete.pressed.emit()
	assert_false(Bindings.named.has("Bo"), "the second press deletes")
	assert_eq([_choice(c, "whose"), c._delete.visible], ["P1", false])
	assert_eq(Bindings.load_file(), "")
	assert_false(Bindings.named.has("Bo"), "saved")


## The pads that shake (main.gd _pads_of): offline by each seat's name, online by player 1's, whatever seat the pad has.
func test_a_names_rumble_switch_is_asked() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.cpu_args = [] as Array[int]
	InputReader.seats.assign([4, 5, -1, -1])
	PlayerNames.list = PackedStringArray(["ACE", "BLADE", "", ""])
	Bindings.give(1)
	Bindings.named.BLADE.rumble = false
	assert_eq([game._pads_of(0), game._pads_of(1)], [[4], []], "BLADE wants none")
	Rumble.on = false
	assert_eq(game._pads_of(0), [], "everybody's switch: ACE has no set")
	Bindings.give(0)
	Bindings.named.ACE.rumble = true
	assert_eq(game._pads_of(0), [4], "his own is on")
	game.net = NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(LoopbackTransport.hub(5, 0, 0, 0), 0), Bot.think.bind(Bot.Mode.FIGHT))
	assert_eq(game._pads_of(0), [], "no match yet")
	game.net._begin(11, 0, 1, PackedInt32Array([0, 1]))
	assert_eq([game._pads_of(0), game._pads_of(1)], [[4, 5], []], "online every pad is ACE's, not BLADE's")
	game.net = null


# --- 8.3 a pad's buttons by its own names ---

func test_a_pads_face_buttons_have_that_pads_names() -> void:
	var a := "joy:%d" % JOY_BUTTON_A
	var y := "joy:%d" % JOY_BUTTON_Y
	assert_eq(Bindings.code_name(a), "Bottom button", "no pad named: by place, as before")
	Bindings.joy_names = {0: "XInput Gamepad", 1: "Sony DualSense Wireless Controller", 2: "Nintendo Switch Pro Controller", 3: "Generic USB Joystick", 4: "Xbox Series X Controller"}
	assert_eq([0, 1, 2, 3, 4].map(func(pad: int) -> String: return Bindings.code_name(a, pad)), ["A", "Cross", "B", "Bottom button", "A"])
	assert_eq([0, 1, 2, 3].map(func(pad: int) -> String: return Bindings.code_name(y, pad)), ["Y", "Triangle", "X", "Top button"])
	assert_eq(Bindings.code_name("joy:%d" % JOY_BUTTON_LEFT_SHOULDER, 1), "L bumper", "only the four face buttons change")
	assert_eq(Bindings.code_name("axis:%d" % JOY_AXIS_TRIGGER_LEFT, 1), "L trigger")
	assert_eq(Bindings.code_name("key:%d" % KEY_A, 0), "A")
	assert_eq(Bindings.codes_name(Bindings.PAD_DEFAULT.jump, " / ", 1), "Triangle / Square")
	assert_eq(Bindings.codes_name(Bindings.PAD_DEFAULT.jump), "Top button / Left button")
	assert_eq(Bindings.face_name(JOY_BUTTON_B, "8BitDo Pro 2 (Switch mode)"), "A", "a word anywhere in the name, any case")
	assert_eq(Bindings.face_name(JOY_BUTTON_START, "Xbox"), "")
	assert_eq(Bindings.pad_words("Right button or Start: fight      Bottom button: back      Top button: time", 2), "A or Start: fight      B: back      X: time", "a hint bar's words")
	assert_eq(Bindings.pad_words("Right button: open", 3), "Right button: open")
	assert_eq(Bindings.pad_words("Right button: open", -1), "Right button: open")
	InputReader.seats[0] = 1
	assert_string_contains(Bindings.hint(0, "pad"), "Attack Circle", "the HUD's hint, by the pad in his seat")
	var c: ControlsScreen = add_child_autofree(ControlsScreen.new())
	c._pick_kind("pad")
	assert_eq(c._rows.special.text, "Cross", "the controls screen too")
	c._pick_player(1)
	assert_eq(c._rows.special.text, "Bottom button", "a seat with no pad: by place")
	_select()
	Menu.on_pad = true
	assert_eq(screen.hint_rows()[1][0], "Circle", "and the fighter select's foot")
	Menu.on_pad = false


# --- 8.4 keyboard 2's taunt ---

func test_keyboard_two_has_a_taunt_key_that_is_nobodys_else() -> void:
	var taunt: Array = Bindings.defaults()[1]["keys"].binds.taunt
	assert_eq(taunt, ["key:%d" % KEY_KP_6, "key:%d" % KEY_G], "number pad 6 over Shield's 3, and G beside Shield's H")
	for code: String in taunt:
		assert_true(Bindings.fits(code, "keys"))
		for p in Bindings.KEYBOARDS:
			for action: String in Bindings.ACTIONS:
				assert_true(action == "taunt" and p == 1 or not code in Bindings.defaults()[p]["keys"].binds[action], "%s is free of P%d's %s" % [code, p + 1, action])
	var held := func(code: String) -> bool: return code == taunt[0]
	assert_eq(InputFrame.buttons(InputReader.keys_frame(Bindings.device(1, "keys"), held)) & InputFrame.TAUNT, InputFrame.TAUNT, "and it taunts")
	var c: ControlsScreen = add_child_autofree(ControlsScreen.new())
	c._pick_player(1)
	assert_eq(c._rows.taunt.text, "Numpad 6 / G", "shown on the controls screen")


# --- 8.5 the tips ---

func _all_tips() -> Array:
	var t: Dictionary = VersusScreen.tips()
	var all: Array = t.general.duplicate()
	for part: String in ["fighters", "stages"]:
		for id: String in t[part]:
			all.append_array(t[part][id])
	return all


func test_every_tip_can_be_drawn_and_fits() -> void:
	var t: Dictionary = VersusScreen.tips()
	assert_gte(t.general.size(), 12)
	for id in Sim.fighter_list():
		assert_eq((t.fighters.get(id, []) as Array).size(), 4, "four about %s" % id)
	for id in StageView.IDS:
		assert_eq((t.stages.get(id, []) as Array).size(), 2, "two about %s" % id)
	assert_eq(t.fighters.size() + t.stages.size(), Sim.fighter_list().size() + StageView.IDS.size(), "and none about anything else")
	for tip: String in _all_tips():
		for ch in tip.to_upper():
			assert_true(ch == " " or (ch in FighterSelect.PIXELS and not ch in "cpu"), "'%s' in: %s" % [ch, tip])
		assert_lte(tip.length(), VersusScreen.TIP_ROOM, tip)
		assert_lt((tip.length() * 6 + 31) * VersusScreen.TIP_SIZE, 940, "with its TIP word, at the size it is drawn")
	var seen := {}
	for tip: String in _all_tips():
		seen[tip] = true
	assert_eq(_all_tips().size(), seen.size(), "no tip twice")


## The tips that compare fighters or stages, against the files they were read off: a retune makes one a lie.
func test_the_tips_that_compare_are_still_true() -> void:
	var body := {}
	var usual := Tuning.from_file()
	for id in Sim.fighter_list():
		body[id] = {}
		for key: String in ["weight", "walk_speed", "run_speed", "fall_max"]:
			body[id][key] = int(Sim.fighter_def(id).tuning.get(key, usual.get(key)))
	var most := func(key: String) -> String:
		var best: String = Sim.fighter_list()[0]
		for id: String in body:
			if body[id][key] > body[best][key]:
				best = id
		return best
	var least := func(key: String) -> String:
		var best: String = Sim.fighter_list()[0]
		for id: String in body:
			if body[id][key] < body[best][key]:
				best = id
		return best
	assert_eq([least.call("weight"), most.call("run_speed")], ["shinobi", "shinobi"])
	for id: String in body:
		assert_true(id in ["shinobi", "monk"] or body[id].weight > body.monk.weight, id)
	assert_eq([most.call("weight"), most.call("fall_max"), least.call("run_speed")], ["knight", "knight", "celtic_champion"])
	assert_eq([least.call("walk_speed"), body.legionary.walk_speed], ["immortal", body.immortal.walk_speed])
	for id: String in body:
		assert_true(id in ["immortal", "legionary", "huscarl"] or body[id].walk_speed > body.huscarl.walk_speed, id)
		assert_true(id in ["knight", "huscarl"] or ((id in ["jaguar", "immortal"] or body[id].weight < body.huscarl.weight) and (id == "celtic_champion" or body[id].run_speed > body.huscarl.run_speed)), id)
	assert_lt(body.knight.run_speed, body.huscarl.run_speed)
	assert_gt(mini(body.jaguar.weight, body.immortal.weight), body.huscarl.weight)
	assert_gt(body.huscarl.fall_max, body.shinobi.fall_max)
	var wide := {}
	for id in StageView.IDS:
		var s := Stage.new(id)
		assert_eq(s.platforms.size(), {"citadel": 2, "cloudstep": 3, "oldstones": 2, "quay": 1, "hohenwerfen": 1, "malbork": 2, "grove": 1, "fleet": 2}.get(id, 0), "%s: its platforms" % id)
		if not Stage.OPEN_LEFT.has(id):  # it runs out of the picture
			wide[id] = (s.floor_right - s.floor_left) / Stage.SUB
		assert_eq(s.walk_off, id == "causeway")
		assert_true(id == "temple" or s.floor_y > Stage.new("temple").floor_y, "the temple's floor is the highest")
		assert_true(id == "pyramid" or s.floor_y < Stage.new("pyramid").floor_y, "the pyramid's the lowest")
	assert_eq([wide.colosseum, wide.castle, wide.swamp, wide.montsaintmichel, wide.steppe, wide.harlech, wide.fleet], [284, 293, 300, 300, 360, 420, 330])
	for id: String in wide:
		assert_true(id == "causeway" or (wide[id] <= wide.harlech and wide[id] >= wide.hotgates), id)
		assert_true(id in ["harlech", "hotgates"] or (wide[id] != wide.harlech and wide[id] != wide.hotgates), "%s: one widest, one shortest" % id)
	var tops := func(id: String) -> Array: return Stage.new(id).platforms.map(func(p: Vector3i) -> int: return (Stage.new(id).floor_y - p.z) / Stage.SUB)
	assert_eq(Stage.MOVING.keys(), ["quay"], "the one that rides")
	assert_eq([tops.call("citadel"), tops.call("cloudstep"), tops.call("oldstones")], [[43, 80], [44, 44, 88], [45, 45]], "low: up to 46, a full hop; high: 78 and more, two jumps")
	var moves := func(file: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://content/moves/%s.json" % file))
	var top := func(move: Dictionary) -> int: return int((move.hitboxes as Array).map(func(h: Dictionary) -> int: return int(h.damage)).max())
	var long: Dictionary = moves.call("longsword")
	for move: String in long.moves:
		assert_true(move == "fsmash" or top.call(long.moves[move]) < 185, move)
	assert_eq(top.call(long.moves.fsmash), 185)
	var chief: Dictionary = moves.call("tomahawks").specials
	assert_true(chief.nspecial.has("shot") and chief.dspecial.has("counter") and chief.uspecial.has("throw"))
	assert_true(chief.sspecial.has("drop") and chief.bounce.has("bounce"))


func test_the_versus_screen_tips_about_this_match_six_times_in_ten() -> void:
	var t: Dictionary = VersusScreen.tips()
	var own: Array = t.fighters.huscarl + t.fighters.knight + t.stages.fjord
	var mine := 0
	seed(7)
	for n in 1000:
		var tip: String = VersusScreen.tip_for(["huscarl", "knight", "huscarl"], "fjord")
		assert_true(tip in own or tip in t.general, tip)
		mine += int(tip in own)
	assert_between(mine, 540, 660, "about %d in 10" % VersusScreen.OWN_TIPS)
	assert_true(VersusScreen.tip_for(["nobody"], "nowhere") in t.general, "nothing of its own: a general one")
	var v: VersusScreen = add_child_autofree(VersusScreen.new("fjord", [
		{"fighter": "huscarl", "colour": Color.RED, "cpu": false, "words": "P1"}, {"fighter": "knight", "colour": Color.BLUE, "cpu": true, "words": "LV 9"}] as Array[Dictionary]))
	assert_true((own + t.general).any(func(tip: String) -> bool: return tip.to_upper() == v._tip), "shown in capitals: " + v._tip)


func test_how_to_play_has_the_tips_after_the_rules() -> void:
	var m: MovesScreen = add_child_autofree(MovesScreen.new())
	assert_eq(Array(m.tabs).slice(0, 4), Array(MovesScreen.PLAIN))
	assert_eq(MovesScreen.page_name(MovesScreen.TIPS), "Tips")
	m.turn(2)
	assert_eq([m.page, m.lines.size()], [MovesScreen.TIPS, 0])
	assert_eq(MovesScreen.tips_of(MovesScreen.TIPS) + MovesScreen.tips_of(MovesScreen.MORE), VersusScreen.tips().general, "every general tip has a place")
	assert_lt(MovesScreen.TOP + MovesScreen.STEP * (MovesScreen.A_PAGE - 1), 490.0, "over the foot")
	for tip: String in VersusScreen.tips().general:
		assert_lt(PixelLetters.wide(tip), 850.0, tip)
	for r: Array in MovesScreen.RULES:
		assert_lt(232.0 + PixelLetters.wide(r[1]), 930.0, r[1])
	for r: Array in MovesScreen.DEEDS:
		assert_lt(380.0 + PixelLetters.wide(r[1]), 930.0, r[1])
	m.show_page("ronin")
	assert_not_null(m._man, "and the fighters' pages after it, as before")
