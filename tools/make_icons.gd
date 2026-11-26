extends SceneTree

func _initialize() -> void:
	var source := FileAccess.get_file_as_string("res://icon.svg")
	var dir := "res://assets/art/"
	var ico := FileAccess.open(dir + "launcher.ico", FileAccess.WRITE)
	if ico == null:
		quit(1)
		return
	var sizes: Array[int] = [16, 24, 32, 48, 64, 128, 256]
	ico.store_16(0)
	ico.store_16(1)
	ico.store_16(sizes.size())
	var offset := 6 + 16 * sizes.size()
	var blocks: Array[PackedByteArray] = []
	for dimension: int in sizes:
		var image := Image.new()
		if image.load_svg_from_string(source, dimension / 256.0) != OK:
			quit(1)
			return
		var png := image.save_png_to_buffer()
		blocks.append(png)
		ico.store_8(dimension % 256)
		ico.store_8(dimension % 256)
		ico.store_8(0)
		ico.store_8(0)
		ico.store_16(1)
		ico.store_16(32)
		ico.store_32(png.size())
		ico.store_32(offset)
		offset += png.size()
	for png: PackedByteArray in blocks:
		ico.store_buffer(png)
	ico.close()
	var main := Image.new()
	if main.load_svg_from_string(source, 0.75) != OK or main.save_png(dir + "launcher.png") != OK:
		quit(1)
		return
	var fg := Image.create_empty(432, 432, false, Image.FORMAT_RGBA8)
	var mark := Image.new()
	var clear_source := source.replace('fill="#0a1827"', 'fill="none"')
	if mark.load_svg_from_string(clear_source) != OK:
		quit(1)
		return
	fg.blit_rect(mark, Rect2i(0, 0, 256, 256), Vector2i(88, 88))
	if fg.save_png(dir + "adaptive_foreground.png") != OK:
		quit(1)
		return
	fg.fill(Color("#0a1827"))
	if fg.save_png(dir + "adaptive_background.png") != OK:
		quit(1)
		return
	var mono_source := '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256"><path d="M59 164a78 78 0 0 1 93-109" fill="none" stroke="white" stroke-width="15"/><g fill="white"><path d="m128 72 39 32-34 15-44-14Z"/><path d="m84 113 44 15-4 51-40-32Z"/><path d="m138 127 34-15-1 36-37 31Z"/><path d="m172 65 10-8 9 11-10 8Zm17 18 11-7 7 12-11 7Z"/></g></svg>'
	if mark.load_svg_from_string(mono_source) != OK:
		quit(1)
		return
	fg.fill(Color.TRANSPARENT)
	fg.blit_rect(mark, Rect2i(0, 0, 256, 256), Vector2i(88, 88))
	quit(0 if fg.save_png(dir + "adaptive_monochrome.png") == OK else 1)
