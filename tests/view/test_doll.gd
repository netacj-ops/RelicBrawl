extends GutTest
## The paper doll builds from art/rig.json and the cut parts (view/doll.gd).

const GLADIATOR: PackedStringArray = ["gladiator", "gladiator_main", "gladiator_off"]


func test_gladiator_has_every_part_with_a_texture() -> void:
	var doll := Doll.new(GLADIATOR)
	add_child_autofree(doll)
	var sprites := doll.find_children("*", "Sprite2D", true, false)
	assert_eq(sprites.size(), 15, "13 body parts (two of them feet) + sword + shield")
	for s: Sprite2D in sprites:
		assert_not_null(s.texture, s.name)


func test_layers_follow_the_rig_z_order() -> void:
	var doll := Doll.new(GLADIATOR)
	add_child_autofree(doll)
	var head: Sprite2D = doll.find_child("gladiator_head", true, false)
	var torso: Sprite2D = doll.find_child("gladiator_torso", true, false)
	var shield: Sprite2D = doll.find_child("gladiator_off_off", true, false)
	assert_gt(head.z_index, torso.z_index)
	assert_gt(shield.z_index, head.z_index)


func test_set_pose_turns_joints_and_rest_resets_them() -> void:
	var doll := Doll.new(GLADIATOR)
	add_child_autofree(doll)
	doll.set_pose("thrust")
	assert_almost_eq((doll.joints["main"] as Node2D).rotation_degrees, 69.0, 0.001)
	assert_almost_eq((doll.joints["uarm_b"] as Node2D).rotation_degrees, -132.0, 0.001)
	doll.set_pose("rest")
	for j: String in doll.joints:
		assert_almost_eq((doll.joints[j] as Node2D).rotation_degrees, 0.0, 0.001, j)


func test_a_foot_lies_level_whatever_the_knee_does_and_turns_with_the_pelvis() -> void:
	var doll := Doll.new(GLADIATOR)
	add_child_autofree(doll)
	var foot: Node2D = doll.joints["foot_f"]
	assert_eq(foot.get_parent(), doll.joints["shin_f"], "the ankle is on the shin")
	doll.apply({"thigh_f": -60.0, "shin_f": 85.0})
	assert_almost_eq(foot.global_rotation_degrees, 0.0, 0.001, "a bent knee leaves the foot level")
	doll.apply({"thigh_f": -60.0, "shin_f": 85.0, "foot_f": 25.0})
	assert_almost_eq(foot.global_rotation_degrees, 25.0, 0.001, "a keyed foot is pitched from level (heel up)")
	doll.apply({"pelvis": 90.0, "thigh_f": -60.0, "shin_f": 85.0})
	assert_almost_eq(foot.global_rotation_degrees, 90.0, 0.001, "in a roll the foot turns with the body")
	doll.set_pose("rest")
	assert_almost_eq(foot.global_rotation_degrees, 0.0, 0.001)


func test_the_far_leg_is_shaded_and_a_body_without_feet_still_builds() -> void:
	var doll := Doll.new(GLADIATOR)
	add_child_autofree(doll)
	assert_lt((doll.find_child("gladiator_shin_b", true, false) as Sprite2D).modulate.r, 1.0, "the far shin is drawn darker")
	assert_eq((doll.find_child("gladiator_shin_f", true, false) as Sprite2D).modulate, Color.WHITE, "the near shin is not")
	var bare := Doll.new(["bare_gladiator"])  # cut before the feet: the foot is inside the shin part
	add_child_autofree(bare)
	assert_null(bare.find_child("bare_gladiator_foot_f", true, false), "no foot part")
	assert_eq(bare.find_children("*", "Sprite2D", true, false).size(), 11, "it draws its 11 parts as before")
