extends GutTest
## view/doll_anim.gd poses the doll exactly as tools/art/doll.py does, so the art tools' previews are what the
## game draws. The fixture comes from "python tools/art/anim_fixture.py".

const FIXTURE := "res://tests/fixtures/doll_anim.json"
const EPS := 0.01


func _main_part(items: Array) -> Dictionary:
	for item: String in items:
		var man: Dictionary = Doll._json(Doll.PARTS_PATH % [item, item])
		if man.slot == "main":
			return man.parts.main
	return {}


func test_poses_hands_and_trails_match_the_python_tools() -> void:
	var fx: Dictionary = Doll._json(FIXTURE)
	var part := _main_part(fx.items)
	assert_true(part.has("tip"), "the fixture's weapon has a tip")
	var doll := Doll.new(PackedStringArray(fx.items))
	add_child_autofree(doll)
	for c: Dictionary in fx.cases:
		var at := "anim len %d at frame %s" % [int(c.anim["len"]), c.t]
		var s := DollAnim.pose_at(part, c.anim, float(c.t))
		for j: String in c.pose:
			assert_almost_eq(float(s.pose.get(j, 0.0)), float(c.pose[j]), EPS, "%s: %s" % [at, j])
		for j: String in s.pose:
			if not c.pose.has(j):
				assert_almost_eq(float(s.pose[j]), 0.0, EPS, "%s: %s" % [at, j])
		assert_almost_eq(s.root, Vector2(c.root[0], c.root[1]), Vector2(EPS, EPS), at + ": root")
		var hide: Array = s.hide.duplicate()
		hide.sort()
		assert_eq(hide, c.hide, at + ": hidden slots")
		var f := DollAnim.fk(s.pose, s.root)
		assert_almost_eq(f.pos["main"], Vector2(c.main[0], c.main[1]), Vector2(EPS, EPS), at + ": weapon hand")
		assert_almost_eq(f.pos["off"], Vector2(c.off[0], c.off[1]), Vector2(EPS, EPS), at + ": near hand")
		doll.apply(s.pose, s.root)
		for foot: String in c.feet:  # the maths (DollAnim.fk) and the drawn doll (Doll.apply) both put the feet where the tools do
			var want: Array = c.feet[foot]
			var node: Node2D = doll.joints[foot]
			assert_almost_eq(f.pos[foot], Vector2(want[0], want[1]), Vector2(EPS, EPS), "%s: %s ankle" % [at, foot])
			assert_almost_eq(float(f.ang[foot]), float(want[2]), EPS, "%s: %s angle" % [at, foot])
			assert_almost_eq(node.global_position - doll.global_position, Vector2(want[0], want[1]), Vector2(EPS, EPS), "%s: %s drawn ankle" % [at, foot])
			assert_almost_eq(wrapf(node.global_rotation_degrees - float(want[2]), -180.0, 180.0), 0.0, EPS, "%s: %s drawn angle" % [at, foot])
		var quads := DollAnim.trail_quads(part, c.anim, float(c.t))
		assert_eq(quads.size(), int(c.quads), at + ": trail quads")
		if not quads.is_empty():
			for i in 4:
				assert_almost_eq(quads[0].points[i], Vector2(c.quad0[i][0], c.quad0[i][1]), Vector2(EPS, EPS), "%s: trail corner %d" % [at, i])


func test_two_hand_puts_the_near_hand_on_the_grip_when_it_can_reach() -> void:
	var fx: Dictionary = Doll._json(FIXTURE)
	var part := _main_part(fx.items)
	var pose := {"torso": 8.0, "uarm_b": -110.0, "farm_b": -40.0, "main": 30.0}
	var grip: Vector2 = DollAnim.grip2_world(part, pose, Vector2.ZERO)
	var solved := DollAnim.two_hand(part, pose, Vector2.ZERO)
	var hand: Vector2 = DollAnim.fk(solved, Vector2.ZERO).pos["off"]
	var reach := Vector2(Doll.rig().bones.farm_f.offset[0], Doll.rig().bones.farm_f.offset[1]).length() + Vector2(Doll.rig().hands.off.offset[0], Doll.rig().hands.off.offset[1]).length()
	var shoulder: Vector2 = DollAnim.fk(pose, Vector2.ZERO).pos["uarm_f"]
	if shoulder.distance_to(grip) < reach:
		assert_almost_eq(hand, grip, Vector2(0.05, 0.05), "the near hand holds the second grip")
	else:
		assert_almost_eq((hand - shoulder).angle(), (grip - shoulder).angle(), 0.01, "out of reach: the arm points at the grip")


func test_a_library_merges_its_files_and_a_player_shows_it() -> void:
	var lib := DollAnim.library("_example")
	assert_true(lib.has("idle") and lib.has("fsmash"), "the example library has its animations")
	var player := DollPlayer.new("gladiator")
	player._own = lib  # the example library stands in for the warrior's own
	player._class_lib = lib
	add_child_autofree(player.doll)
	player.show("fsmash", 17.0)
	assert_ne((player.doll.joints["uarm_b"] as Node2D).rotation_degrees, 0.0, "the strike turns the weapon arm")
	player.show("no_such_animation", 0.0)
	for i in DollPlayer.BLEND + 1:
		player.show("no_such_animation", float(i))
	assert_almost_eq((player.doll.joints["uarm_b"] as Node2D).rotation_degrees, 0.0, 0.001, "a missing animation settles on the rest pose")


func test_a_helmet_hides_hair_and_slots_can_be_hidden() -> void:
	var doll := Doll.new(["gladiator", "gladiator_main", "gladiator_off"])
	add_child_autofree(doll)
	doll.apply({}, Vector2(3, -2), ["main"])
	assert_false((doll.find_child("gladiator_main_main", true, false) as Sprite2D).visible, "a hidden slot is not drawn")
	assert_true((doll.find_child("gladiator_off_off", true, false) as Sprite2D).visible)
	var off: Array = Doll.rig().bones.pelvis.offset
	assert_eq((doll.joints["pelvis"] as Node2D).position, Vector2(off[0] + 3, off[1] - 2), "root moves the whole body")
