extends Node2D
## Title screen: the logo over Nino and the Empress face to face, and the three choices:
## story (continue / start), free fight (opponent select), and restart the story.
## Touch: tap a choice. Keyboard / gamepad: up/down then Enter / A.

const INK := Color(0.05, 0.02, 0.06)

var items: Array = []      # {label, sub, act}
var sel := 0
var time := 0.0
var _font: Font
var _back: BoxerView.Part
var _accent := Color("#ffd23a")
var _bold: FontVariation
var _hero: BoxerView.Part
var _rival: BoxerView.Part


func _ready() -> void:
	_back = BoxerView.Part.new()
	_back.z_index = -2
	_back.paint = _bg
	add_child(_back)
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	GameData.story_fight = false
	GameData.mode = ""; GameData.rules = []; GameData.extra_mods = []; GameData.fight_seed = -1
	Sound.music("title")
	Sound.crowd(-1.0)
	var save := GameData.load_save()
	var n: int = save.story
	var total: int = (GameData.load_json("res://data/story.json").FIGHTS as Array).size()
	if n >= total:
		items.append({"label": "HISTOIRE TERMINÉE", "sub": "Revoir la fin", "act": "ending"})
	elif n > 0:
		items.append({"label": "CONTINUER L’HISTOIRE", "sub": "Combat %d / %d" % [n + 1, total], "act": "story"})
	else:
		items.append({"label": "MODE HISTOIRE", "sub": "La salle du Phare", "act": "story"})
	items.append({"label": "COMBAT LIBRE", "sub": "Choisis ton adversaire", "act": "free"})
	items.append({"label": "MODES DE JEU", "sub": "Tournée, survie, défi du jour, mini-jeu, album", "act": "modes"})
	items.append({"label": "DUEL ENTRE AMIS", "sub": "En ligne, avec un code", "act": "duel"})
	var nsup := 0
	for i in (GameData.tuning().super.levels as Array).size():
		if GameData.super_unlocked(i + 1, save): nsup += 1
	items.append({"label": "SUPER COUPS", "sub": "%d / %d débloqués" % [nsup, (GameData.tuning().super.levels as Array).size()], "act": "supers"})
	items.append({"label": "MON CHAMPION", "sub": "%d pièces" % int(save.get("coins", 0)), "act": "champion"})
	items.append({"label": "VESTIAIRE", "sub": "Gants et objets spéciaux", "act": "locker"})
	items.append({"label": "TROPHÉES", "sub": "%d / %d débloqués" % [(save.trophies as Array).size(), Trophies.all().size()], "act": "trophies"})
	if n > 0: items.append({"label": "RECOMMENCER L’HISTOIRE", "sub": "Efface la progression", "act": "reset"})
	items.append({"label": "CHANGER DE SAUVEGARDE", "sub": "Sauvegarde %d" % maxi(GameData.slot, 1), "act": "slots"})
	_hero = _bust("nino", "confident", Vector2(330, 960), 1.0)
	_rival = _bust("imperia", "smug", Vector2(1590, 960), -1.0)


func _bust(who: String, mood: String, pos: Vector2, facing: float) -> BoxerView.Part:
	var p := BoxerView.Part.new()
	var look := Portrait.look_of(who)
	p.paint = func(ci: CanvasItem) -> void: Portrait.draw(ci, look, mood, 0.3)
	p.position = pos
	p.scale = Vector2(facing, 1.0) * 1.35
	p.modulate = Color(0.75, 0.72, 0.85)
	p.z_index = -1
	add_child(p)
	p.want(0)
	return p


func _item_rect(i: int) -> Rect2:
	return Rect2(660, 366 + i * 66, 600, 60)


