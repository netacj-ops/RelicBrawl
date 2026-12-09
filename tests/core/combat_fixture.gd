extends RefCounted
## The core tests' moveset: a frozen copy of MVP §3.2, all 16 moves (MVP §10). Nobody keeps it in step with
## content/: that is the point, so the owner's tweaks cannot break a core test. No test_ prefix, so GUT skips it.
## Use: const Fixture := preload("res://tests/core/combat_fixture.gd"), then Fixture.moves(), or
## Fixture.DATA.duplicate(true) to change a copy.

const DATA: Dictionary = {
	"class": "short_sword",
	"version": 1,
	"moves": {
		"jab1": {"kind": "jab", "len": 18, "iasa": 18, "next": "jab2", "next_from": 8, "next_from_whiff": 13, "hitboxes": [
			{"id": 0, "from": 4, "to": 5, "x": 12, "y": -24, "r": 8, "damage": 25, "angle": 361, "bkb": 25, "kbg": 15, "hitlag": 100, "flip": "F", "tags": []},
			{"id": 1, "from": 4, "to": 5, "x": 22, "y": -24, "r": 7, "damage": 25, "angle": 180, "bkb": 25, "kbg": 15, "hitlag": 100, "flip": "F", "tags": []},
		]},
		"jab2": {"kind": "jab", "len": 20, "iasa": 18, "next": "jab3", "next_from": 8, "next_from_whiff": 13,
			"movement": [{"from": 0, "to": 2, "vx": 256}], "hitboxes": [
			{"id": 0, "from": 4, "to": 5, "x": 9, "y": -24, "r": 9, "damage": 25, "angle": 361, "bkb": 25, "kbg": 15, "hitlag": 100, "flip": "F", "tags": []},
			{"id": 1, "from": 4, "to": 5, "x": 20, "y": -24, "r": 8, "damage": 25, "angle": 180, "bkb": 25, "kbg": 15, "hitlag": 100, "flip": "F", "tags": []},
		]},
		"jab3": {"kind": "jab", "len": 30, "iasa": 30, "movement": [{"from": 0, "to": 3, "vx": 256}], "hitboxes": [
			{"id": 0, "from": 5, "to": 7, "x": 10, "y": -24, "r": 10, "damage": 50, "angle": 361, "bkb": 50, "kbg": 55, "hitlag": 150, "flip": "F", "tags": []},
			{"id": 1, "from": 5, "to": 7, "x": 25, "y": -24, "r": 8, "damage": 50, "angle": 361, "bkb": 50, "kbg": 55, "hitlag": 150, "flip": "F", "tags": []},
		]},
		"ftilt": {"kind": "tilt", "len": 30, "iasa": 26, "hitboxes": [
			{"id": 0, "from": 8, "to": 10, "x": 27, "y": -22, "r": 8, "damage": 90, "angle": 361, "bkb": 40, "kbg": 55, "hitlag": 100, "flip": "F", "tags": []},
			{"id": 1, "from": 8, "to": 10, "x": 13, "y": -22, "r": 8, "damage": 90, "angle": 361, "bkb": 40, "kbg": 55, "hitlag": 100, "flip": "F", "tags": []},
		]},
		"utilt": {"kind": "tilt", "len": 28, "iasa": 25, "hitboxes": [
			{"id": 0, "from": 6, "to": 10, "x": 4, "y": -46, "r": 10, "damage": 65, "angle": 88, "bkb": 48, "kbg": 70, "hitlag": 100, "flip": "POS", "tags": []},
			{"id": 1, "from": 6, "to": 8, "x": 14, "y": -32, "r": 8, "damage": 65, "angle": 88, "bkb": 48, "kbg": 70, "hitlag": 100, "flip": "POS", "tags": []},
		]},
		"dtilt": {"kind": "tilt", "len": 24, "iasa": 19, "hitboxes": [
			{"id": 0, "from": 6, "to": 8, "x": 13, "y": -6, "r": 7, "damage": 60, "angle": 70, "bkb": 40, "kbg": 60, "hitlag": 100, "flip": "POS", "tags": []},
			{"id": 1, "from": 6, "to": 8, "x": 26, "y": -5, "r": 7, "damage": 60, "angle": 70, "bkb": 40, "kbg": 60, "hitlag": 100, "flip": "POS", "tags": []},
		]},
		"dash_attack": {"kind": "dash", "len": 36, "iasa": 34, "movement": [{"from": 0, "to": 9, "vx": 900}], "hitboxes": [
			{"id": 0, "from": 8, "to": 9, "x": 18, "y": -20, "r": 10, "damage": 90, "angle": 55, "bkb": 60, "kbg": 50, "hitlag": 100, "flip": "F", "tags": []},
			{"id": 0, "from": 10, "to": 11, "x": 18, "y": -20, "r": 9, "damage": 60, "angle": 60, "bkb": 40, "kbg": 50, "hitlag": 100, "flip": "F", "tags": ["late"]},
		]},
		"fsmash": {"kind": "smash", "len": 46, "iasa": 44, "charge": 6, "hitboxes": [
			{"id": 0, "from": 14, "to": 17, "x": 30, "y": -22, "r": 9, "damage": 150, "angle": 361, "bkb": 30, "kbg": 58, "hitlag": 100, "flip": "F", "tags": ["sweetspot"]},
			{"id": 1, "from": 14, "to": 17, "x": 15, "y": -22, "r": 9, "damage": 120, "angle": 361, "bkb": 45, "kbg": 44, "hitlag": 100, "flip": "F", "tags": ["sourspot"]},
		]},
		"usmash": {"kind": "smash", "len": 44, "iasa": 42, "charge": 5, "hitboxes": [
			{"id": 0, "from": 11, "to": 15, "x": 5, "y": -46, "r": 13, "damage": 130, "angle": 88, "bkb": 40, "kbg": 80, "hitlag": 100, "flip": "POS", "tags": ["sweetspot"]},
			{"id": 1, "from": 11, "to": 13, "x": 16, "y": -28, "r": 9, "damage": 110, "angle": 80, "bkb": 45, "kbg": 75, "hitlag": 100, "flip": "POS", "tags": ["sourspot"]},
		]},
		"dsmash": {"kind": "smash", "len": 46, "iasa": 42, "charge": 4, "hitboxes": [
			{"id": 0, "from": 8, "to": 10, "x": 22, "y": -6, "r": 9, "damage": 110, "angle": 30, "bkb": 50, "kbg": 52, "hitlag": 100, "flip": "POS", "tags": []},
			{"id": 1, "from": 16, "to": 18, "x": -22, "y": -6, "r": 9, "damage": 120, "angle": 30, "bkb": 50, "kbg": 50, "hitlag": 100, "flip": "POS", "tags": ["back"]},
		]},
		"nair": {"kind": "aerial", "len": 40, "iasa": 38, "landing_lag": 7, "autocancel_before": 4, "autocancel_from": 30, "hitboxes": [
			{"id": 0, "from": 5, "to": 8, "x": 0, "y": -20, "r": 16, "damage": 80, "angle": 361, "bkb": 30, "kbg": 60, "hitlag": 100, "flip": "POS", "tags": []},
			{"id": 0, "from": 9, "to": 20, "x": 0, "y": -20, "r": 14, "damage": 50, "angle": 361, "bkb": 20, "kbg": 50, "hitlag": 100, "flip": "POS", "tags": ["late"]},
		]},
		"fair": {"kind": "aerial", "len": 36, "iasa": 34, "landing_lag": 9, "autocancel_before": 5, "autocancel_from": 28, "hitboxes": [
			{"id": 0, "from": 7, "to": 10, "x": 24, "y": -16, "r": 12, "damage": 95, "angle": 361, "bkb": 30, "kbg": 65, "hitlag": 100, "flip": "F", "tags": []},
			{"id": 1, "from": 7, "to": 10, "x": 11, "y": -22, "r": 9, "damage": 95, "angle": 361, "bkb": 30, "kbg": 65, "hitlag": 100, "flip": "F", "tags": []},
		]},
		"bair": {"kind": "aerial", "len": 36, "iasa": 34, "landing_lag": 10, "autocancel_before": 6, "autocancel_from": 28, "hitboxes": [
			{"id": 0, "from": 8, "to": 11, "x": -24, "y": -15, "r": 12, "damage": 110, "angle": 38, "bkb": 30, "kbg": 72, "hitlag": 100, "flip": "B", "tags": []},
			{"id": 1, "from": 8, "to": 11, "x": -11, "y": -22, "r": 9, "damage": 110, "angle": 38, "bkb": 30, "kbg": 72, "hitlag": 100, "flip": "B", "tags": []},
		]},
		"uair": {"kind": "aerial", "len": 34, "iasa": 30, "landing_lag": 8, "autocancel_before": 4, "autocancel_from": 26, "hitboxes": [
			{"id": 0, "from": 6, "to": 10, "x": 2, "y": -48, "r": 11, "damage": 80, "angle": 85, "bkb": 30, "kbg": 75, "hitlag": 100, "flip": "POS", "tags": []},
		]},
		"dair": {"kind": "aerial", "len": 46, "iasa": 44, "landing_lag": 14, "autocancel_before": 6, "autocancel_from": 36, "hitboxes": [
			{"id": 0, "from": 12, "to": 13, "x": 4, "y": 6, "r": 9, "damage": 120, "angle": 270, "bkb": 20, "kbg": 80, "hitlag": 100, "flip": "POS", "tags": ["meteor"]},
			{"id": 1, "from": 12, "to": 16, "x": 4, "y": -2, "r": 9, "damage": 90, "angle": 60, "bkb": 30, "kbg": 70, "hitlag": 100, "flip": "POS", "tags": []},
		]},
		"getup_attack": {"kind": "getup", "len": 45, "iasa": 45, "hitboxes": [
			{"id": 0, "from": 18, "to": 19, "x": -25, "y": -10, "x2": -8, "y2": -10, "r": 10, "damage": 70, "angle": 48, "bkb": 80, "kbg": 48, "hitlag": 100, "flip": "POS", "tags": ["back"]},
			{"id": 1, "from": 23, "to": 24, "x": 8, "y": -10, "x2": 25, "y2": -10, "r": 10, "damage": 70, "angle": 48, "bkb": 80, "kbg": 48, "hitlag": 100, "flip": "POS", "tags": []},
		]},
	},
}


static func moves() -> Moves:
	return Moves.from_dict(DATA)
