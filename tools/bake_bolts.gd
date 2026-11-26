extends SceneTree

const Art := preload("res://tools/bolt_art.gd")

func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	var view := SubViewport.new()
	view.size = Art.SIZE
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(view)
	view.add_child(Art.new())
	await process_frame
	await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	# Canvas compositing is premultiplied; imported game sprites use straight alpha.
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			var c := img.get_pixel(x,y)
			if c.a > 0 and c.a < 1:
				img.set_pixel(x,y,Color(minf(1,c.r/c.a),minf(1,c.g/c.a),minf(1,c.b/c.a),c.a))
	img.fix_alpha_edges()
	var tile := 128
	var costumes := Image.load_from_file("res://assets/art/premium_themes.png")
	if costumes == null or costumes.get_size() != Vector2i(tile*7,tile*13):
		push_error("Bake costume sources first with tools/bake_premium.py.")
		view.free()
		quit(1)
		return
	var combined := Image.create_empty(Art.SIZE.x,Art.SIZE.y+tile,false,Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	costumes.convert(Image.FORMAT_RGBA8)
	combined.blit_rect(img,Rect2i(Vector2i.ZERO,Art.SIZE),Vector2i.ZERO)
	for row: int in range(13):
		combined.blit_rect(costumes,Rect2i(tile,row*tile,tile,tile),Vector2i(row*tile,Art.SIZE.y))
	var error := combined.save_png("res://assets/art/projectiles.png")
	view.free()
	quit(0 if error == OK else 1)
