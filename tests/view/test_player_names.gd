extends GutTest
## Player names (view/player_names.gd): cleaned on the way in, saved and loaded, shown as P1 when empty.

var _real_path := ""


func before_each() -> void:
	_real_path = PlayerNames.path
	PlayerNames.path = "user://test_names_%d.json" % OS.get_process_id()
	PlayerNames.list = PackedStringArray(["", "", "", ""])
	PlayerNames.names = PlayerNames.PRESETS.slice(1)


func after_each() -> void:
	DirAccess.remove_absolute(PlayerNames.path)
	PlayerNames.path = _real_path
	PlayerNames.list = PackedStringArray(["", "", "", ""])


func test_clean_keeps_letters_digits_and_single_spaces() -> void:
	assert_eq(PlayerNames.clean("Ace 99"), "Ace 99")
	assert_eq(PlayerNames.clean("  a   b  "), "a b")
	assert_eq(PlayerNames.clean("<b>hi</b>\n"), "bhib")
	assert_eq(PlayerNames.clean("[color=red]x"), "colorredx")
	assert_eq(PlayerNames.clean("ÄÖ€😀"), "", "nothing outside plain letters")
	assert_eq(PlayerNames.clean("abcdefghijklmnop"), "abcdefghij", "at most 10")
	assert_eq(PlayerNames.clean("abcdefghi jk").length(), 9, "no space left at the end")
	var t := Time.get_ticks_msec()
	assert_eq(PlayerNames.clean("x".repeat(4000000)), "xxxxxxxxxx", "a huge name from another machine")
	assert_lt(Time.get_ticks_msec() - t, 200, "and quickly")


## Another player's machine can send a name of any length, twice a second in the lobby: 100 000 letters took 4 s.
func test_a_huge_name_is_cleaned_at_once() -> void:
	var t := Time.get_ticks_msec()
	assert_eq(PlayerNames.clean("a".repeat(100000)), "aaaaaaaaaa")
	assert_eq(PlayerNames.clean("\n".repeat(100000) + "Bo"), "", "only the start is read")
	assert_lt(Time.get_ticks_msec() - t, 50, "at once")


func test_an_empty_name_shows_the_player_number() -> void:
	PlayerNames.rename(2, "  ")
	assert_eq(PlayerNames.shown(2), "P3")
	PlayerNames.rename(2, "Nova")
	assert_eq(PlayerNames.shown(2), "Nova")


func test_names_are_saved_and_loaded() -> void:
	PlayerNames.rename(0, "Ronin Fan")
	PlayerNames.rename(1, "Bo")
	assert_true(PlayerNames.save_file())
	PlayerNames.list = PackedStringArray(["", "", "", ""])
	PlayerNames.load_file()
	assert_eq(PlayerNames.list, PackedStringArray(["Ronin Fan", "Bo", "", "", "", "", "", ""]))


func test_a_bad_file_gives_the_defaults_and_its_names_are_cleaned() -> void:
	var file := FileAccess.open(PlayerNames.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"slate": Records.SLATE, "seats": ["ok", 5, "<script>bad</script>long name"], "names": []}))
	file.close()
	PlayerNames.load_file()
	assert_eq(PlayerNames.list, PackedStringArray(["ok", "", "scriptbads", "", "", "", "", ""]), "a file of four")
	file = FileAccess.open(PlayerNames.path, FileAccess.WRITE)
	file.store_string("not json")
	file.close()
	PlayerNames.load_file()
	assert_eq(PlayerNames.list, PackedStringArray(["", "", "", "", "", "", "", ""]))


func test_a_pad_cycles_the_presets() -> void:
	PlayerNames.cycle(1, 1)
	assert_eq(PlayerNames.list[1], PlayerNames.PRESETS[1])
	PlayerNames.cycle(1, -1)
	PlayerNames.cycle(1, -1)
	assert_eq(PlayerNames.list[1], PlayerNames.PRESETS[PlayerNames.PRESETS.size() - 1], "it wraps")
	PlayerNames.rename(1, "Custom")
	PlayerNames.cycle(1, 1)
	assert_eq(PlayerNames.list[1], PlayerNames.PRESETS[0], "a typed name steps on round to the first preset")
	PlayerNames.cycle(1, -1)
	assert_eq(PlayerNames.list[1], "Custom", "and back: it stays in the cycle (attack audit #67)")
