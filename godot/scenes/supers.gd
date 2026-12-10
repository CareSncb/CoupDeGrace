extends Node2D
## Super punches (tuning.super.levels), each unlocked by a story fight or a free-fight win, and
## the element of the lit arrow (tuning.elements: fire, ice, lightning). Pick the super to use in
## fights (saved as superLevel) and the element (saved as element). A locked one says what opens it;
## each card shows how its KO finishes (render/finish.gd).
## Touch: tap a card or an element. Keyboard / pad: up/down, A / Enter to equip, left/right for the
## element, B / Escape back.

const INK := Color(0.05, 0.02, 0.06)
const COLORS := [Color("#ffd23a"), Color("#9fe8ff"), Color("#ff6a3c"), Color("#ff9a1a"), Color("#fff0a0")]

var levels: Array = []
var elements: Array = []
const FINISH_NAMES := {"spin": "TOUPIE", "ice": "BLOC DE GLACE", "zap": "ÉLECTROCUTÉ", "launch": "ENVOLÉ", "flatten": "CRÊPE", "wall": "DANS LES CORDES", "blast": "EXPLOSION"}
var save: Dictionary = {}
var sel := 0
var time := 0.0
var scroll := 0.0  # the list is taller than the screen: it follows the selection
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	levels = GameData.tuning().super.levels
	elements = GameData.tuning().get("elements", [])
	save = GameData.load_save()
	sel = GameData.equipped_super() - 1
	Sound.music("title")


func _card(i: int) -> Rect2:
	return Rect2(300, 330 + i * 108 - scroll, 1320, 96)


func _el_rect(k: int) -> Rect2:
	return Rect2(960 - 520 + k * 360, 150, 320, 140)


## Picks the element of the arrow, if unlocked.
func _pick_element(k: int) -> void:
	var id := String(elements[k].id)
	if not GameData.element_unlocked(id, save):
		Sound.play("block", -6.0)
		return
	save = GameData.load_save()
	save.element = id
	GameData.write_save(save)
	Sound.play({"glace": "ice_freeze", "foudre": "zap_shock"}.get(id, "fire_whoosh"), -6.0, 1.0, 0.0)


## The boxer whose story fight gives this super (unlock = story fights won).
func _story_opp(unlock: int) -> String:
	var F: Array = GameData.load_json("res://data/story.json").FIGHTS
	if unlock < 1 or unlock > F.size(): return ""
	return String(GameData.opponent(String(F[unlock - 1].opp)).name)


func _equip(i: int) -> void:
	if not GameData.super_unlocked(i + 1, save):
		Sound.play("block", -6.0)
		return
	save = GameData.load_save()
	save.superLevel = i + 1
	GameData.write_save(save)
	Sound.play("unlock", -4.0, 1.0, 0.0)


func _back() -> void:
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _unhandled_input(e: InputEvent) -> void:
	var mv := 0
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_UP: mv = -1
			KEY_DOWN: mv = 1
			KEY_LEFT, KEY_RIGHT: _pick_element(posmod(_el_index() + (1 if e.physical_keycode == KEY_RIGHT else -1), elements.size()))
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: _equip(sel)
			KEY_ESCAPE, KEY_BACKSPACE: _back(); return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: mv = -1
			JOY_BUTTON_DPAD_DOWN: mv = 1
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT: _pick_element(posmod(_el_index() + (1 if e.button_index == JOY_BUTTON_DPAD_RIGHT else -1), elements.size()))
			JOY_BUTTON_A, JOY_BUTTON_X: _equip(sel)
			JOY_BUTTON_B, JOY_BUTTON_START: _back(); return
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		if Rect2(40, 30, 260, 80).has_point(e.position): _back(); return
		for k in elements.size():
			if _el_rect(k).has_point(e.position): _pick_element(k); return
		for i in levels.size():
			if _card(i).position.y < 300.0: continue
			if _card(i).has_point(e.position): sel = i; _equip(i)
	if mv != 0:
		sel = clampi(sel + mv, 0, levels.size() - 1)
		Sound.play("menu_move", -6.0)


