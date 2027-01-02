extends GutTest
## Where a player's Squire is kept (view/squire_keep.gd), his page (view/squire_screen.gd) and the match view/main.gd makes against him.

const FILE := "user://test_squire.json"


func before_each() -> void:
	Records.path = ""
	Records.load_file()
	PlayerNames.list[0] = ""
	SquireKeep.path = FILE
	DirAccess.remove_absolute(FILE)
	SquireKeep.load_file()


func after_each() -> void:
	SoloScreen.leave()
	SquireKeep.path = ""
	SquireKeep.load_file()
	for end: String in ["", ".bad", ".tmp"]:
		DirAccess.remove_absolute(FILE + end)
	FighterSelect.levels.fill(9)
	load("res://view/main.gd").cpu_mode = Bot.Mode.FIGHT
	InputReader.seats.fill(-1)
	ResultsScreen.next_label = "Rematch"
	ResultsScreen.notes = PackedStringArray()


func _texts(s: SquireScreen) -> Array:
	return s.lines.map(func(b: Button) -> String: return b.text)


func test_he_is_kept_and_another_fighter_is_asked_for_first() -> void:
	var s: SquireScreen = add_child_autofree(SquireScreen.new())
	assert_eq(_texts(s), ["Fighter", "Take as Squire"])
	assert_null(SquireKeep.mine())
	s.lines[1].pressed.emit()
	assert_eq(_texts(s), ["Fighter", "Spar", "Learning", "Others"])
	var who: String = SquireKeep.mine().fighter
	SquireKeep.mine().learned = 500
	s.lines[2].pressed.emit()  # paused, and saved
	SquireKeep.load_file()
	assert_eq(SquireKeep.mine().fighter, who)
	assert_eq(SquireKeep.mine().learned, 500)
	assert_true(SquireKeep.mine().paused)
	s._step(1)
	await wait_process_frames(2)
	assert_eq(_texts(s), ["Fighter", SquireScreen.ASK])
	assert_eq(SquireKeep.mine().fighter, who, "only looked at")
	s.lines[1].pressed.emit()
	assert_ne(SquireKeep.mine().fighter, who)
	assert_eq(SquireKeep.mine().level(), 1)
	await wait_process_frames(2)


## The first name he takes, and a new one later: his Squire stays with him, in the file too.
func test_he_follows_his_player_to_a_new_name() -> void:
	SquireKeep.choose("monk")
	SquireKeep.mine().learned = 500
	PlayerNames.list[0] = "Bo"
	assert_eq(SquireKeep.mine().learned, 500, "the first name")
	Records.entry("Bo", true)
	assert_true(Profile.rename("Bo", "Al"))
	PlayerNames.list[0] = "Al"
	assert_eq(SquireKeep.mine().learned, 500, "another name")
	SquireKeep.load_file()
	assert_eq(SquireKeep.mine().learned, 500, "saved")
	assert_eq(SquireKeep._all.size(), 1)


## Saving waits for the end of a fight; a full table must not hold the results up.
func test_a_full_one_is_saved_quickly() -> void:
	SquireKeep.choose("monk")
	var q: Squire = SquireKeep.mine()
	for i in range(0, q._style.size(), 7):
		q._style[i] = 1 + i % 31
		q._tries[i] = 1 + i % 127
	var from: int = Time.get_ticks_usec()
	SquireKeep.save_file()
	var took: int = Time.get_ticks_usec() - from
	print("- information: a full Squire saved in %d us" % took)
	assert_lt(took, 500000)


func test_a_fight_is_counted_and_a_new_metal_is_news() -> void:
	SquireKeep.choose("knight")
	var seats := [{"fighter": "knight", "won": true}, {"fighter": "ronin", "won": false}]
	SquireKeep.on_match_over({"seats": seats})
	assert_eq(SquireKeep.mine().fights, 0, "he did not watch it")
	SquireKeep._seat = 0
	SquireKeep.mine().learned = 500  # level 11
	SquireKeep.on_match_over({"seats": seats})
	SquireKeep.on_match_over({"seats": seats})
	SquireKeep.load_file()
	assert_eq([SquireKeep.mine().fights, SquireKeep.mine().won, SquireKeep.mine().beaten], [1, 1, {"ronin": 1}])
	assert_eq(Array(Records.gained), ["squire_1"])
	assert_eq(Rarity.Won._title("squire_1"), "Bronze card")
	assert_eq(Rarity.Won.sound("squire_1"), "unlock_title")
	var shown: Rarity.Won = add_child_autofree(Rarity.Won.new(Records.gained, 0.0))
	shown._next()
	Records.gained = PackedStringArray()
	SquireKeep._seat = 0
	SquireKeep.on_match_over({"seats": seats})
	assert_eq(Array(Records.gained), [], "told once")


func test_a_broken_file_is_put_aside() -> void:
	for text: String in ["{", "[]", '{"P1": {"squire": {"v": 1}}}', '{"P1": 4}']:
		var file := FileAccess.open(FILE, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		SquireKeep.load_file()
		assert_null(SquireKeep.mine(), text)
		assert_true(FileAccess.file_exists(FILE + ".bad"), text)
		DirAccess.remove_absolute(FILE + ".bad")


## Who has chosen none gets the fighter of his first finished fight, with what that fight showed.
func test_one_comes_by_himself() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray(["monk", "knight"]))
	for n in 300:
		SquireKeep.watch(sim)
		sim.step(PackedInt32Array([InputFrame.pack(0, 80, 0), InputFrame.NEUTRAL]))
	SquireKeep.leave()
	assert_null(SquireKeep.mine(), "the fight is not over")
	SquireKeep.on_match_over({})
	assert_eq(SquireKeep.mine().fighter, "monk")
	assert_gt(SquireKeep.mine().learned, 0)
	var had: int = SquireKeep.mine().learned
	SquireKeep.load_file()
	assert_eq(SquireKeep.mine().learned, had, "saved")


