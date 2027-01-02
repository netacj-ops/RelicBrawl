extends GutTest
## view/packs.gd, title first on the web: a fighter whose pack is still on its way is known as missing, is drawn as
## nothing (never as another fighter), cannot be picked, and the words for the wait fit the pixel font.


func after_each() -> void:
	Packs.on = false
	Packs.stalled = false
	Packs.came = 0
	Packs.gone = false
	Packs.waits = ""
	Packs._packs = {}
	Packs._here = {}
	Packs._tried = {}


func _on_the_way() -> void:
	Packs._looked = true
	assert_eq(Packs.take({"packs": {"fighter/monk": [1000.0, 250.0, 0.0, "/tmp/none.pck"]}, "stalled": false, "gone": false}), PackedStringArray())


func test_off_every_fighter_is_here() -> void:
	Packs._looked = true
	assert_false(Packs.missing("monk"))
	assert_eq(Packs.words(PackedStringArray(["monk"])), "")
	assert_false(FramePlayer.new("monk").anims.is_empty())


func test_a_fighter_on_his_way_is_missing_and_drawn_as_nobody() -> void:
	_on_the_way()
	assert_true(Packs.missing("monk"))
	assert_false(Packs.missing("chief"), "one with no pack of his own is in the first pack")
	assert_eq(Packs.late(PackedStringArray(["monk", "chief", "monk"])), PackedStringArray(["monk"]))
	var drawn := FramePlayer.new("monk")
	assert_eq(drawn.warrior, "monk")
	assert_true(drawn.anims.is_empty(), "nothing of his is read, and nobody stands in for him")
	assert_false(drawn.play("idle", 0))
	drawn.free()


## The profile page opened before its fighter was downloaded: he comes onto the page and the card without opening it again.
func test_a_page_and_a_card_opened_too_early_get_their_fighter() -> void:
	_on_the_way()
	var page := MapScreen.new(true, "monk", 700.0)
	add_child_autofree(page)
	var card := PlayerCard.new({"fighter": "monk"}, "A", Vector2(640, 112))
	add_child_autofree(card)
	var swap := {"from": PackedVector3Array([Vector3.ONE]), "to": PackedVector3Array([Vector3.ZERO])}
	page._man.set_alt(swap)
	page._process(0.1)
	card._process(0.1)
	assert_true(page._man.anims.is_empty(), "still on his way")
	assert_eq(card._man.warrior, "monk")
	assert_true(card._man.anims.is_empty())
	Packs._here["fighter/monk"] = true
	for _k in 3:
		page._process(0.1)
		card._process(0.1)
	assert_false(page._man.anims.is_empty(), "on the page")
	assert_eq(page._man.alt, swap, "in his colour")
	assert_false(card._man.anims.is_empty(), "on the card")
	assert_eq(card._clip.get_child_count(), 1)
	assert_ne(page._man.shown, [], "and drawn")


func test_the_words_fit_the_pixel_font() -> void:
	_on_the_way()
	var who := PackedStringArray(["monk"])
	assert_eq(Packs.words(who), "LOADING 25 OF 100")
	Packs.stalled = true
	assert_string_contains(Packs.words(who), "NO CONNECTION")
	Packs.gone = true
	assert_string_contains(Packs.words(who), "REFRESH")
	for text: String in [Packs.words(who), "LOADING 25 OF 100", "NO CONNECTION: IT GOES ON BY ITSELF, 25 OF 100"]:
		for letter in text:
			assert_true(letter in FighterSelect.PIXELS, "the pixel font has '%s'" % letter)


func test_he_cannot_be_picked_and_a_cpu_takes_one_who_is_here() -> void:
	_on_the_way()
	var picks := PackedStringArray(["monk", "monk", "monk", "monk"])
	var select := FighterSelect.new(picks, func() -> Array[bool]: return [false, true])
	add_child_autofree(select)
	select._refresh()
	assert_ne(select._ids[select.cursor[1]], "monk", "the CPU plays one who is here")
	select._at[0] = select._slot_of(select._ids.find("monk"))
	assert_false(select.drop(0), "the chip does not go down on him")
	for n in 40:
		assert_ne(select._ids[select._any()], "monk")


