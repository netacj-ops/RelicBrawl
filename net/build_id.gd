class_name BuildId
extends RefCounted
## The same-build check (PLAN §8.2, docs/net/DESIGN.md §6): peers on different data or code would desync, so the
## room refuses them. A hash of the data files (tuning, every fighter, moves and body file), the commit the export step wrote, and the net protocol's version.

const PROTOCOL := 21  # raise when packets, the start message or the saved state's layout change (2: the countdown and the finish; 3: hit_by; 4: sdi_mult; 5: the Tilt stick's aim, the painted floors; 6: body push; 7: aim, air_used, helpless_drift; 8: thrown weapons, the coup, the line, who has read which fighters; 9: stuck in the floor; 10: the room's stocks and time limit in the start message, tech_wait in the saved state; 11: the whole rules and each player's colour in the start message (its `lives` and `time` keys are gone), the rules and the guest's colour in the lobby, a Time match's score and wall_jumps in the saved state; 12: who is choosing a fighter, told to everyone after a match; 13: the Shaolin's charges and lifts in the saved state; 14: the Knight's four specials; 15: the Warchief's line is out of the saved state; 16: several players on one computer; 17: slow_vy in the saved state; 18: resting in the saved state, platforms in the rules; 19: Blackbeard's rum on each player, in the saved sleeve_blow; 20: what the monkey was thrown with, in the saved hook_y; 21: the new Ronin's rules, no new saved value)


static func value() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(PackedByteArray([PROTOCOL]))
	var paths: Array[String] = [Tuning.PATH]
	for dir: String in [Sim.FIGHTERS_DIR, Sim.MOVES_DIR, Boxes.DIR, Boxes.DIR + "taunt/"]:  # every fighter's file, moves file and drawn bodies, the template too
		var files := DirAccess.get_files_at(dir)
		files.sort()
		for file in files:
			if file.ends_with(".json"):
				paths.append(dir + file)
	paths.append("res://build_id.json")  # absent when run from source
	for path: String in paths:
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
		if not bytes.is_empty():
			ctx.update(bytes)
	return ctx.finish().hex_encode().left(16)
