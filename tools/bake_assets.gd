extends Node
## Bakes static cosmic background and all 8 3D faceted jewel textures from
## the live vector painters so Android renders 1 quad per cell / background
## instead of hundreds of polygons and 20 overlapping full-screen circles.

class _Canvas extends Node2D:
	var painter: Callable
	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)


func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("res://assets/images/gems")

	# 1) Bake 8 jewel textures (160x160 = 128px jewel + 16px glow margin on each side)
	CellPainter.set_base_size(128.0)
	for idx in Palette.piece_colors.size():
		var col: Color = Palette.piece_colors[idx]
		var vp := SubViewport.new()
		vp.size = Vector2i(160, 160)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(vp)

		var drawer := _Canvas.new()
		drawer.painter = func(ci: CanvasItem):
			CellPainter.draw_gem_vector(ci, Rect2(16, 16, 128, 128), col, 1.0)
		vp.add_child(drawer)

		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png("res://assets/images/gems/gem_%d.png" % idx)
		vp.queue_free()

	# 2) Bake static cosmic background (540x960 = half-res, silky smooth with linear filter)
	var bg_vp := SubViewport.new()
	bg_vp.size = Vector2i(540, 960)
	bg_vp.transparent_bg = false
	bg_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(bg_vp)

	var bg_drawer := _Canvas.new()
	bg_drawer.painter = func(ci: CanvasItem):
		var s := Vector2(540, 960)
		var top := Palette.background_top
		var bottom := Palette.background_bottom
		ci.draw_polygon(
			PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
			PackedColorArray([top, top, bottom, bottom]))
		var cx := s.x * 0.5
		for i in 5:
			var k := 1.0 - float(i) * 0.16
			ci.draw_circle(Vector2(cx, s.y * 0.25), s.x * 0.68 * k, Color(0.50, 0.16, 0.90, 0.032))
			ci.draw_circle(Vector2(cx, s.y * 0.25), s.x * 0.42 * k, Color(1.0, 0.72, 0.15, 0.022))
			ci.draw_circle(Vector2(s.x * 0.12, s.y * 0.84), s.x * 0.48 * k, Color(0.62, 0.12, 0.82, 0.024))
			ci.draw_circle(Vector2(s.x * 0.88, s.y * 0.76), s.x * 0.46 * k, Color(0.14, 0.48, 0.98, 0.024))
		_draw_orbit(ci, Vector2(cx, s.y * 0.24), s.x * 0.48, s.x * 0.16, -0.22, Color(1.0, 0.82, 0.25, 0.11))
		_draw_orbit(ci, Vector2(cx, s.y * 0.24), s.x * 0.36, s.x * 0.11, -0.22, Color(1.0, 0.88, 0.45, 0.09))
	bg_vp.add_child(bg_drawer)

	await RenderingServer.frame_post_draw
	var bg_img := bg_vp.get_texture().get_image()
	bg_img.save_png("res://assets/images/cosmic_bg.png")
	bg_vp.queue_free()

	print("Baked 8 gems + cosmic_bg successfully!")
	get_tree().quit()


func _draw_orbit(ci: CanvasItem, center: Vector2, rx: float, ry: float, tilt: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var steps := 48
	for i in steps + 1:
		var ang := float(i) / float(steps) * TAU
		var local := Vector2(cos(ang) * rx, sin(ang) * ry).rotated(tilt)
		pts.append(center + local)
	ci.draw_polyline(pts, color, 1.5, true)
