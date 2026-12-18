extends GutTest
## The Gladiator's down smash front hit is not punishable on hit (stream kt). Measured the way
## tools/art/fighter_check/check.gd and test_content.gd measure it.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const FLOOR := 200


func _fight(names: Array, d: int, victim_x: int) -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.new(), null, PackedStringArray(names))
	sim.fighters[0].spawn(victim_x - d, FLOOR)
	sim.fighters[1].spawn(victim_x, FLOOR)
	for f in sim.fighters:
		f.facing = 1
	for i in 10:
		sim.step(PackedInt32Array([N, N]))
	return sim


## The attacker starts the ground move on the next step.
static func _begin(f: Fighter, name: String) -> void:
	f.state = S.ATTACK
	f.move = Moves.id_of(name)
	f.state_frame = -1
	f.charge = 0
	f.hit_mask = 0


static func _victim_event(sim: Sim, type: String) -> Dictionary:
	for e in sim.events:
		if e.type == type and e.get("target", e.get("player")) == 1:
			return e
	return {}


## test_content.gd's target 4 with the light Ronin as the victim: the Gladiator's down smash front hit at 0 % from the
## nearest distance. The Ronin holds Attack from the hit on; he must not land it before the Gladiator is free.
func test_the_gladiator_down_smash_front_hit_is_not_punishable_on_a_ronin() -> void:
	var id := Moves.id_of("dsmash")
	# K as fighter_check.gd counts it from the victim's own moves: his jab's first frame and reach, his fastest aerial
	var ronin := Moves.from_file(Sim.MOVES_DIR + "katana.json")
	var jab_from := 99
	var jab_reach := 0
	var air_from := 99
	for h in ronin.get_move(Moves.id_of("jab1")).hitboxes:
		jab_from = mini(jab_from, h.first)
		jab_reach = maxi(jab_reach, maxi(h.x, h.x2) + h.r + 5)
	for mv in ronin.list:
		if mv.kind == Moves.Kind.AERIAL:
			for h in mv.hitboxes:
				air_from = mini(air_from, h.first)
	for d in range(0, 40):
		var sim := _fight(["gladiator", "ronin"], d, 200 + d)
		var att: Fighter = sim.fighters[0]
		var vic: Fighter = sim.fighters[1]
		_begin(att, "dsmash")
		var a := -1
		var v := -1
		var k := 0
		var hit_n := -1
		for step in range(1, 601):
			var began: int = vic.state
			var began_stun: int = vic.stun
			sim.step(PackedInt32Array([N, InputFrame.pack(InputFrame.ATTACK, 0, 0) if a > 0 else N]))
			if a < 0:
				var hit := _victim_event(sim, "hit")
				if not hit.is_empty():
					hit_n = int(hit.n)
					a = step + att.hitlag + att._moves.get_move(id).iasa_hit - att.state_frame
				elif not att.attacking():
					break
			elif v < 0 and (vic.state == S.ATTACK or vic.state == S.AIR_ATTACK or (vic.state == S.LANDING
					and (began == S.TUMBLE or (began == S.HITSTUN and began_stun == 0)))):
				v = step
				var g: int = absi(vic.x - att.x) / SUB
				k = air_from + 1 if vic.state == S.AIR_ATTACK or vic.state == S.LANDING else jab_from + 1 + (maxi(g - jab_reach, 0) + 3) / 4
			if v > 0 and step >= a:
				break
		if hit_n != 0:
			continue  # the front hit is not the first hit from here
		assert_gt(v, 0, "the Ronin acted")
		assert_gt(k, a - v, "from %d px the Ronin acts %d frames before the Gladiator is free and needs %d" % [d, a - v, k])
		return
	fail_test("the front hit never landed first")
