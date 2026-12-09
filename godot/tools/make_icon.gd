extends SceneTree
## Draws the app icon (a red glove on a gold medallion) into res://icon.png.
## Run: godot --path . -s tools/make_icon.gd

const SIZE := 1024


class Icon extends Node2D:
	func _draw() -> void:
		var c := Vector2(SIZE, SIZE) / 2.0
		draw_rect(Rect2(0, 0, SIZE, SIZE), Color("#1b0f24"))
		for i in 24:  # spotlight rays
			var a := TAU * i / 24.0
			var p := PackedVector2Array([c, c + Vector2.from_angle(a - 0.06) * 900, c + Vector2.from_angle(a + 0.06) * 900])
			draw_colored_polygon(p, Color(1, 0.8, 0.3, 0.07))
		draw_circle(c, 430, Color("#7a4a10"), true, -1.0, true)
		draw_circle(c, 412, Color("#ffd23a"), true, -1.0, true)
		draw_circle(c, 372, Color("#c47a14"), true, -1.0, true)
		draw_circle(c, 360, Color("#2a1636"), true, -1.0, true)
		# glove, tilted, punching up-right
		var g := Transform2D(-0.45, Vector2(1, 1)).translated(c + Vector2(10, 20))
		draw_set_transform_matrix(g)
		draw_rect(Rect2(-120, 150, 240, 150), Color("#f3ece2"))           # cuff
		for k in 3: draw_line(Vector2(-90 + k * 60, 175), Vector2(-90 + k * 60, 280), Color("#b9ad9c"), 10)
		draw_rect(Rect2(-130, 140, 260, 26), Color("#d8cbb8"))
		draw_circle(Vector2(0, -20), 205, Color("#5e0f14"), true, -1.0, true)  # outline
		draw_circle(Vector2(0, -20), 190, Color("#c8202a"), true, -1.0, true)
		draw_circle(Vector2(-150, 60), 95, Color("#5e0f14"), true, -1.0, true)  # thumb
		draw_circle(Vector2(-150, 60), 80, Color("#a8161f"), true, -1.0, true)
		draw_circle(Vector2(-40, -90), 120, Color("#e2363f"), true, -1.0, true)
		draw_circle(Vector2(-70, -120), 50, Color(1, 1, 1, 0.55), true, -1.0, true)
		draw_circle(Vector2(30, -170), 18, Color(1, 1, 1, 0.8), true, -1.0, true)
		draw_arc(Vector2(0, -20), 150, 0.6, 1.9, 24, Color("#7d1219"), 12, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		# impact stars
		for s in [[Vector2(760, 250), 70.0], [Vector2(850, 400), 40.0], [Vector2(640, 150), 34.0]]:
			draw_colored_polygon(Fx.star(s[0], s[1], s[1] * 0.35, 4, 0.0), Color("#fff3b0"))


func _initialize() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = false
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.add_child(Icon.new())
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png("res://icon.png")
	img.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	img.save_png("res://icon_192.png")
	print("icon written")
	quit()
