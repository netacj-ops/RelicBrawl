extends GutTest
## Squire Conquest's line to the server (view/squire_climb.gd), without one: what it does with answers, good and bad.


class Line:
	extends SquireClimb
	var asked: Array = []

	func _init() -> void:
		super("wss://none.invalid")

	func _ask(what: String, more := {}) -> void:
		_doing = what
		asked.append([what, more])


var line: Line
var _path := ""


func before_each() -> void:
	_path = SquireKeep.path
	SquireKeep.path = ""
	SquireKeep.load_file()
	SquireKeep.choose("knight")
	line = Line.new()
	add_child_autofree(line)
	line.set_process(false)
	SquireClimb.now = line


func after_each() -> void:
	SquireClimb.on = false
	SquireClimb.now = null
	SquireKeep.path = _path
	SquireKeep.load_file()


static func floor_of(id: int, name := "") -> Dictionary:
	return {"id": id, "fighter": "monk", "level": 7, "rating": 1500.0 - id, "name": name, "card": {}, "alt": 1, "won": 3, "lost": 2}


## The answer of a tower of 30, seen from `place`.
static func answer(place: int) -> Dictionary:
	return {"me": {"id": 99, "place": place, "rating": 1200, "rev": 4, "held": 4, "fell": 2}, "all": 30, "from": place - 6, "next": place - 1,
		"floors": range(place - 5, place + 5).map(func(k: int) -> Dictionary: return floor_of(k, "Foe%d" % k))}


func test_a_won_fight_from_the_page_to_the_next_floor() -> void:
	SquireKeep.mine().stood = Vector3i(15, 1, 1)
	line.look()
	line._take_answer(answer(12))
	assert_eq([line.above(), line.foe.id, line.foe.name, line.away], [11, 11, "Foe11", Vector3i(3, 3, 1)])
	assert_eq(SquireClimb.heading(11), "11 Squires to the top")
	assert_eq(SquireClimb.heading(1), "1 Squire to the top")
	assert_eq(SquireClimb.heading(0), "Top of the world")
	SquireClimb.on = true
	assert_eq(line.setup()["picks"], PackedStringArray(["knight", "monk"]))
	line.start()
	var his := Squire.new("monk")
	his.learned = 400
	line._take_answer(answer(12).merged({"ticket": "t1", "foe": floor_of(11, "Foe11").merged({"data": JSON.stringify(his.to_data())})}))
	assert_true(line.called() and not line.other)
	assert_eq(line.table.learned, 400)
	line.started()
	line.finish(true)
	assert_eq(line.asked[-1], ["result", {"ticket": "t1", "won": true}])
	line._take_answer(answer(11).merged({"moved": {"from": 12, "to": 11, "points": 9}}))
	assert_eq(line.news(), "Up 1 floor      10 Squires to the top")
	var tower: Dictionary = line.tower()
	assert_eq([tower.by, tower.was, tower.above, tower.old[line.painted() - 1], tower.up], [1, 11, 10, "monk", 1])
	assert_true(line.painted() >= SquireClimb.LOW)


func test_a_strangers_bad_name_is_not_shown() -> void:
	assert_eq(SquireClimb._checked(floor_of(5, "H1tler"), 1)["name"], "")
	assert_eq(SquireClimb._checked(floor_of(5, "Raccoon"), 1)["name"], "Raccoon")


func test_leaving_is_losing_but_only_from_the_cards_on() -> void:
	line.look()
	line._take_answer(answer(12))
	SquireClimb.on = true
	line.setup()
	line.start()
	line._take_answer(answer(12).merged({"ticket": "t2", "foe": floor_of(11).merged({"data": ""})}))
	assert_eq(line.table.level(), 7, "nobody's table: the CPU of his level")
	line.leave()
	assert_eq(line.asked[-1][0], "start", "the ticket is kept")
	SquireClimb.on = true
	line.start()
	assert_true(line.called())
	line.started()
	line.leave()
	assert_eq(line.asked[-1], ["result", {"ticket": "t2", "won": false}])
	line._take_answer({"error": "no line"})
	line.look()
	assert_eq(line.asked[-1], ["result", {"ticket": "t2", "won": false}], "not heard: told again first")


func test_a_background_answer_keeps_the_news_for_his_visit() -> void:
	SquireKeep.mine().stood = Vector3i(15, 1, 1)
	line._ask("page")
	line._take_answer(answer(12))
	assert_eq(SquireKeep.mine().stood.x, 15)


func test_bad_answers_are_refused() -> void:
	line.look()
	line._take_answer(answer(12).merged({"floors": [7, {"fighter": "nobody"}, {"fighter": "monk", "level": 9000, "name": "<b>x</b>", "alt": 77, "won": -4, "card": 3}], "from": 10}, true))
	assert_eq(line.floors.size(), 1)
	var f: Dictionary = line.floors[0]
	assert_true(f.level <= Squire.MAX_LEVEL and f.alt < MatchRules.SEATS and f.won == 0 and not "<" in f.name)
	line._take_answer({"me": 4})
	assert_ne(line.said, "")
	line.start()
	line._take_answer({"error": "Squire Conquest rests until tomorrow"})
	assert_false(line.called())
	assert_eq(line.said, "Squire Conquest rests until tomorrow")


func test_a_newer_one_from_his_other_device_is_taken() -> void:
	var newer := Squire.new("ronin")
	newer.learned = 90
	line.look()
	line._take_answer(answer(12).merged({"newer": JSON.stringify(newer.to_data())}))
	assert_eq([SquireKeep.mine().fighter, SquireKeep.mine().rev], ["ronin", 4])
	line._ask("page")
	line._take_answer(answer(12).merged({"newer": "{\"v\":"}))
	assert_eq(SquireKeep.mine().fighter, "ronin")


func test_the_heads_slide_from_where_he_last_saw_them() -> void:
	SquireKeep.mine().seen = {10: 11, 11: 10}
	line.look()
	line._take_answer(answer(12))
	var at: int = line.painted()
	var tower: Dictionary = line.tower()
	assert_eq(tower.slides, {at: at + 1, at + 1: at}, "the two changed places")
	assert_eq(tower.mine, at - 1)
	assert_eq(tower.fresh, [], "nobody else was known, and their floors were free")
	assert_eq(SquireKeep.mine().seen[11], 11)
	assert_eq(line.tower().slides, {}, "once")


func test_the_hundred_best_leave_his_floors_alone() -> void:
	line.look()
	line._take_answer(answer(12))
	var foe: Dictionary = line.foe
	var page := TopScreen.new()
	add_child_autofree(page)
	assert_eq(line.asked[-1], ["page", {"from": 0, "count": 100}])
	var d: Dictionary = answer(12)
	d["from"] = 0
	d["floors"] = range(1, 31).map(func(k: int) -> Dictionary: return floor_of(99 if k == 12 else k))
	line._take_answer(d)
	assert_eq([line.best.size(), line.foe, line.floors[0].place], [30, foe, 7])
	assert_eq([page.lines.size(), page.pages.size(), page.chosen], [30, 3, 11], "it opens on his own")
