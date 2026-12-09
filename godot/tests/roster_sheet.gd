extends SceneTree
## Renders all 16 boxers side by side in their own guard and resting face, to check that each one
## reads as a distinct character. Run windowed: godot --path godot --script res://tests/roster_sheet.gd -- out.png [mood]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://roster.png"
	var mood: String = args[1] if args.size() > 1 and args[1] != "-" else ""
	var page: int = int(args[2]) if args.size() > 2 else -1  # 0 or 1: close-up of 8 boxers
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.12, 0.24)
	bg.size = Vector2(1920, 1080)
	root.add_child(bg)
	var order := []
	for c in GameData.circuits(): order.append_array(c.opponents)
	var cols := 8
	var sc := 0.44
	var cell := Vector2(206, 520)
	var org := Vector2(240, 330)
	if page >= 0:
		order = order.slice(page * 8, page * 8 + 8)
		cols = 4; sc = 1.0; cell = Vector2(470, 540); org = Vector2(250, 470)
	var views := []
	for i in order.size():
		var id: String = order[i]
		var def := GameData.opponent(id)
		var look: Dictionary = def.look.duplicate(true)
		look["jaw"] = Styles.of(id).get("jaw", "square")
		look["nose"] = Styles.of(id).get("nose", "")
		var v := BoxerView.new()
		v.set_look(look)
		root.add_child(v)
		var a := BoxAnimator.new("front")
		var o := OpponentAI.new(def, Rng.new(1), GameData.difficulty("normal"))
		views.append([v, a, o, org + Vector2((i % cols) * cell.x, (i / cols) * cell.y), def])
		var lbl := Label.new()
		lbl.text = String(def.get("nickname", id))
		lbl.position = org + Vector2((i % cols) * cell.x - 100, (i / cols) * cell.y + (190 if page < 0 else -440))
		lbl.size = Vector2(200, 30)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 22)
		root.add_child(lbl)
	for f in 40:
		for e in views:
			var t := BoxAnimator.opponent_target(e[2], f / 60.0, 0.0, {})
			if mood != "": t.mood = mood
			e[1].update(1.0 / 60.0, t)
			var p: Dictionary = e[1].pose()
			p["sx"] = e[3].x
			p["sy"] = e[3].y
			p["scale"] = sc
			e[0].pose = p
			e[0].glow = null
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