## Online he learns what he would from the certain fight seen straight through, though the session guesses and steps back.
func test_online_he_sees_the_certain_frames_once() -> void:
	var names := PackedStringArray(["knight", "knight"])
	var peers: Array[Rollback] = []
	for i in 2:
		peers.append(Rollback.new(Sim.new(2, 5, 3, Tuning.from_file(), null, names), i, 2))
	SquireKeep.choose("knight")
	var hub := LoopbackTransport.hub(3, 4, 2, 20)
	var nets: Array[LoopbackTransport] = [LoopbackTransport.new(hub, 0), LoopbackTransport.new(hub, 1)]
	for t in 1200:
		LoopbackTransport.step(hub)
		for k in 2:
			for m: Array in nets[k].poll():
				peers[k].read_packet(m[0], m[1])
			if peers[k].tick(Bot.think(peers[k].sim, k, Bot.Mode.FIGHT)) and k == 0:
				SquireKeep.watch_online(peers[0])
			nets[k].send(1 - k, peers[k].make_packet(1 - k))
	assert_gt(peers[0].rollbacks, 5)
	var last: int = SquireKeep._shadow.frame
	assert_gt(last, 900)
	var q := Squire.new("knight")
	var sim := Sim.new(2, 5, 3, Tuning.from_file(), null, names)
	for f in last + 1:
		q.learn(sim, 0)
		sim.step(PackedInt32Array([peers[0]._inputs[0][f], peers[0]._inputs[1][f]]))
	assert_gt(q.learned, 10)
	assert_eq(SquireKeep.mine().to_data(), q.to_data())


func test_the_fight_against_him() -> void:
	SquireKeep.choose("knight")
	var main: Node = add_child_autofree(load("res://view/main.tscn").instantiate())
	await wait_process_frames(2)
	SoloScreen.leave()
	SquireKeep.spar = true
	main._solo()
	assert_eq(main.solo, "spar")
	assert_eq([main._who(0), main._who(1), main.count], ["knight", "knight", 2])
	main.sim.start_left = 0
	for n in 200:
		main._advance()
	assert_gt(SquireKeep.mine().learned, 0, "he looks on as his player stands there")
	assert_eq(SquireKeep._foe.learned, 0, "the one who fights is he as he was")
	SquireKeep.mine().paused = true
	var had: int = SquireKeep.mine().learned
	for n in 100:
		main._advance()
	assert_eq(SquireKeep.mine().learned, had)
	main._solo_leave()
	assert_eq(SoloScreen.kind(), "")


## In a spar his own choices teach him what works, and nothing else: his player's way, his level and who he is in this fight stay.
func test_a_spar_teaches_him_what_works() -> void:
	SquireKeep.choose("knight")
	var q: Squire = SquireKeep.mine()
	for n in 2:  # enough to know something, as the fight begins
		_spar(q, 20 + n, false)
	var only := Squire.from_data(q.to_data())
	q = Squire.from_data(q.to_data())
	SquireKeep.take(q)
	SquireKeep.setup()
	var was: Dictionary = SquireKeep._foe.to_data()
	SquireKeep.spar = true
	_spar(only, 30, true)
	assert_eq(SquireKeep._foe.to_data(), was, "he fights as he was")
	assert_eq([q.learned, q.react, q.charge, q._style, q._pairs], [only.learned, only.react, only.charge, only._style, only._pairs], "his player's way")
	assert_gt(Array(q._tries).reduce(func(a: int, b: int) -> int: return a + b), Array(only._tries).reduce(func(a: int, b: int) -> int: return a + b) + 20, "and what he tried himself")
	for i in q._tries.size():
		if q._style[i] == 0:
			q._tries[i] = Squire.TRIES
	assert_eq(Squire.from_data(q.to_data())._style, q._style, "a full head forgets his own tries first")


## One fight of the CPU's in the player's place, which `looks` sees too; `plays`: against his Squire, and the time it takes is printed.
func _spar(looks: Squire, seed_value: int, plays: bool) -> void:
	var sim := Sim.new(2, seed_value, 3, Tuning.from_file(), null, PackedStringArray(["knight", "knight"]))
	sim.start_left = 0
	var spent := 0
	var most := 0
	var ticks := 0
	while sim.winner() == -1 and ticks < 7200:
		var inputs := PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT), SquireKeep.think(sim, 1) if plays else Bot.think(sim, 1, Bot.Mode.FIGHT)])
		looks.learn(sim, 0)
		if plays:
			var from: int = Time.get_ticks_usec()
			SquireKeep.watch(sim)
			var took: int = Time.get_ticks_usec() - from
			spent += took
			most = maxi(most, took)
		ticks += 1
		sim.step(inputs)
	if plays:
		print("COST spar, both learn: %d us a tick, %d at most, over %d ticks" % [spent / ticks, most, ticks])
		assert_lt(spent / ticks, 1000)
