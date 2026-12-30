extends GutTest
## Each fighter's light maps (tools/art/atlas/light_map.py): one beside every sheet, a quarter of its size. A new
## fighter, or a sheet packed again without its map, fails here.


func test_every_fighter_with_sheets_has_a_light_map_of_the_right_size_for_each() -> void:
	var seen := 0
	for file: String in DirAccess.get_files_at("res://content/fighters"):
		var who: String = file.get_basename()
		var path: String = "res://art/frames/%s/%s.json" % [who, who]
		if not file.ends_with(".json") or not FileAccess.file_exists(path):
			continue
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for sheet: String in man.get("sheets", []):
			var at: String = "res://art/frames/%s/" % who
			var drawn := Image.load_from_file(ProjectSettings.globalize_path(at + sheet))
			var map := Image.load_from_file(ProjectSettings.globalize_path(at + sheet.get_basename() + "_light.png"))
			assert_not_null(map, "%s: %s has its light map" % [who, sheet])
			if map == null or drawn == null:
				continue
			assert_eq(map.get_size(), Vector2i(ceili(drawn.get_width() / 4.0), ceili(drawn.get_height() / 4.0)), "%s: %s, a quarter of the sheet" % [who, sheet])
			seen += 1
	assert_gt(seen, 0, "the roster's sheets were looked at")
