extends SceneTree

const BoardArt := preload("res://tools/arena_board_art.gd")

func _initialize() -> void:
	call_deferred("_bake")

func _bake() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1000, 1120)
	view.transparent_bg = true
	view.disable_3d = true
	root.add_child(view)
	var art := BoardArt.new()
	art.position = Vector2(view.size) / 2
	view.add_child(art)
	for cover: bool in [false, true]:
		art.cover = cover
		art.queue_redraw()
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await process_frame
		await RenderingServer.frame_post_draw
		var img := view.get_texture().get_image()
		if img == null or img.is_invisible():
			quit(1)
			return
		# Render targets store premultiplied alpha. The sprite shader expects straight alpha.
		var pixels := img.get_data()
		for index: int in range(0, pixels.size(), 4):
			var alpha := pixels[index + 3]
			if alpha > 0 and alpha < 255:
				for ch: int in range(3):
					pixels[index + ch] = mini(255, roundi(pixels[index + ch] * 255.0 / alpha))
		img = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, pixels)
		var path := "res://assets/art/cover_grid.png" if cover else "res://assets/art/arena_grid.png"
		if img.save_png(path) != OK:
			quit(1)
			return
		print("Baked ", path)
	quit(0)