func _process(dt: float) -> void:
	time += dt
	var want := clampf(sel * 108.0 - 330.0, 0.0, maxf(0.0, levels.size() * 108.0 - 680.0))
	scroll = lerpf(scroll, want, minf(1.0, dt * 10.0))
	if "--shot" in OS.get_cmdline_user_args() and time > 0.6:
		get_viewport().get_texture().get_image().save_png(String(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


func _el_index() -> int:
	for k in elements.size():
		if String(elements[k].id) == String(save.get("element", "feu")): return k
	return 0


func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := true) -> void:
	var f: Font = _bold if bold else _font
	var w := 1400.0
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else pos.x
	if outline > 0: draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, INK)
	draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#2a0f1c"), Color("#3a1408"), Color("#06040a"), Color("#06040a")]))
	_text("SUPER COUPS", Vector2(960, 96), 66, Color("#ffd23a"), 12, HORIZONTAL_ALIGNMENT_CENTER)
	# the element of the arrow: three medallions
	var cur := GameData.chosen_element(save)
	for k in elements.size():
		var E: Dictionary = elements[k]
		var er := _el_rect(k)
		var open := GameData.element_unlocked(String(E.id), save)
		var on := String(E.id) == cur
		var ecol := Color(String(E.color))
		var pl := PackedVector2Array([er.position + Vector2(18, 0), Vector2(er.end.x, er.position.y), er.end - Vector2(18, 0), Vector2(er.position.x, er.end.y)])
		draw_colored_polygon(pl, Color(ecol.darkened(0.75), 0.95) if open else Color(0.08, 0.06, 0.1, 0.95))
		Vec.outline(self, pl, ecol if on else Color(1, 1, 1, 0.25), 5 if on else 2)
		var ec := er.position + Vector2(64, 70)
		if open:
			match String(E.id):
				"glace": ElementFx.ice_glove(self, ec, 30, time, 1.0, 1.0, false); ElementFx.ice_glove(self, ec, 30, time, 1.0, 1.0, true)
				"foudre": ElementFx.zap_glove(self, ec, 30, time, 1.0, 1.0, false); ElementFx.zap_glove(self, ec, 30, time, 1.0, 1.0, true)
				_: Flame.draw(self, ec, 30, time, 1.0, k)
			draw_circle(ec, 22, INK)
			draw_circle(ec, 18, ecol)
		else:
			draw_rect(Rect2(ec + Vector2(-20, -6), Vector2(40, 32)), Color(0.5, 0.46, 0.56))
			draw_arc(ec + Vector2(0, -6), 13, PI, TAU, 12, Color(0.5, 0.46, 0.56), 6)
		_text(String(E.name), er.position + Vector2(120, 60), 34, Color.WHITE if open else Color(1, 1, 1, 0.45), 6)
		var esub := "CHOISI" if on else ("Choisir" if open else "Bats " + String(GameData.opponent(String(E.beat)).name))
		_text(esub, er.position + Vector2(120, 98), 18, ecol if on else Color(1, 1, 1, 0.6), 4, HORIZONTAL_ALIGNMENT_LEFT, on)
	if elements.size() > 0:
		var cd := String(elements[_el_index_of(cur)].desc)
		_text(cd, Vector2(960, 322), 22, Color(1, 1, 1, 0.7), 0, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text("◀ RETOUR", Vector2(70, 84), 30, Color(1, 1, 1, 0.75), 6)
	var eq := int(save.superLevel)
	for i in levels.size():
		var L: Dictionary = levels[i]
		var r := _card(i)
		if r.position.y < 330.0 or r.end.y > 1010.0: continue  # scrolled out
		var open := GameData.super_unlocked(i + 1, save)
		var on := i == sel
		var col: Color = COLORS[i % COLORS.size()]
		var poly := PackedVector2Array([r.position + Vector2(20, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(20, 0), Vector2(r.position.x, r.end.y)])
		draw_colored_polygon(poly, Color(col.darkened(0.7), 0.95) if open else Color(0.08, 0.06, 0.1, 0.95))
		Vec.outline(self, poly, col if on else (Color(col, 0.5) if open else Color(1, 1, 1, 0.2)), 5 if on else 2.5)
		# the emblem: a fist in flames for the unlocked ones, a padlock otherwise
		var c := r.position + Vector2(100, 46)
		if open:
			draw_colored_polygon(Flame.shape(c + Vector2(0, 26), 30, 2.2, 5, time + i, i, Vector2.UP), Color(col, 0.9))
			draw_circle(c + Vector2(0, 6), 26, INK)
			draw_circle(c + Vector2(0, 6), 21, Color("#e83a3a"))
		else:
			draw_rect(Rect2(c + Vector2(-24, -6), Vector2(48, 38)), Color(0.5, 0.46, 0.56))
			draw_arc(c + Vector2(0, -6), 16, PI, TAU, 12, Color(0.5, 0.46, 0.56), 7)
		_text(String(L.name) if open else "???", r.position + Vector2(190, 46), 40, Color.WHITE if open else Color(1, 1, 1, 0.5), 8)
		var sub := String(L.desc) if open else ("Bats %s en combat libre (circuit Sauvage)" % GameData.opponent(String(L.beat)).name if L.has("beat") else "Bats %s en mode histoire" % _story_opp(int(L.unlock)))
		_text(sub, r.position + Vector2(190, 82), 24, Color(1, 1, 1, 0.75), 0, HORIZONTAL_ALIGNMENT_LEFT, false)
		if open and eq == i + 1:
			_text("ÉQUIPÉ", r.position + Vector2(1150, 48), 34, col, 6)
		if open: _text("K.-O. : " + String(FINISH_NAMES.get(String(L.get("finish", "spin")), "")), r.position + Vector2(1080, 84), 20, Color(1, 1, 1, 0.6), 0, HORIZONTAL_ALIGNMENT_LEFT, false)
	var hint := "Touche un super coup ou un élément pour le choisir" if GameData.touch_ui() else "Haut/bas et A : super coup — Gauche/droite : élément — Échap : retour"
	_text(hint, Vector2(960, 1050), 24, Color(1, 1, 1, 0.55), 0, HORIZONTAL_ALIGNMENT_CENTER, false)


func _el_index_of(id: String) -> int:
	for k in elements.size():
		if String(elements[k].id) == id: return k
	return 0