## The owner: "I don't like the numbers on the fighter select screen under the icons". The face itself fills with colour.
func test_his_face_gets_its_colours_as_he_comes_in() -> void:
	_on_the_way()
	var select := FighterSelect.new(PackedStringArray(["monk", "chief"]), func() -> Array[bool]: return [false, true])
	add_child_autofree(select)
	var monk: int = select._grid.find("monk")
	assert_eq([select._in[monk], select._in[select._grid.find("chief")]], [0.25, 1.0])
	select._at[0] = monk
	select.cursor[0] = select._ids.find("monk")
	assert_eq(select._soon(0), "LOADING", "and no number at the seat")
	Packs._packs["fighter/monk"][1] = 1000.0
	assert_almost_eq(select._fetched(monk), 0.9, 0.001, "not all of it before he can be picked")
	Packs._here["fighter/monk"] = true
	select._shine(false)
	assert_between(select._in[monk], 0.26, 0.5, "no jump")
	for k in 200:
		select._shine(false)
	assert_eq(select._in[monk], 1.0, "then he is simply there")


## The engine's list of packed files has no lock: a pack is mounted only while no thread reads (view/ahead.gd, the title).
func test_no_thread_reads_while_a_pack_is_mounted() -> void:
	var file := "user://test_mount.pck"
	var packer := PCKPacker.new()
	assert_eq(packer.pck_start(file), OK)
	packer.add_file("res://test_mount.txt", "res://content/tips.json")
	assert_eq(packer.flush(), OK)
	var state := {"packs": {"fighter/test_mount": [1.0, 1.0, 1.0, file]}}
	TitleScreen.reading = true
	assert_eq(Packs.take(state), PackedStringArray(), "the title reads: not now")
	assert_false(Packs._tried.has("fighter/test_mount"), "but at a later look")
	TitleScreen.reading = false
	var path := "res://art/ui/arena/fx/gate_dust.png"
	assert_eq(ResourceLoader.load_threaded_request(path), OK)
	Ahead._asked[path] = true
	assert_eq(Packs.take(state), PackedStringArray(["test_mount"]))
	assert_eq(Ahead._asked, {}, "the reader is done before the mounting")
	assert_true(Ahead.come(path), "and his file is there")
	DirAccess.remove_absolute(file)


## The select's night comes behind the title: still till then, in its place as it arrives.
func test_the_camp_is_still_until_its_sounds_are_here() -> void:
	Packs._looked = true
	Packs.take({"packs": {CampSound.PACK: [1000.0, 250.0, 0.0, "/tmp/none.pck"]}})
	var had: Dictionary = CampSound._streams.duplicate()
	CampSound._streams.clear()
	var select := FighterSelect.new(PackedStringArray(["monk", "chief"]), func() -> Array[bool]: return [false, true])
	add_child_autofree(select)
	assert_false(CampSound.warm_next(), "nothing to read yet, and nothing taken for missing")
	assert_eq(CampSound._streams, {})
	var night := CampSound.new(select)
	add_child_autofree(night)
	for k in 3:
		night._physics_process(0.02)
	assert_true(night._beds.all(func(p: AudioStreamPlayer) -> bool: return p.stream == null))
	Packs._here[CampSound.PACK] = true
	for k in 12:
		night._physics_process(0.02)
	assert_false(night._late)
	assert_eq(CampSound._streams.size(), CampSound.LOOPS.size() + CampSound.RARE.size(), "all looked for now")
	CampSound._streams = had


## A room's host is told how far a loading friend is (NetGame.progress): the page's count of bytes reaches it, no whole pack needed.
func test_bytes_that_come_in_are_progress_to_the_room() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._go_online("test", LoopbackTransport.new(LoopbackTransport.hub(5, 0, 0, 0), 1))
	Packs._looked = true
	var state := {"packs": {"fighter/" + game.net.fighter: [1000.0, 0.0, 0.0, "/tmp/none.pck"]}, "came": 100.0}
	Packs.take(state)
	game._warm_some()
	var before: int = game.net.progress
	assert_true(game.net.loading, "his pack is still on its way")
	state.came = 130.0
	Packs.take(state)
	game._warm_some()
	assert_eq(game.net.progress - before, 30)
	game.net.leave()
	await wait_process_frames(1)


## A fighter's own sounds come in a few at a time, and only files that are there are asked for: thousands of lookups held the web title for seconds.
func test_a_fighters_sounds_are_read_a_few_at_a_time() -> void:
	var sound: Sfx = autofree(Sfx.new())
	assert_false(sound.bring(5), "nothing asked for")
	sound.read_own("monk")
	while sound.bring(5):
		pass
	assert_eq(sound._due.size(), 0)
	for slot: String in Sfx.SLOTS:
		assert_eq(sound.takes.has(slot), ResourceLoader.exists("%s%s_0.wav" % [Sfx.DIR, slot]) or ResourceLoader.exists("%s%s_0.wav" % [Sfx.OWN_DIR, slot]), slot)
