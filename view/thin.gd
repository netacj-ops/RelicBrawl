class_name Thin
extends RefCounted
## A page that cannot hold its frame rate thins its own weather and extra effect layers, in two steps, and brings them
## back slowly (the 4-player lag hunt, 23 Dec: online every game waits for the slowest, so one weak laptop slowed all
## four). View only: the sim never reads this, so nothing can fall out of step. Never thinned: fighters, hits, shields,
## warnings, the HUD, the stage's plate and platforms. view/stage_view.gd and view/fx_layers.gd read `level`.

const LINES: Array[float] = [50.0, 40.0]  # drawn frames a second: under the first for SLOW_FOR, step 1; under the second, step 2
const SLOW_FOR := 2.0  # seconds
const FINE := 57.0  # at or over this for `_wait` seconds, one step back
const WAIT := 10.0
const WAIT_MAX := 160.0  # a page that falls again soon after a step back waits twice as long each time: no flicker
const SOON := 20.0
const HITCH := 0.25  # a frame this long is a hitch or a hidden tab, not slow drawing: not counted

static var level := 0  # 0 = everything, 1 = no wind-only layers and short trails, 2 = no moving weather at all
static var auto := true  # false: the level stays as set (tests, a later setting)
static var _mean := 1.0 / 60.0  # seconds a drawn frame, smoothed over about a second
static var _slow := 0.0  # seconds in a row under the next step's line
static var _fine := 0.0  # seconds in a row at FINE or over
static var _wait := WAIT
static var _back := SOON  # seconds since the last step back


## One drawn frame took `delta` seconds.
static func feed(delta: float) -> void:
	if not auto or delta <= 0.0 or delta > HITCH:
		return
	_mean += (delta - _mean) * minf(delta, 1.0)
	_back += delta
	var fps: float = 1.0 / _mean
	if level < LINES.size() and fps < LINES[level]:
		_slow += delta
		_fine = 0.0
	elif fps >= FINE:
		_fine += delta
		_slow = 0.0
	else:
		_slow = 0.0
		_fine = 0.0
	if _slow >= SLOW_FOR:
		level += 1
		_slow = 0.0
		if _back < SOON:
			_wait = minf(_wait * 2.0, WAIT_MAX)
	elif _fine >= _wait and level > 0:
		level -= 1
		_fine = 0.0
		_back = 0.0


static func reset() -> void:
	level = 0
	_mean = 1.0 / 60.0
	_slow = 0.0
	_fine = 0.0
	_wait = WAIT
	_back = SOON
