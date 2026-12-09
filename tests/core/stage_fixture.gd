extends RefCounted
## The three thin platforms the M1 stage had until the owner's "also no more platforms" (MVP §1.3), for the tests of
## the platform rules (MVP §4.7.6): jump up through one, land on it, drop through it. No test_ prefix, so GUT skips it.
## Use: const StageFixture := preload("res://tests/core/stage_fixture.gd"), then StageFixture.add_thin_platforms(sim.stage).

const SUB := Fighter.SUB


## Puts the three platforms back on `stage`: left and right with their tops at 152 px, the top one at 104 px.
static func add_thin_platforms(stage: Stage) -> void:
	var p: Array[Vector3i] = [Vector3i(120 * SUB, 200 * SUB, 152 * SUB), Vector3i(280 * SUB, 360 * SUB, 152 * SUB),
		Vector3i(200 * SUB, 280 * SUB, 104 * SUB)]
	stage.platforms = p
