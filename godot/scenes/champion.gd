extends Node2D
## MON CHAMPION: make your own boxer (data/champion.json, from src/data/champion.js). The left half
## shows him (tap him to turn him round); the right half has a tab per part (skin, hair, hat...)
## with a card per choice. A free choice is worn at once; a priced one is tried on, and the
## ACHETER button buys it with coins (earned by fighting). Name and nickname at the bottom left.
## Saved in the save's champ, coins and owned.
## Touch: tap. Keyboard / pad: arrows move, LB/RB or Q/E change tab, A / Enter choose, B / Escape back.

const INK := Color(0.05, 0.02, 0.06)
const GOLD := Color("#ffd23a")
const COLS := 3
const PREVIEW := Vector2(400, 800)

var data: Dictionary
var tabs: Array = []
var tab := 0
var sel := 0
var save: Dictionary = {}
var champ: Dictionary = {}   # what is shown, priced choices tried on included
var time := 0.0
var back_view := false
var cheer := 0.0             # the boxer cheers after a purchase
var toast := ""
var toast_t := 0.0
var view: BoxerView
var anim: BoxAnimator
var name_edit: LineEdit
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	data = GameData.champion()
	tabs = data.tabs
	save = GameData.load_save()
	for a in OS.get_cmdline_user_args():  # captures: --coins=n --tab=n
		if a.begins_with("--coins="): save["coins"] = int(a.substr(8))
		if a.begins_with("--tab="): tab = int(a.substr(6))
	champ = GameData.champ_of(save)
	view = BoxerView.new()
	view.view = "front"
	add_child(view)
	anim = BoxAnimator.new("front")
	_refresh_look()
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	name_edit = LineEdit.new()
	name_edit.position = Vector2(110, 168)
	name_edit.size = Vector2(380, 70)
	name_edit.max_length = 12
	name_edit.placeholder_text = "Ton prénom"
	name_edit.text = String(champ.name)
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.add_theme_font_size_override("font_size", 38)
	name_edit.add_theme_font_override("font", _bold)
	name_edit.text_changed.connect(_on_name)
	name_edit.text_submitted.connect(func(_t: String): name_edit.release_focus())
	layer.add_child(name_edit)
	sel = _worn_index()
	Sound.music("title")


func _kind() -> String: return String(tabs[tab][0])


func _opts() -> Array: return data.options[_kind()]


func _worn_index() -> int:
	var worn := String(GameData.champ_of(save)[_kind()])
	for i in _opts().size():
		if String(_opts()[i].id) == worn: return i
	return 0


func _refresh_look() -> void:
	var l := GameData.player_look(save)
	l.merge(GameData.champ_look(champ), true)
	l["headScale"] = 1.15
	view.set_look(l)


func _on_name(t: String) -> void:
	champ["name"] = t
	_store()


## Writes what is worn (never a choice only tried on) to the save.
func _store() -> void:
	var c: Dictionary = GameData.champ_of(save)
	c["name"] = String(champ.name)
	c["nickname"] = String(champ.nickname)
	for k in tabs:
		var kind := String(k[0])
		if GameData.champ_owned(kind, GameData.champ_option(kind, String(champ[kind])), save): c[kind] = champ[kind]
	save["champ"] = c
	GameData.write_save(save)


# ---------------------------------------------------------------- cards

func _tab_rect(i: int) -> Rect2:
	return Rect2(820 + i * 118, 150, 110, 64)


func _card(i: int) -> Rect2:
	var n := _opts().size()
	var rows := int(ceil(n / float(COLS)))
	var h := minf(200.0, 600.0 / rows - 12.0)
	return Rect2(830 + (i % COLS) * 345, 240 + (i / COLS) * (h + 12), 330, h)


func _buy_rect() -> Rect2: return Rect2(1150, 900, 480, 86)


func _pick(i: int) -> void:
	sel = i
	var o: Dictionary = _opts()[i]
	champ[_kind()] = String(o.id)
	_refresh_look()
	if GameData.champ_owned(_kind(), o, save):
		_store()
		Sound.play("menu_select", -6.0)
		if _kind() == "cry": _say(String(o.name))
	else:
		Sound.play("menu_move", -4.0)


