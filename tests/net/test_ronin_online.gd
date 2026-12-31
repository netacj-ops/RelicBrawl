extends GutTest
## The new Ronin online: his beam, chain, held dash and plunge played on purpose by two peers over a bad network that goes silent
## for half a second in the middle; and every saved frame goes on the same in a Sim that has seen nothing before it.

const N := InputFrame.NEUTRAL
const SP := InputFrame.SPECIAL
const TICKS := 240
## name, the two places [px, px up], the hits that must be in it (move, how many at least)
const SCENES := [["draw cut", [180, 0], [285, 0], "beam", 1], ["chain", [250, 0], [274, 0], "uspecial_chain", 3],
	["dash", [180, 0], [270, 0], "sspecial", 1], ["plunge", [240, 150], [240, 0], "dspecial_air", 1]]


static func _press(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


## What the Ronin (p 0) and the struck one hold on frame f of a scene.
static func _keys(scene: String, p: int, f: int) -> int:
	if p == 1:
		return _press(0, 90 if f % 40 < 20 else -60, 0) if scene == "chain" and f > 25 else N  # he steers against the drag
	match scene:
		"draw cut":
			return _press(SP) if f in range(5, 70) else N
		"chain":
			return N if f < 5 else (_press(SP, 0, -127) if f < 13 else (_press(SP if f < 35 else 0, 40, -120) if f < 60 else N))
		"dash":
			return _press(SP, 127) if f in range(5, 45) else N
		_:
			return _press(SP, 0, 127) if f == 5 or (f > 40 and f % 12 == 0) else N
	return N


static func _sim(scene: Array, foe: String) -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray(["ronin", foe]))
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = int(scene[1 + i][0]) * Fighter.SUB
		f.y = sim.stage.floor_y - int(scene[1 + i][1]) * Fighter.SUB
		f.ground = 0 if scene[1 + i][1] == 0 else -1
		f.state = Fighter.State.IDLE if f.ground == 0 else Fighter.State.AIR
		f.facing = 1 - 2 * i
	return sim


func test_his_specials_are_the_same_on_both_machines() -> void:
	for foe: String in ["ronin", "knight"]:
		for scene: Array in SCENES:
			var at: String = "%s on %s" % [scene[0], foe]
			var hub: Dictionary = LoopbackTransport.hub(11, 4, 3, 150)
			var peers: Array[Rollback] = []
			var nets: Array[LoopbackTransport] = []
			for k in 2:
				peers.append(Rollback.new(_sim(scene, foe), k, 1))
				nets.append(LoopbackTransport.new(hub, k))
			for t in TICKS + 200:
				LoopbackTransport.step(hub)
				var silent: bool = t in range(20, 50)
				for k in 2:
					var r: Rollback = peers[k]
					for m: Array in nets[k].poll():
						if not silent:
							r.read_packet(m[0], m[1])
					if t < TICKS:
						r.tick(_keys(scene[0], k, r.sim.frame))
					else:
						r._resim()
						r._check()
					for other in nets[k].peers():
						nets[k].send(other, r.make_packet(other))
			var last: int = mini(mini(peers[0].confirmed(), peers[1].confirmed()), mini(peers[0].sim.frame, peers[1].sim.frame) - 1)
			assert_gt(last, 150, "%s: it ran" % at)
			for r in peers:
				assert_true(r.desync.is_empty(), "%s: %s" % [at, r.desync])
			assert_gt(peers[0].rollbacks + peers[1].rollbacks, 0, "%s: it rolled back" % at)  # he who sees a foe stand still has guessed right
			var straight := _sim(scene, foe)
			var bounced := false
			var again := false  # the plunge after the bounce
			var states: Array[PackedInt64Array] = [straight.save_state()]
			var inputs: Array[PackedInt32Array] = []
			var struck := 0
			var checks := 0
			for f in last + 1:
				for r in peers:
					if f > 0 and f % Rollback.CHECK_EVERY == 0 and r.sums.has(f):
						checks += 1
						assert_eq(r.sums[f], straight.checksum(), "%s: peer %d, frame %d" % [at, r.local, f])
				inputs.append(PackedInt32Array([peers[0]._inputs[0][f], peers[0]._inputs[1][f]]))
				straight.step(inputs[f])
				states.append(straight.save_state())
				var doing: String = straight.fighters[0]._moves.names[straight.fighters[0].move] if straight.fighters[0].move >= 0 else ""
				bounced = bounced or doing == "dspecial_bounce"
				again = again or (bounced and doing == "dspecial_air")
				for e in straight.events:
					struck += int(e.type == "hit" and e.attacker == 0 and straight.fighters[0]._moves.names[e.move] == scene[3])
			assert_gt(checks, 6, "%s: checks compared" % at)
			assert_gte(struck, scene[4], "%s: %s strikes" % [at, scene[3]])
			assert_true(again or scene[0] != "plunge", "%s: he dives a second time" % at)
			var bad := -1
			for f in range(0, last - 8, 2):
				var fresh := _sim(SCENES[0], foe)
				fresh.load_state(states[f])
				for k in 8:
					fresh.step(inputs[f + k])
				if fresh.save_state() != states[f + 8]:
					bad = f
					break
			assert_eq(bad, -1, "%s: a fresh Sim goes on otherwise from this frame" % at)
			gut.p("RONIN %s: %d frames, %d checks, %d hits of %s, rollbacks %d and %d" % [at, last, checks, struck, scene[3], peers[0].rollbacks, peers[1].rollbacks])
