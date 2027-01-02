extends SceneTree
## Stills: the home screen, Squire Conquest's page, the hundred best, the tower with its heads on the move, a fight lost and one won.
var game: Node

class Line:
	extends SquireClimb
	var all_: Array = []  # the whole tower, the highest first
	func _init() -> void:
		super("wss://none.invalid")
		var who: PackedStringArray = Ladder.roster()
		for k in range(1, 131):
			all_.append({"id": k if k % 4 else -k, "fighter": who[k * 5 % who.size()], "level": maxi(50 - k / 3, 1), "rating": 2150 - 9 * k, "name": "Player%d" % k if k % 4 else "", "card": {}, "alt": k % 3, "won": 140 - k, "lost": 20 + k / 2})
		all_[12] = {"id": 999, "fighter": "knight", "level": 12, "rating": 2033, "name": "", "card": {}, "alt": 0, "won": 4, "lost": 2}
	func _process(_d: float) -> void:
		pass
	func place() -> int:
		return all_.find_custom(func(f: Dictionary) -> bool: return f.id == 999)
	func _swap(a: int, b: int) -> void:
		var x: Dictionary = all_[a]
		all_[a] = all_[b]
		all_[b] = x
	func _ask(what: String, more := {}) -> void:
		_doing = what
		print("CLIMB asks ", what, " ", more)
		var at: int = place()
		var d := {"all": all_.size(), "rev": 1}
		if what == "result":
			_swap(at, at - 1 if more.won else at + 1)
			d["moved"] = {"from": at + 1, "to": place() + 1}
			at = place()
		var next: Dictionary = all_[at - 1]
		if what == "start":
			var his := Squire.new(next.fighter)
			his.learned = 5 * (next.level - 1) * (next.level - 1)
			d["ticket"] = "t"
			d["foe"] = next.merged({"data": "" if next.id < 0 else JSON.stringify(his.to_data())})
		d["me"] = all_[at].merged({"place": at + 1, "rev": 1, "held": 4, "fell": 2})
		d["from"] = more.get("from", maxi(at - 14, 0))
		d["next"] = next.id
		d["floors"] = all_.slice(d["from"], d["from"] + more.get("count", 20))
		get_tree().create_timer(0.3).timeout.connect(_take_answer.bind(d))

func _init() -> void:
	_run()

func _shot(name: String, frames := 60) -> void:
	for k in frames:
		await process_frame
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)
	print("CLIMB shot ", name, " versus ", game.versus)

## The tower, by its own clock.
func _tower(name: String, ticks: Callable) -> void:
	for k in 1500:
		await process_frame
		if game.versus is TowerScreen and game.versus._t >= ticks.call(game.versus):
			break
	await _shot(name, 1)

func _fight(loser: int) -> void:
	game.versus._go()
	for k in 600:
		await process_frame
		if game.versus is SquireVersus:
			break
	await _shot("versus_%d" % loser, 60)
	game.versus.done.emit()
	await _shot("fight_%d" % loser, 200)
	game.sim.fighters[loser].lives = 0
	for k in 900:
		await process_frame
		if game.results != null:
			break
	await _shot("results_%d" % loser, 150)
	game._next_match()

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
	SquireKeep.choose("knight")
	var q: Squire = SquireKeep.mine()
	q.learned = 700
	q.stood = Vector3i(16, 1, 1)
	var line := Line.new()
	SquireClimb.now = line
	root.add_child(line)
	for k in range(5, 20):
		q.seen[line.all_[k].id] = k + 1
	q.seen[999] = 16  # he was three floors lower, and two above him have changed places
	q.seen[line.all_[13].id] = 13
	q.seen[line.all_[14].id] = 14
	q.seen[line.all_[15].id] = 15
	q.seen[line.all_[11].id] = 11
	q.seen[line.all_[10].id] = 12
	game._open_menu("Squire Conquest")
	await _shot("1_home", 90)
	var page := ClimbScreen.new()
	page.play.connect(game._solo)
	Menu.over(game.menu, page)
	await _shot("2_page")
	var top := TopScreen.new()
	Menu.over(page, top)
	await _shot("3_top100", 90)
	top._go_back()
	await _shot("3b_back", 10)
	page._climb()
	await _tower("4_slide", func(t: TowerScreen) -> int: return t._land + 20)
	await _tower("5_tower", func(t: TowerScreen) -> int: return t._come + 60)
	await _fight(0)
	await _tower("6_fall_sets_off", func(t: TowerScreen) -> int: return 15)
	await _tower("6_fall_way", func(t: TowerScreen) -> int: return (TowerScreen.DOWN.x + t._land) / 2)
	await _tower("6_fall_slide", func(t: TowerScreen) -> int: return t._land + 20)
	await _tower("6_fall_there", func(t: TowerScreen) -> int: return t._come + 60)
	await _fight(1)
	await _tower("7_win_way", func(t: TowerScreen) -> int: return (TowerScreen.CLIMB + t._land) / 2)
	await _tower("7_win_slide", func(t: TowerScreen) -> int: return t._land + 20)
	await _tower("7_win_there", func(t: TowerScreen) -> int: return t._come + 60)
	quit()