func _buy() -> void:
	var o: Dictionary = _opts()[sel]
	if GameData.champ_owned(_kind(), o, save): return
	if not GameData.champ_buy(save, _kind(), o):
		Sound.play("block", -6.0)
		_say("Pas assez de pièces : gagne des combats !")
		return
	_store()
	Sound.play("coin", -2.0, 1.0, 0.0)
	Sound.play("unlock", -6.0, 1.0, 0.0)
	cheer = 1.6
	_say("Acheté : %s !" % o.name)


func _say(s: String) -> void:
	toast = s
	toast_t = 2.2


func _set_tab(t: int) -> void:
	# leaving a tab drops a choice only tried on
	champ = GameData.champ_of(save).merged({"name": champ.name, "nickname": champ.nickname}, true)
	tab = wrapi(t, 0, tabs.size())
	sel = _worn_index()
	_refresh_look()
	Sound.play("page", -6.0)


func _back() -> void:
	_store()
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if name_edit.has_focus(): return
	var mv := Vector2i.ZERO
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_UP: mv.y = -1
			KEY_DOWN: mv.y = 1
			KEY_LEFT: mv.x = -1
			KEY_RIGHT: mv.x = 1
			KEY_Q, KEY_PAGEUP: _set_tab(tab - 1)
			KEY_E, KEY_PAGEDOWN, KEY_TAB: _set_tab(tab + 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: _confirm()
			KEY_N: _nickname()
			KEY_ESCAPE, KEY_BACKSPACE: _back(); return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: mv.y = -1
			JOY_BUTTON_DPAD_DOWN: mv.y = 1
			JOY_BUTTON_DPAD_LEFT: mv.x = -1
			JOY_BUTTON_DPAD_RIGHT: mv.x = 1
			JOY_BUTTON_LEFT_SHOULDER: _set_tab(tab - 1)
			JOY_BUTTON_RIGHT_SHOULDER: _set_tab(tab + 1)
			JOY_BUTTON_A: _confirm()
			JOY_BUTTON_Y: _nickname()
			JOY_BUTTON_B, JOY_BUTTON_START: _back(); return
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		var p: Vector2 = e.position
		if Rect2(40, 30, 260, 80).has_point(p): _back(); return
		if Rect2(100, 340, 600, 740).has_point(p):
			back_view = not back_view
			view.view = "back" if back_view else "front"
			anim = BoxAnimator.new(view.view)
			view.set_look(view.look)
			Sound.play("whoosh", -8.0)
			return
		if Rect2(60, 250, 500, 80).has_point(p): _nickname(); return
		for i in tabs.size():
			if _tab_rect(i).has_point(p): _set_tab(i); return
		if _buy_rect().has_point(p) and not GameData.champ_owned(_kind(), _opts()[sel], save): _buy(); return
		for i in _opts().size():
			if _card(i).has_point(p): _pick(i); return
	if mv != Vector2i.ZERO:
		var n := _opts().size()
		var s := sel + mv.x + mv.y * COLS
		if s >= 0 and s < n: _pick(s)


## A, Enter: wear it, or buy it when it is only tried on.
func _confirm() -> void:
	if GameData.champ_owned(_kind(), _opts()[sel], save): _pick(sel)
	else: _buy()


func _nickname() -> void:
	champ["nickname"] = GameData.random_nickname()
	_store()
	Sound.play("menu_select", -6.0)


func _process(dt: float) -> void:
	time += dt
	cheer = maxf(0.0, cheer - dt)
	toast_t = maxf(0.0, toast_t - dt)
	var P := BoxAnimator.base_pose(view.view)
	if cheer > 0.0:
		P = BoxAnimator.with(P, {"gLy": -460.0, "gRy": -460.0, "gLx": -90.0 if back_view else 90.0, "gRx": 90.0 if back_view else -90.0, "y": -absf(sin(time * 7.0)) * 30.0})
	else:
		P = BoxAnimator.with(P, {"y": -absf(sin(time * 3.2)) * 10.0, "headRot": sin(time * 1.6) * 0.04, "sh": sin(time * 3.2) * 0.1})
	anim.update(dt, {"id": "cheer" if cheer > 0.0 else "idle", "pose": P, "blend": 0.15, "mood": "victory" if cheer > 0.0 else "confident"})
	var po := anim.pose()
	po["sx"] = PREVIEW.x
	po["sy"] = PREVIEW.y + (150.0 if back_view else 0.0)
	po["scale"] = 0.95 if not back_view else 0.85
	view.pose = po
	var args := OS.get_cmdline_user_args()
	if "--shot" in args and time > 0.8:
		get_viewport().get_texture().get_image().save_png(String(args[args.find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


# ---------------------------------------------------------------- drawing

func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := true, w := 1600.0) -> void:
	var f: Font = _bold if bold else _font
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else pos.x
	if outline > 0: draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, INK)
	draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)


func _slant(r: Rect2, k := 14.0) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(k, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(k, 0), Vector2(r.position.x, r.end.y)])


