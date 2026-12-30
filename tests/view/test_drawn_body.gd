extends GutTest
## The body that can be hit is the one on show: Fighter.drawn(), which works from the saved state alone, names the drawing
## that main.gd shows, over real fights of the CPU.

const S := Fighter.State
## What the sim cannot know, or need not: which walk or idle it is (one body for all), a getup out of a tech, a shield that was
## up already, a hold after a pummel; and a double jump cut drawing by drawing (the Ronin's), whose frame it does not keep.
const SAME := {"idle2": "idle", "walk_start": "walk", "walk_stop": "idle", "dash_stop": "idle", "walk_slow": "walk", "walk_middle": "walk", "jump_back": "jump", "skid2": "skid", "skid_run": "run", "double_jump": "jump"}
const SKIP: Array = [S.SHIELD, S.SHIELD_STUN, S.GRAB_HOLD, S.HELD, S.STUCK, S.OUT, S.RESPAWN, S.GETUP, S.GETUP_ROLL_F, S.GETUP_ROLL_B]


## Known gaps, too: the Ronin has no body for his jump off a head, and a rise that goes on after a move with no jump left
## is drawn as a jump and hit as the double jump (the sim does not keep which it is).
const GAPS: Array = [["footstool_jump", "jump"], ["jump", "double_jump"]]


func test_the_sim_and_the_picture_have_the_same_drawing() -> void:
	for picks: Array in [["knight", "chief", "huscarl", "monk"], ["shinobi", "monk", "knight", "celtic_champion"], ["medjay", "chief", "jaguar", "huscarl"]]:
		var game: Node2D = load("res://view/main.tscn").instantiate()
		add_child_autofree(game)
		game.count = 4
		game.picks = PackedStringArray(picks)
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var seen := {}
		var bad := {}
		for k in 2400:
			var row := PackedInt32Array()
			for i in 4:
				row.append(Bot.think(sim, i, Bot.Mode.FIGHT))
			sim.step(row)
			if sim.winner() >= 0 or sim.finish_left > 0:
				break
			for i in 4:
				var f: Fighter = sim.fighters[i]
				if f.state == S.OUT:
					continue
				var a: Array = game._anim(i, f)  # every frame: it remembers the state before
				if f.state in SKIP or f._body == null or (f.state in [S.IDLE, S.WALK] and f.state_frame == 0):  # that one tick the drawing before may stay up
					continue
				var d: Array = f.drawn()
				if d.is_empty() or not f._body.has(d[0]):
					continue
				seen[d[0]] = true
				var b: Boxes.Anim = f._body.anims[d[0]]
				var same: bool = d[0] in [a[0], SAME.get(a[0], a[0])] and (b.steady or FramePlayer.frame_at(game.frames[i].anims[a[0]], int(a[1])) == f._body.cell(d[0], d[1])) and a[2] == d[2]
				if not same and not [a[0], d[0]] in GAPS:
					bad["%s %s: drawn %s, hit as %s" % [picks[i], S.keys()[f.state], a.slice(0, 3), d]] = true
		assert_gt(seen.size(), 25, "%s: enough was seen" % [picks])
		assert_true(bad.size() == 0, "\n".join(PackedStringArray(bad.keys().slice(0, 40))))


## The game itself plays with the drawn bodies; without the switch he is the column again.
func test_the_switch() -> void:
	var tuning := Tuning.from_file()
	assert_eq(tuning.drawn_bodies, 1)
	var sim := Sim.new(2, 1, 3, tuning, null, PackedStringArray(["knight", "gladiator"]))
	var f: Fighter = sim.fighters[0]
	assert_ne(f.hurtboxes(), f.column())
	assert_eq(sim.fighters[1].hurtboxes(), sim.fighters[1].column(), "nobody has cut him yet")
	f._t.drawn_bodies = 0
	assert_eq(f.hurtboxes(), f.column())


## The same body after a rewind, and facing left the mirror of facing right.
func test_the_body_is_a_mirror_and_survives_a_rewind() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray(["chief", "monk"]))
	sim.start_left = 0
	for k in 300:
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT), Bot.think(sim, 1, Bot.Mode.FIGHT)]))
		var f: Fighter = sim.fighters[k % 2]
		var rows := f.hurtboxes()
		var keep := sim.save_state()
		sim.load_state(keep)
		assert_eq(f.hurtboxes(), rows)
		if f.ledge < 0 and f.state in [S.IDLE, S.ATTACK, S.AIR_ATTACK, S.SPECIAL, S.AIR]:
			f.facing = -f.facing
			var turned := f.hurtboxes()
			for n in rows.size():
				assert_eq([turned[n][0] - f.x, turned[n][1], turned[n][2] - f.x, turned[n][3], turned[n][4]],
						[f.x - rows[n][0], rows[n][1], f.x - rows[n][2], rows[n][3], rows[n][4]])
			f.facing = -f.facing
