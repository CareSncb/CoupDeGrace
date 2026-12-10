extends SceneTree
## Draws a sheet of big opponent heads in several moods, to tune the faces.
## Run: godot --path . -s tools/face_sheet.gd -- <out.png> [mood]

class Sheet extends Node2D:
	var mood := "focus"
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 1080), Color("#d9d2c4"))
		var ids := GameData.all_opponent_ids()
		for i in ids.size():
			var id: String = ids[i]
			var def := GameData.opponent(id)
			var look: Dictionary = def.look.duplicate(true)
			look["jaw"] = Styles.of(id).get("jaw", "square")
			look["nose"] = Styles.of(id).get("nose", "")
			var skin := Vec.pal(Color.html(look.skin))
			skin.shade = Color.html(look.get("skinShade", look.skin)).lerp(skin.shade, 0.35)
			var hair := Vec.pal(Color.html(look.get("hair", "#222222")))
			var md: String = mood if mood != "own" else String(Styles.of(id).get("mood", "focus"))
			draw_set_transform(Vector2(140 + (i % 8) * 235, 200 + (i / 8) * 350), 0.0, Vector2(1.5, 1.5))
			Head.draw(self, {"face": BoxAnimator.MOODS.get(md, {}), "time": 0.3}, look, skin, hair, false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var s := Sheet.new()
	if a.size() > 1: s.mood = a[1]
	vp.add_child(s)
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(a[0])
	quit()
