extends GutTest
## view/main.gd's own decisions that the walk through the screens in tests/view/test_stages.gd does not reach: what
## the game opens on, the data an online match fights with, and the victory's clock
## (docs/supervision/reviews/full-audit.md).

const Main := preload("res://view/main.gd")


func _game() -> Node2D:
	return add_child_autofree(load("res://view/main.tscn").instantiate())


## A friend's link (?join=CODE) joins once. When he leaves, or the room refuses him, the scene loads again with the
## same address: it must open the menu, not join the room he just left, which would only refuse him again.
func test_a_link_joins_or_hosts_once_then_the_menu() -> void:
	var none := PackedStringArray()
	assert_eq(Main._opening("ABCD", "", none, false), "join")
	assert_eq(Main._opening("", "1", none, false), "host")
	assert_eq(Main._opening("ABCD", "", none, true), "menu", "after leaving: not the same room again")
	assert_eq(Main._opening("", "1", PackedStringArray(["host=1", "stage=temple"]), true), "menu")
	assert_eq(Main._opening("", "", none, false), "menu", "no word: the menu")
	assert_eq(Main._opening("", "", PackedStringArray(["rooms=ws://127.0.0.1:8787"]), false), "menu", "rooms= keeps the menu")
	assert_eq(Main._opening("", "", PackedStringArray(["cpu=1,2"]), false), "", "any other word: straight into the fight")
