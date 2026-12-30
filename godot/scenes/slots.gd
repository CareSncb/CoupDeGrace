extends Node2D
## Save select, shown at launch: three slots, each with where its story stands (fight, chapter),
## its trophies and wins, or "new game". Picking one opens the title screen on that save, ready
## to continue. Erase: the small button on a card (or Delete / Y), then confirm with a second press.
## Touch: tap a card. Keyboard / gamepad: up/down, Enter / A.

const INK := Color(0.05, 0.02, 0.06)

var sel := 0
var time := 0.0
var confirm := -1          # slot waiting for the second press to be erased
var info: Array = []       # per slot: {used, story, total, chapter, trophies, wins}
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	Sound.music("title")
	Sound.crowd(-1.0)
	_read()
	if GameData.slot > 0: sel = GameData.slot - 1


func _read() -> void:
	info.clear()
	var total: int = (GameData.load_json("res://data/story.json").FIGHTS as Array).size()
	var trophies := Trophies.all().size()
	for i in range(1, GameData.SLOTS + 1):
		var used := GameData.slot_used(i)
		var s := GameData.load_save(i)
		info.append({"used": used, "story": int(s.story), "total": total, "chapter": _chapter(int(s.story)),
			"trophies": (s.trophies as Array).size(), "of": trophies, "wins": int(s.wins)})


## Circuit name of story fight n (the one to play next).
func _chapter(n: int) -> String:
	var k := 0
	for c in GameData.circuits():
		if c.get("bonus", false): continue  # not in the story
		k += (c.opponents as Array).size()
		if n < k: return String(c.name)
	return "Histoire terminée"


func _card(i: int) -> Rect2:
	return Rect2(470, 300 + i * 220, 980, 190)


func _erase_btn(i: int) -> Rect2:
	var r := _card(i)
	return Rect2(r.end.x - 210, r.end.y - 62, 180, 46)


func _pick(i: int) -> void:
	Sound.play("menu_select", -4.0)
	GameData.slot = i + 1
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _erase(i: int) -> void:
	if not info[i].used: return
	if confirm != i:
		confirm = i
		Sound.play("block", -6.0)
		return
	GameData.erase_slot(i + 1)
	confirm = -1
	Sound.play("glass_break", -8.0)
	_read()


func _unhandled_input(e: InputEvent) -> void:
	var mv := 0
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_UP: mv = -1
			KEY_DOWN: mv = 1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: _pick(sel)
			KEY_DELETE, KEY_BACKSPACE: _erase(sel)
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: mv = -1
			JOY_BUTTON_DPAD_DOWN: mv = 1
			JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_START: _pick(sel)
			JOY_BUTTON_Y: _erase(sel)
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		for i in GameData.SLOTS:
			if info[i].used and _erase_btn(i).has_point(e.position): sel = i; _erase(i); return
			if _card(i).has_point(e.position): sel = i; _pick(i); return
	if mv != 0:
		sel = clampi(sel + mv, 0, GameData.SLOTS - 1)
		confirm = -1
		Sound.play("menu_move", -6.0)


