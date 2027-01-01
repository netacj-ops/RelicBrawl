class_name ArchiveScreen
extends Menu.ListScreen
## Archive (the menu's Archive): what is kept, a plain list: the player's Profile (view/profile_screen.gd), Records and Challenges (view/records_screen.gd), and the
## screens of other parts when their script is in the build (OTHERS): each must be a CanvasLayer that is made with no
## arguments and has a `back` signal. A row whose script is missing is not shown.

const OTHERS: Array = [["Sound test", "res://view/sound_test.gd"], ["Replays", "res://view/replay_screen.gd"]]


func _init() -> void:
	super("ARCHIVE", "shinobi")
	row("Profile", func() -> void: Menu.over(self, ProfileScreen.new()))
	row("Records", func() -> void: Menu.over(self, RecordsScreen.new(false)))
	row("Challenges", func() -> void: Menu.over(self, RecordsScreen.new(true)))
	for other: Array in OTHERS:
		if ResourceLoader.exists(other[1]):
			row(other[0], func() -> void: Menu.over(self, load(other[1]).new()))
