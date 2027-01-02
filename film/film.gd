extends SceneTree
## Stills: Squire Conquest from its page to the next floor, with a pretend server.
var game: Node

class Line:
	extends SquireClimb
	var place := 13
	func _init() -> void:
		super("wss://none.invalid")
	func _process(_d: float) -> void:
		pass
	func _one(k: int) -> Dictionary:
		var who: PackedStringArray = Ladder.roster()
		return {"id": k if k % 4 else -1 - k / 4, "fighter": who[k * 5 % who.size()], "level": maxi(30 - k, 1), "rating": 2000 - 30 * k, "name": "Player%d" % k if k % 4 else "", "card": {}, "alt": k % 3, "won": 20 - k / 2, "lost": k}
	func _ask(what: String, more := {}) -> void:
		_doing = what
		print("CLIMB asks ", what, " ", more)
		var d := {"all": 40, "rev": 1}
		if what == "result":
			var to: int = place - 1 if more.won else place + 1
			d["moved"] = {"from": place, "to": to}
			place = to
		if what == "start":
			var his := Squire.new(_one(place - 1).fighter)
			his.learned = 2400
			d["ticket"] = "t"
			d["foe"] = _one(place - 1).merged({"data": JSON.stringify(his.to_data())})
		d["me"] = {"place": place, "rating": 1600, "rev": 1, "held": 4, "fell": 2}
		d["from"] = maxi(place - 15, 0)
		d["next"] = _one(place - 1).id
		d["floors"] = range(d["from"] + 1, d["from"] + 21).map(_one)
		get_tree().create_timer(0.3).timeout.connect(_take_answer.bind(d))

func _init() -> void:
	_run()

func _shot(name: String, frames := 60) -> void:
	for k in frames:
		await process_frame
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)
	print("CLIMB shot ", name, " versus ", game.versus)

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	game.splash = true
	root.add_child(game)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DrawSize.held = true
	DrawSize.low = false
	for k in 30:
		await process_frame
	game._open_menu()
	SquireKeep.choose("knight")
	SquireKeep.mine().learned = 700
	SquireKeep.mine().stood = Vector3i(16, 1, 1)
	SquireClimb.now = Line.new()
	root.add_child(SquireClimb.now)
	var s := SquireScreen.new()
	Menu.over(game.menu, s)
	await _shot("1_squire")
	var page := ClimbScreen.new()
	page.play.connect(game._solo)
	Menu.over(s, page)
	await _shot("2_page")
	page._climb()
	await _shot("3_tower", 420)
	game.versus._go()
	await _shot("4_versus", 110)
	game.versus.done.emit()
	await _shot("5_fight", 200)
	game.sim.fighters[1].lives = 0
	for k in 900:
		await process_frame
		if game.results != null:
			break
	await _shot("6_results", 150)
	game._next_match()
	await _shot("7_up", 30)
	await _shot("8_arrived", 420)
	quit()