## A gold coin.
func _coin(c: Vector2, r: float) -> void:
	draw_circle(c, r + 3, INK, true, -1.0, true)
	draw_circle(c, r, Color("#e3a81c"), true, -1.0, true)
	draw_circle(c, r * 0.72, Color("#ffd23a"), true, -1.0, true)
	_text("C", c + Vector2(0, r * 0.4), int(r * 1.1), Color("#b57a0c"), 0, HORIZONTAL_ALIGNMENT_CENTER, true, r * 2)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#2a1638"), Color("#13243a"), Color("#06040a"), Color("#06040a")]))
	# spotlight under the boxer
	for k in 6: draw_circle(Vector2(PREVIEW.x, 880), 260 - k * 30, Color(1, 0.9, 0.6, 0.035), true, -1.0, true)
	draw_set_transform(Vector2(PREVIEW.x, 880), 0.0, Vector2(1, 0.22))
	draw_circle(Vector2.ZERO, 230, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_text("MON CHAMPION", Vector2(1340, 110), 70, GOLD, 12, HORIZONTAL_ALIGNMENT_CENTER, true, 1000)
	_text("◀ RETOUR", Vector2(70, 84), 30, Color(1, 1, 1, 0.75), 6)
	_text("Touche-le pour le tourner" if GameData.touch_ui() else "Clique sur lui pour le tourner", Vector2(PREVIEW.x, 360), 22, Color(1, 1, 1, 0.45), 0, HORIZONTAL_ALIGNMENT_CENTER, false, 600)
	# coins
	_coin(Vector2(1745, 64), 24)
	_text(str(int(save.get("coins", 0))), Vector2(1780, 80), 42, GOLD, 8)
	# name plate under the boxer (the LineEdit sits on it) and the nickname
	draw_colored_polygon(_slant(Rect2(96, 160, 410, 86), 16), Color(0.12, 0.08, 0.16, 0.9))
	var nick := String(champ.nickname)
	_text("« %s »" % nick if nick != "" else "Touche ici : un surnom au hasard", Vector2(300, 290), 30, GOLD if nick != "" else Color(1, 1, 1, 0.6), 6, HORIZONTAL_ALIGNMENT_CENTER, true, 600)
	_text("touche ici pour un autre surnom" if nick != "" else "", Vector2(300, 318), 18, Color(1, 1, 1, 0.4), 0, HORIZONTAL_ALIGNMENT_CENTER, false, 600)
	# tabs
	for i in tabs.size():
		var r := _tab_rect(i)
		var on := i == tab
		draw_colored_polygon(_slant(r, 10), GOLD if on else Color(0.16, 0.1, 0.22, 0.95))
		_text(String(tabs[i][1]), r.position + Vector2(r.size.x / 2, 42), 22, INK if on else Color.WHITE, 0, HORIZONTAL_ALIGNMENT_CENTER, true, r.size.x)
	# cards
	var worn := String(GameData.champ_of(save)[_kind()])
	for i in _opts().size():
		var o: Dictionary = _opts()[i]
		var r := _card(i)
		var own := GameData.champ_owned(_kind(), o, save)
		var poly := _slant(r)
		draw_colored_polygon(poly, Color(0.16, 0.1, 0.22, 0.95) if own else Color(0.1, 0.07, 0.13, 0.95))
		Vec.outline(self, poly, GOLD if i == sel else (Color("#7dffb0") if String(o.id) == worn else Color(1, 1, 1, 0.2)), 6.0 if i == sel else (4.0 if String(o.id) == worn else 2.5))
		_card_art(o, r)
		if _short(r) and _kind() in ["skin", "hairStyle", "hair", "eyes", "face", "hat"]:  # head on the left, name on the right
			_text(String(o.name), r.position + Vector2(r.size.x / 2 + 40, r.size.y - 12), 22 if String(o.name).length() < 19 else 19, Color.WHITE, 5, HORIZONTAL_ALIGNMENT_CENTER, true, r.size.x - 100)
		else:
			_text(String(o.name), r.position + Vector2(r.size.x / 2, r.size.y - 16), 24 if _kind() != "cry" else 22, Color.WHITE, 5, HORIZONTAL_ALIGNMENT_CENTER, true, r.size.x - 20)
		if not own:
			_coin(r.position + Vector2(r.size.x - 70, 26), 14)
			_text(str(int(o.price)), r.position + Vector2(r.size.x - 50, 36), 26, GOLD, 5)
	# buy button for a choice tried on
	var o2: Dictionary = _opts()[sel]
	if not GameData.champ_owned(_kind(), o2, save):
		var br := _buy_rect()
		var can := int(save.get("coins", 0)) >= int(o2.price)
		var bp := _slant(br, 20)
		draw_colored_polygon(bp, GOLD.lerp(Color.WHITE, 0.15 * sin(time * 6.0)) if can else Color(0.3, 0.26, 0.34))
		Vec.outline(self, bp, INK, 5)
		_text("ACHETER", br.position + Vector2(150, 58), 44, INK, 0, HORIZONTAL_ALIGNMENT_CENTER, true, 260)
		_coin(br.position + Vector2(330, 43), 22)
		_text(str(int(o2.price)), br.position + Vector2(362, 58), 40, INK, 0)
	else:
		var hint := "Gagne des pièces en combat pour acheter les options dorées"
		_text(hint, Vector2(1340, 950), 24, Color(1, 1, 1, 0.5), 0, HORIZONTAL_ALIGNMENT_CENTER, false, 1000)
	if toast_t > 0.0:
		_text(toast, Vector2(1340, 1040), 34, Color("#7dffb0"), 7, HORIZONTAL_ALIGNMENT_CENTER, true, 1000)
	# the war cry, shouted
	if _kind() == "cry":
		_text(String(GameData.champ_option("cry", String(champ.cry)).name), Vector2(PREVIEW.x, 400), 44, Color("#ff6a3a"), 9, HORIZONTAL_ALIGNMENT_CENTER, true, 760)


## Cards too short for a head above the name (long lists) put the head on the left.
func _short(r: Rect2) -> bool: return r.size.y < 120.0


## What a card shows: a head wearing it, a colour, or the cry.
func _card_art(o: Dictionary, r: Rect2) -> void:
	var c := r.position + Vector2(r.size.x / 2, r.size.y * 0.44)
	var kind := _kind()
	match kind:
		"skin", "hairStyle", "hair", "eyes", "face", "hat":
			var trial := champ.duplicate()
			trial[kind] = String(o.id)
			var l := GameData.champ_look(trial)
			var sk := Vec.pal(Color.html(String(l.skin)))
			sk.shade = Color.html(String(l.skinShade))
			var hs := (r.size.y - 40.0) / 240.0
			if _short(r):
				hs = (r.size.y - 6.0) / 230.0
				c = r.position + Vector2(52, r.size.y / 2)
			draw_set_transform(c + Vector2(0, 34 * hs), 0.0, Vector2.ONE * hs)
			Head.draw(self, {"face": {"eyes": "open", "mouth": "smile", "lid": 0.2, "look": 0.0}, "time": time}, l, sk, Vec.pal(Color.html(String(l.hair))), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"shorts", "trim":
			var col := Color.html(String(o.color))
			var sp := _slant(Rect2(c - Vector2(70, 40), Vector2(140, 70)), 10)
			draw_colored_polygon(sp, col)
			Vec.outline(self, sp, INK, 4)
			if kind == "shorts":
				draw_rect(Rect2(c - Vector2(66, 40), Vector2(132, 14)), Color.html(String(GameData.champ_option("trim", String(champ.trim)).color)))
		"cry":
			_text("« »", c + Vector2(0, 14), 60, Color("#ff6a3a"), 6, HORIZONTAL_ALIGNMENT_CENTER, true, r.size.x)