func _process(dt: float) -> void:
	time += dt
	if "--shot" in OS.get_cmdline_user_args() and time > 0.6:
		get_viewport().get_texture().get_image().save_png(String(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, align := HORIZONTAL_ALIGNMENT_CENTER, w := 1400.0, bold := true) -> void:
	var f: Font = RetroStyle.font() if RetroStyle.enabled and size_px >= 24 else (_bold if bold else _font)
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else pos.x
	if outline > 0: draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, INK)
	draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#2a0f1c"), Color("#1a1036"), Color("#06040a"), Color("#06040a")]))
	for i in 3:
		var x := 960.0 + sin(time * 0.3 + i * 2.1) * 700.0
		draw_polygon(PackedVector2Array([Vector2(x - 40, -10), Vector2(x + 40, -10), Vector2(x + 380, 1100), Vector2(x - 380, 1100)]),
			PackedColorArray([Color(1, 0.9, 0.6, 0.06), Color(1, 0.9, 0.6, 0.06), Color(1, 0.9, 0.6, 0.0), Color(1, 0.9, 0.6, 0.0)]))
	_text("COUP DE GRÂCE", Vector2(960, 150), 96, Color("#ffd23a"), 14)
	_text("CHOISIS TA SAUVEGARDE", Vector2(960, 230), 36, Color.WHITE, 8)
	for i in GameData.SLOTS:
		var d: Dictionary = info[i]
		var r := _card(i)
		var on := i == sel
		var poly := PackedVector2Array([r.position + Vector2(22, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(22, 0), Vector2(r.position.x, r.end.y)])
		draw_polygon(poly, PackedColorArray([Color(0.22, 0.12, 0.05, 0.95) if on else Color(0.12, 0.08, 0.16, 0.92),
			Color(0.22, 0.12, 0.05, 0.95) if on else Color(0.12, 0.08, 0.16, 0.92), Color(0.05, 0.03, 0.07, 0.95), Color(0.05, 0.03, 0.07, 0.95)]))
		if on:
			var g := 0.5 + 0.5 * sin(time * 6.0)
			var halo := PackedVector2Array()
			for q in poly: halo.append(q + (q - r.get_center()).normalized() * (6 + g * 4))
			Vec.outline(self, halo, Color(1, 0.85, 0.3, 0.6 + g * 0.4), 5)
		Vec.outline(self, poly, Color("#ffd23a") if on else Color(1, 1, 1, 0.3), 3)
		_text(str(i + 1), r.position + Vector2(90, 128), 110, Color("#ffd23a") if on else Color(1, 1, 1, 0.5), 10)
		var x := r.position.x + 190
		if not d.used:
			_text("NOUVELLE PARTIE", Vector2(x, r.position.y + 90), 50, Color.WHITE, 8, HORIZONTAL_ALIGNMENT_LEFT)
			_text("Emplacement libre", Vector2(x, r.position.y + 140), 26, Color(1, 1, 1, 0.6), 0, HORIZONTAL_ALIGNMENT_LEFT, 1400.0, false)
			continue
		var done: bool = d.story >= d.total
		var head := "HISTOIRE TERMINÉE" if done else "COMBAT %d / %d" % [d.story + 1, d.total]
		_text(head, Vector2(x, r.position.y + 72), 46, Color.WHITE, 8, HORIZONTAL_ALIGNMENT_LEFT)
		_text(String(d.chapter) if not done else "Le Phare est une légende", Vector2(x, r.position.y + 112), 26, Color("#ffcf8a"), 0, HORIZONTAL_ALIGNMENT_LEFT, 1400.0, false)
		_text("Trophées %d / %d     Victoires %d" % [d.trophies, d.of, d.wins], Vector2(x, r.position.y + 156), 24, Color(1, 1, 1, 0.7), 0, HORIZONTAL_ALIGNMENT_LEFT, 1400.0, false)
		# progress bar along the top edge
		var w := (r.size.x - 260) * clampf(float(d.story) / float(d.total), 0.0, 1.0)
		draw_rect(Rect2(x, r.position.y + 18, r.size.x - 260, 8), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(x, r.position.y + 18, w, 8), Color("#ffd23a"))
		var eb := _erase_btn(i)
		var ask := confirm == i
		draw_rect(eb, Color("#c0392b") if ask else Color(1, 1, 1, 0.08))
		draw_rect(eb, Color("#ff6a5a") if ask else Color(1, 1, 1, 0.3), false, 2.0)
		_text("CONFIRMER ?" if ask else "✕ EFFACER", eb.get_center() + Vector2(0, 8), 20, Color.WHITE, 0, HORIZONTAL_ALIGNMENT_CENTER, eb.size.x)
	_text("Touche une sauvegarde pour jouer" if GameData.touch_ui() else "Flèches et A pour jouer — Suppr : effacer", Vector2(960, 1050), 24, Color(1, 1, 1, 0.55), 0, HORIZONTAL_ALIGNMENT_CENTER, 1400.0, false)
