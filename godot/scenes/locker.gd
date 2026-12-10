extends Node2D
## The locker (VESTIAIRE): pick the gloves you wear and one special item (data/gear.json, from
## src/data/gear.js). Gloves change the look; an item changes the fight a little (its description
## says how). Locked ones say how to win them. Saved as gloves and item.
## Touch: tap a card. Keyboard / pad: arrows, A / Enter to equip, B / Escape back.

const INK := Color(0.05, 0.02, 0.06)
const GOLD := Color("#ffd23a")
const COLS := 5

var gloves: Array = []
var items: Array = []
var save: Dictionary = {}
var sel := Vector2i(0, 0)   # x: column, y: row (0-1 gloves, 2 items)
var time := 0.0
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	gloves = GameData.gear().gloves
	items = GameData.gear().items
	save = GameData.load_save()
	Sound.music("title")


## Card rect of glove i (rows of five) or item i.
func _glove_card(i: int) -> Rect2:
	return Rect2(150 + (i % COLS) * 330, 215 + (i / COLS) * 200, 300, 180)


func _item_card(i: int) -> Rect2:
	return Rect2(150 + i * 275, 665, 255, 180)


func _row_size(row: int) -> int:
	if row < 2: return mini(COLS, gloves.size() - row * COLS)
	return items.size()


func _selected() -> Dictionary:
	if sel.y < 2: return {"what": "gloves", "g": gloves[sel.y * COLS + sel.x]}
	return {"what": "items", "g": items[sel.x]}


func _equip() -> void:
	var s := _selected()
	if not GameData.gear_unlocked(s.g, save):
		Sound.play("block", -6.0)
		return
	save = GameData.load_save()
	save["gloves" if s.what == "gloves" else "item"] = String(s.g.id)
	GameData.write_save(save)
	Sound.play("unlock", -4.0, 1.0, 0.0)


func _back() -> void:
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/title.tscn")


## How to win a locked glove or item.
func _how(g: Dictionary) -> String:
	var u: Dictionary = g.get("unlock", {})
	if u.has("wins"): return "Gagne %d combats" % int(u.wins)
	if u.has("trophy"):
		for t in Trophies.all():
			if t.id == u.trophy: return "Trophée « %s » : %s" % [t.name, t.desc]
	if u.has("beat"):
		var d := GameData.opponent(String(u.beat))
		return "Bats %s « %s »" % [d.name, d.nickname]
	return ""


func _unhandled_input(e: InputEvent) -> void:
	var mv := Vector2i.ZERO
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_UP: mv.y = -1
			KEY_DOWN: mv.y = 1
			KEY_LEFT: mv.x = -1
			KEY_RIGHT: mv.x = 1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: _equip()
			KEY_ESCAPE, KEY_BACKSPACE: _back(); return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: mv.y = -1
			JOY_BUTTON_DPAD_DOWN: mv.y = 1
			JOY_BUTTON_DPAD_LEFT: mv.x = -1
			JOY_BUTTON_DPAD_RIGHT: mv.x = 1
			JOY_BUTTON_A, JOY_BUTTON_X: _equip()
			JOY_BUTTON_B, JOY_BUTTON_START: _back(); return
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		if Rect2(40, 30, 260, 80).has_point(e.position): _back(); return
		for i in gloves.size():
			if _glove_card(i).has_point(e.position): sel = Vector2i(i % COLS, i / COLS); _equip()
		for i in items.size():
			if _item_card(i).has_point(e.position): sel = Vector2i(i, 2); _equip()
	if mv != Vector2i.ZERO:
		sel.y = clampi(sel.y + mv.y, 0, 2)
		sel.x = clampi(sel.x + mv.x, 0, _row_size(sel.y) - 1)
		Sound.play("menu_move", -6.0)


func _process(dt: float) -> void:
	time += dt
	if "--shot" in OS.get_cmdline_user_args() and time > 0.6:
		get_viewport().get_texture().get_image().save_png(String(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := true, w := 1600.0) -> void:
	var f: Font = _bold if bold else _font
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else pos.x
	if outline > 0: draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, INK)
	draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)


