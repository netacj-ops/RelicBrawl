extends "res://view/main.gd"
# The game itself, everyone in the first picture of his stand; `step` A or B: the sample drawing of it, the same size, in place of his own.
var step := ""
var pose := "stand"
var art := {}
var _made := {}
func _advance() -> void:
	for i in count: inputs[i] = InputFrame.NEUTRAL
	sim.step(inputs)
	_after_step()
func _process(delta: float) -> void:
	super(delta)
	hud.tags = PackedStringArray()
	for i in mini(frames.size(), picks.size()):
		var e: Dictionary = art[String(picks[i]) + "_" + pose]; frames[i].play(e.anim, int(e.t), false, false)
		var who: String = String(picks[i]) + "_" + pose
		if step == "" or not art[who].has("png"): continue
		var body: Sprite2D = frames[i].body
		if not _made.has(who):
			var whole: Image = body.texture.get_image()
			if whole.is_compressed(): whole.decompress()
			whole.convert(Image.FORMAT_RGBA8)
			whole.clear_mipmaps()
			var mine := Image.new()
			mine.load_png_from_buffer(Marshalls.base64_to_raw(art[who].png))
			mine.convert(Image.FORMAT_RGBA8)
			assert(Vector2(mine.get_size()) == body.region_rect.size)
			whole.blit_rect(mine, Rect2i(Vector2i.ZERO, mine.get_size()), Vector2i(body.region_rect.position))
			_made[who] = ImageTexture.create_from_image(whole)
			print("SAMPLE %s at %s of %s" % [who, body.region_rect, whole.get_size()])
		body.texture = _made[who]
