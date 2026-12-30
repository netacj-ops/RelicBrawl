extends Node
# Test copy only: Blackbeard's Decisive Victory once, by a real up smash on both players' last life; held for a picture at some frames, then the red cloud before the results.
const AT := [70, 97, 130, 152, 192, 260]
const CLOUD := [3, 5, 7]
var main: Node
var mode := ""
var n := -1
var held := -1
var hold := 0
var pics := 0
var name_ := ""
var cloud: Node = null
var told := false
var after := -1
var dry: bool = DisplayServer.get_name() == "headless"

func _ready() -> void:
	process_priority = 10000

func shot(what: String) -> void:
	name_ = what
	pics = 0
	hold = Time.get_ticks_msec() + (50 if dry else 6000)

func wait() -> bool:
	if mode != "dv": return false
	if main.sim.start_left > 0 and (Packs.coming("fighter/pirate") or Packs.coming("fighter/knight") or Packs.coming("map/montsaintmichel")): return true
	if Time.get_ticks_msec() < hold: return true
	var k: int = main.sim.frame - main.decisive._f if main.decisive._f >= 0 else -1
	if k in AT and k != held:
		held = k
		shot("show_%03d" % k)
		return true
	return false

func _process(_d: float) -> void:
	if mode != "dv": return
	if name_ != "":
		pics += 1
		if pics == 6 or (dry and pics == 1):
			print("SHOT " + name_)
			name_ = ""
	var c: Variant = Transition.current
	if cloud == null and told and is_instance_valid(c) and c.blood:
		cloud = c
		print("TEST red cloud")
	if is_instance_valid(cloud) and cloud == c:
		if not cloud.is_processing():
			if Time.get_ticks_msec() >= hold: cloud.set_process(true)
		elif cloud._drawn in CLOUD and cloud._drawn != after:
			after = cloud._drawn
			cloud.set_process(false)
			shot("cloud_%d" % after)
	elif after >= 0 and after < 100:
		after = 100
		shot("results")
	elif after == 100 and Time.get_ticks_msec() >= hold:
		after = 101
		print("TEST end dv, results open: %s, winner %d" % [main.results != null, main.sim.winner()])

func feed(inputs: PackedInt32Array) -> void:
	if mode != "dv": return
	for i in inputs.size(): inputs[i] = InputFrame.NEUTRAL
	var sim: Sim = main.sim
	if sim.start_left > 0: return
	n += 1
	if n == 20:
		Decisive.force = true
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.x = (sim.stage.floor_left + sim.stage.floor_right) / 2 + i * 22 * Fighter.SUB
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.invuln = 0
			f.lives = 1
			f.facing = 1 if i == 0 else -1
		sim.fighters[1].percent = 300000
		print("TEST blow on %s, his picture there: %s, due: %s" % [sim.fighter_names[1], ResourceLoader.exists("res://art/fx/finish/decisive_pirate.png"), Decisive.due(sim, 1)])
	if n >= 22 and n < 25: inputs[0] = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP)
	if main.decisive._f >= 0 and not told:
		told = true
		print("TEST decisive plays, step %d, loser %s" % [n, main.decisive._who])
	if n == 400 and not told: print("TEST no decisive: winner %d, his y %d percent %d state %d" % [sim.winner(), sim.fighters[1].y / Fighter.SUB, sim.fighters[1].percent, sim.fighters[1].state])
