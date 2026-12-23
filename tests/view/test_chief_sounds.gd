extends GutTest
## The Warchief's sounds (view/effects.gd _blows(), CUES): every blow has its swing the frame before it can hit, each once,
## also after a rollback, and his coup, counter, axe back and axe gone are heard.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB

class Ear extends Sfx:
	var heard: Array = []  # [slot, fighter, sim frame]

	func play(slot: String, who: int, frame: int, _x: float, _db := 0.0, _pitch := 1.0) -> void:
		heard.append([slot, who, frame])

var game: Node2D
var ear: Ear


func _fight(x0 := 200, x1 := 420, names := ["chief", "gladiator"]) -> void:
	game = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game.set_physics_process(false)
	game.count = 2
	game.picks = PackedStringArray(names + ["gladiator", "gladiator"])
	game._restart()
	game.sim.start_left = 0
	ear = Ear.new()
	game.effects.sound.queue_free()
	game.effects.sound = ear
	game.effects.add_child(ear)
	for i in 2:
		var f: Fighter = game.sim.fighters[i]
		f.spawn(0, 0)
		f.x = [x0, x1][i] * SUB
		f.y = game.sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 else -1
	_step()


func _step(a := N, frames := 1) -> void:
	for k in frames:
		game.sim.step(PackedInt32Array([a, N]))
		game._after_step()


func _me() -> Fighter:
	return game.sim.fighters[0]


func _slots() -> Array:
	return ear.heard.map(func(h: Array) -> String: return h[0])


func _kinds() -> Array:
	return game.effects._fx.map(func(e: Dictionary) -> String: return e.kind)


## Starts his move `id` where he stands, or in the air when it is an aerial or a file entry that needs it.
func _start(id: int) -> void:
	var f := _me()
	if id >= Moves.NAMES.size():
		f._start_special(id)
	elif Moves.NAME_KINDS[id] == Moves.Kind.AERIAL:
		f.y -= 90 * SUB
		f.ground = -1
		f._start_air_attack(id) if f.has_method("_start_air_attack") else f._start_attack(id, 1)
		f.state = S.AIR_ATTACK
	else:
		f._start_attack(id, 1)


func test_every_blow_is_heard_the_frame_before_it_can_hit() -> void:
	_fight()
	var moves: Moves = _me()._moves
	for id in moves.list.size():
		var mv: Moves.Move = moves.get_move(id)
		if mv == null or mv.name in ["axe", "uspecial", "pummel", "bounce"] or not mv.hitboxes.any(func(h: Moves.Hitbox) -> bool: return not h.ghost):
			continue  # the axe is thrown by nspecial; the vulture's wing beats are heard too; the bounce strikes from its first frame
		_fight()
		_start(id)
		var want := {}
		var last := -9
		for h in mv.hitboxes:
			if not h.ghost and h.first > last + 1:
				want[h.first - 1] = true
			last = maxi(last, h.last if not h.ghost else last)
		for f in mv.rehit:
			want[f - 1] = true
		var got := {}
		for k in mv.len:
			var n := ear.heard.size()
			_step()
			for h: Array in ear.heard.slice(n):
				if h[0].begins_with("whiff") and _me().move == id:
					got[_me().state_frame] = true
		assert_eq(got.keys(), want.keys(), mv.name)


func test_a_held_smash_swings_once_it_is_let_go_and_gleams_while_it_is_held() -> void:
	_fight()
	var hold := InputFrame.pack(InputFrame.ATTACK, 0, 0)
	_start(Moves.NAMES.find("fsmash"))
	_step(hold, 50)
	assert_true(_me().charging())
	assert_false(_slots().has("whiff_heavy"), "still held")
	assert_true(_kinds().has("shield_twinkle"), "the gleam on a blade")
	_step(N, 40)
	assert_eq(_slots().count("whiff_heavy"), 2, "two blows, two swings")


## Online the frames are stepped again in one tick: the same step shown twice is heard once, and a press that shows up
## `late` frames into his move still has its swing.
func test_a_rollback_neither_doubles_nor_drops_a_swing() -> void:
	for late in [1, 4, 7]:
		for row: Array in [["jab1", "whiff_light", 1], ["fsmash", "whiff_heavy", 2]]:
			_fight()
			_start(Moves.NAMES.find(row[0]))
			for k in late:
				game.sim.step(PackedInt32Array([N, N]))  # not shown
			for k in 45:
				_step()
				game.effects.step([] as Array[Dictionary], game.sim.fighters, game.sim.frame)
			assert_eq(_slots().count(row[1]), row[2], "%s, %d late: %s" % [row[0], late, ear.heard])


func test_coup_counter_axe_back_and_axe_gone_are_heard() -> void:
	_fight()
	var at := {x = _me().x, y = _me().y - 20 * SUB}
	for row: Array in [["coup", "footstool"], ["counter", "parry"], ["shot_back", "grab"], ["shot_end", "whiff_light"]]:
		ear.heard.clear()
		game.effects._fx.clear()
		game.effects.step([{type = row[0], player = 0, target = 1, x = at.x, y = at.y}] as Array[Dictionary], game.sim.fighters, game.sim.frame)
		assert_eq(_slots(), [row[1]], row[0])
		assert_eq(_kinds().size(), 0 if row[0] == "shot_end" else 1, row[0] + ": its sheet")
	ear.heard.clear()
	game.effects.step([{type = "shot_end", player = 0, x = at.x, y = game.sim.stage.floor_y + SUB}] as Array[Dictionary], game.sim.fighters, game.sim.frame)
	assert_eq(_slots(), ["clank"], "stuck in the floor")


## The ball strikes like any blow and earns the coup besides; the bounce is heard and leaves its ring on the floor.
func test_the_wind_ball_is_heard() -> void:
	_fight(200, 240)
	_start(_me()._moves.names.find("sspecial"))
	_step(N, 40)
	assert_gt(_me().coup, 0, "it struck")
	assert_true(_slots().has("footstool") and _slots().has("whiff_heavy"))
	_fight(200, 420)
	_me().y -= 60 * SUB
	_me().ground = -1
	_start(_me()._moves.names.find("sspecial"))
	for k in 90:
		if _me().move == _me()._moves.names.find("bounce"):
			break
		_step()
	_step()
	assert_eq(_slots().count("thump"), 1, "the floor")