func _card_bg(r: Rect2, open: bool, on: bool, worn: bool) -> void:
	var poly := PackedVector2Array([r.position + Vector2(14, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(14, 0), Vector2(r.position.x, r.end.y)])
	draw_colored_polygon(poly, Color(0.16, 0.1, 0.22, 0.95) if open else Color(0.07, 0.05, 0.09, 0.95))
	Vec.outline(self, poly, GOLD if on else (Color("#7dffb0") if worn else Color(1, 1, 1, 0.22)), 6 if on else (4 if worn else 2.5))


func _lock(c: Vector2) -> void:
	draw_rect(Rect2(c + Vector2(-24, -6), Vector2(48, 38)), Color(0.5, 0.46, 0.56))
	draw_arc(c + Vector2(0, -6), 16, PI, TAU, 12, Color(0.5, 0.46, 0.56), 7)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#13243a"), Color("#2a1638"), Color("#06040a"), Color("#06040a")]))
	_text("VESTIAIRE", Vector2(960, 110), 76, GOLD, 12, HORIZONTAL_ALIGNMENT_CENTER)
	_text("◀ RETOUR", Vector2(70, 84), 30, Color(1, 1, 1, 0.75), 6)
	_text("GANTS", Vector2(150, 200), 32, Color(1, 1, 1, 0.85), 6)
	var worn_item := GameData.gear_pick("items", String(save.item), save)
	var worn_glove := GameData.gear_pick("gloves", String(save.gloves), save)
	for i in gloves.size():
		var g: Dictionary = gloves[i]
		var r := _glove_card(i)
		var open := GameData.gear_unlocked(g, save)
		_card_bg(r, open, sel == Vector2i(i % COLS, i / COLS), g.id == worn_glove.id)
		var c := r.position + Vector2(r.size.x / 2, 74)
		if open:
			BoxerView.glove_icon(self, c + Vector2(-40, 0), 34, g, worn_item.get("wire", false))
			BoxerView.glove_icon(self, c + Vector2(40, 0), 34, g, worn_item.get("wire", false))
		else: _lock(c)
		_text(String(g.name) if open else "???", r.position + Vector2(r.size.x / 2, 160), 28, Color.WHITE if open else Color(1, 1, 1, 0.45), 5, HORIZONTAL_ALIGNMENT_CENTER, true, r.size.x)
	_text("OBJET SPÉCIAL", Vector2(150, 650), 32, Color(1, 1, 1, 0.85), 6)
	for i in items.size():
		var it: Dictionary = items[i]
		var r := _item_card(i)
		var open := GameData.gear_unlocked(it, save)
		_card_bg(r, open, sel == Vector2i(i, 2), it.id == worn_item.id)
		var c := r.position + Vector2(r.size.x / 2, 74)
		if open: _item_icon(String(it.id), c)
		else: _lock(c)
		_text(String(it.name) if open else "???", r.position + Vector2(r.size.x / 2, 160), 26, Color.WHITE if open else Color(1, 1, 1, 0.45), 5, HORIZONTAL_ALIGNMENT_CENTER, true, r.size.x)
	# the selected one, in words
	var s := _selected()
	var open_s := GameData.gear_unlocked(s.g, save)
	_text(String(s.g.name).to_upper() if open_s else "VERROUILLÉ", Vector2(960, 920), 40, GOLD if open_s else Color(1, 1, 1, 0.6), 8, HORIZONTAL_ALIGNMENT_CENTER)
	_text(String(s.g.desc) if open_s else _how(s.g), Vector2(960, 968), 28, Color(1, 1, 1, 0.85), 0, HORIZONTAL_ALIGNMENT_CENTER, false)
	var hint := "Touche une carte pour t’équiper" if GameData.touch_ui() else "Flèches et A pour t’équiper — Échap : retour"
	_text(hint, Vector2(960, 1050), 24, Color(1, 1, 1, 0.5), 0, HORIZONTAL_ALIGNMENT_CENTER, false)


## A little drawing for each special item.
func _item_icon(id: String, c: Vector2) -> void:
	match id:
		"aucun":
			BoxerView.glove_icon(self, c, 40, {"color": "#16b59a", "trim": "#f4f1e8"})
		"barbele":
			BoxerView.glove_icon(self, c, 40, {"color": "#8a2a2a", "trim": "#cccccc"}, true)
		"piment":
			var body := Vec.path(c + Vector2(-50, -20)).cubic(c + Vector2(-20, 40), c + Vector2(40, 50), c + Vector2(60, 10)).cubic(c + Vector2(30, 20), c + Vector2(0, 0), c + Vector2(-30, -34)).done()
			Vec.cel(self, body, Vec.pal(Color("#e3242b")), 5, 0.8)
			Vec.cel(self, Vec.ellipse(c + Vector2(-46, -34), Vector2(16, 10), 0.6), Vec.pal(Color("#3d9a3a")), 4, 0.5)
			draw_colored_polygon(Flame.shape(c + Vector2(62, 8), 14, 2.0, 4, time, 1, Vector2.RIGHT), Color("#ffb02e"))
		"ressort":
			var pts := PackedVector2Array()
			for k in 13: pts.append(c + Vector2(-50 + k * 8.3, (-22 if k % 2 else 22)))
			draw_polyline(pts, INK, 14, true)
			draw_polyline(pts, Color("#c8ccd6"), 8, true)
			BoxerView.glove_icon(self, c + Vector2(58, 0), 26, {"color": "#16b59a", "trim": "#f4f1e8"})
		"plume":
			var fp := Vec.path(c + Vector2(-40, 50)).cubic(c + Vector2(-30, -10), c + Vector2(10, -50), c + Vector2(50, -60)).cubic(c + Vector2(30, -10), c + Vector2(0, 30), c + Vector2(-40, 50)).done()
			Vec.cel(self, fp, Vec.pal(Color("#f4f1e8")), 4, 0.6)
			Vec.stroke(self, Vec.path(c + Vector2(-46, 58)).quad(c + Vector2(0, -10), c + Vector2(48, -58)).done(), Color(0.5, 0.5, 0.6), 3)
		"trefle":
			for k in 4:
				var a := k * TAU / 4.0 + 0.785
				Vec.cel(self, Vec.ellipse(c + Vector2(cos(a), sin(a)) * 24 + Vector2(0, -6), Vector2(22, 22)), Vec.pal(Color("#2fae4a")), 4, 0.6)
			Vec.stroke(self, Vec.path(c + Vector2(0, 0)).quad(c + Vector2(8, 34), c + Vector2(24, 58)).done(), Color("#1f7a32"), 6)