func _go(i: int) -> void:
	Sound.play("menu_select", -4.0)
	match String(items[i].act):
		"story", "ending":
			if items[i].act == "ending":
				var s := GameData.load_save(); s.story = (GameData.load_json("res://data/story.json").FIGHTS as Array).size() - 1; s.tries = 0; GameData.write_save(s)
				GameData.story_result = "win"
			get_tree().change_scene_to_file("res://scenes/story.tscn")
		"slots":
			get_tree().change_scene_to_file("res://scenes/slots.tscn")
		"duel":
			get_tree().change_scene_to_file("res://scenes/duel.tscn")
		"modes":
			get_tree().change_scene_to_file("res://scenes/modes.tscn")
		"champion":
			get_tree().change_scene_to_file("res://scenes/champion.tscn")
		"locker":
			get_tree().change_scene_to_file("res://scenes/locker.tscn")
		"supers":
			get_tree().change_scene_to_file("res://scenes/supers.tscn")
		"trophies":
			get_tree().change_scene_to_file("res://scenes/trophies.tscn")
		"free":
			get_tree().change_scene_to_file("res://scenes/menu.tscn")
		"reset":
			var s2 := GameData.load_save(); s2.story = 0; s2.tries = 0; GameData.write_save(s2)
			get_tree().reload_current_scene()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_UP: sel = (sel - 1 + items.size()) % items.size(); Sound.play("menu_move", -6.0)
			KEY_DOWN: sel = (sel + 1) % items.size(); Sound.play("menu_move", -6.0)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: _go(sel)
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: sel = (sel - 1 + items.size()) % items.size()
			JOY_BUTTON_DPAD_DOWN: sel = (sel + 1) % items.size()
			JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_START: _go(sel)
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		for i in items.size():
			if _item_rect(i).has_point(e.position): sel = i; _go(i)


func _process(dt: float) -> void:
	time += dt
	_hero.position.y = 960 + sin(time * 1.6) * 6.0
	_rival.position.y = 960 + sin(time * 1.6 + 1.5) * 6.0
	if "--shot" in OS.get_cmdline_user_args() and time > 0.8:
		get_viewport().get_texture().get_image().save_png(String(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()
	_back.queue_redraw()


func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, w := 1400.0) -> void:
	var f: Font = RetroStyle.font() if RetroStyle.enabled and size_px >= 24 else _bold
	if outline > 0: draw_string_outline(f, Vector2(pos.x - w / 2, pos.y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, outline, INK)
	draw_string(f, Vector2(pos.x - w / 2, pos.y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, col)


func _bg(ci: CanvasItem) -> void:
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#2a0f1c"), Color("#1a1036"), Color("#06040a"), Color("#06040a")]))
	# manga focus lines toward the logo
	var c := Vector2(960, 230)
	for i in 72:
		var a := i * TAU / 72.0 + sin(i * 12.7) * 0.02
		var d := Vector2.from_angle(a)
		var nrm := Vector2(-d.y, d.x)
		var w := 6.0 + 5.0 * sin(i * 3.3 + time * 2.0)
		ci.draw_colored_polygon(PackedVector2Array([c + d * (330 + 20 * sin(i * 7.1)), c + d * 1800 + nrm * w, c + d * 1800 - nrm * w]), Color(1, 0.85, 0.4, 0.08))
	# VS lightning between the two busts
	ci.draw_colored_polygon(PackedVector2Array([Vector2(960, 260), Vector2(1010, 420), Vector2(965, 430), Vector2(1000, 640), Vector2(905, 400), Vector2(950, 392)]), Color(1, 0.85, 0.3, 0.18))


func _draw() -> void:
	var k := 1.0 + 0.03 * sin(time * 3.0)
	var logo_font: Font = RetroStyle.font() if RetroStyle.enabled else _bold
	draw_set_transform(Vector2(960, 230), 0.0 if RetroStyle.enabled else -0.05, Vector2(k, k))
	draw_string_outline(logo_font, Vector2(-700, 40), "COUP DE GRÂCE", HORIZONTAL_ALIGNMENT_CENTER, 1400, 150, 30, INK)
	draw_string_outline(logo_font, Vector2(-700, 40), "COUP DE GRÂCE", HORIZONTAL_ALIGNMENT_CENTER, 1400, 150, 10, Color.WHITE)
	draw_string(logo_font, Vector2(-700, 40), "COUP DE GRÂCE", HORIZONTAL_ALIGNMENT_CENTER, 1400, 150, Color("#ffd23a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_text("LE GAMIN DES DOCKS CONTRE L’IMPÉRATRICE", Vector2(960, 360), 34, Color(1, 1, 1, 0.75), 6)
	for i in items.size():
		var r := _item_rect(i)
		var on := i == sel
		var poly := PackedVector2Array([r.position + Vector2(24, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(24, 0), Vector2(r.position.x, r.end.y)])
		draw_colored_polygon(poly, Color("#ffd23a") if on else Color(0.08, 0.05, 0.12, 0.92))
		Vec.outline(self, poly, INK if on else Color(1, 1, 1, 0.35), 6 if on else 3)
		_text(String(items[i].label), Vector2(960, r.position.y + 34), 34, INK if on else Color.WHITE, 0 if on else 6, 600)
		_text(String(items[i].sub), Vector2(960, r.position.y + 54), 18, Color(INK, 0.8) if on else Color(1, 1, 1, 0.6), 0, 600)
