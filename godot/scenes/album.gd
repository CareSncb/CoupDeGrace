extends Node2D
## ALBUM DE CARTES: one card per boxer, in circuit order. A boxer you have beaten shows his card
## (portrait, nickname, origin, record, quote); one you have not is a dark silhouette. A gold card
## ("gold" in the save) is won by beating him in Difficile, in the mirror, or taking 3 hits at most.
## Left: the grid (6 per row, scrolls). Right: the selected card, big.
## Touch: tap a card. Keyboard / pad: arrows, B / Escape back.

const INK := Color(0.05, 0.02, 0.06)
const GOLD := Color("#ffd23a")
const COLS := 6
const CELL := Vector2(170, 200)

var ids: Array = []
var save: Dictionary = {}
var sel := 0
var scroll := 0.0
var time := 0.0
var _font: Font
var _bold: FontVariation
var _circ := {}   # boxer id -> circuit dictionary


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	save = GameData.load_save()
	ids = GameData.all_opponents()
	for c in GameData.circuits():
		for id in c.opponents: _circ[id] = c
	for a in OS.get_cmdline_user_args():  # captures: --demoAlbum (some cards won, some gold)
		if a == "--demoAlbum":
			for i in 30: save.beaten[ids[i]] = 1
			for i in [0, 3, 7, 12, 20]: save.gold[ids[i]] = true
			sel = 3
	Sound.music("title")


func _beaten(id: String) -> bool: return (save.beaten as Dictionary).has(id)


func _gold(id: String) -> bool: return (save.get("gold", {}) as Dictionary).has(id)


func _cell(i: int) -> Rect2:
	return Rect2(Vector2(60 + (i % COLS) * (CELL.x + 12), 200 + (i / COLS) * (CELL.y + 14) - scroll), CELL)


func _follow() -> void:
	var top := (sel / COLS) * (CELL.y + 14)
	if top - scroll < 0.0: scroll = top
	if top + CELL.y - scroll > 840.0: scroll = top + CELL.y - 840.0


func _back() -> void:
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/modes.tscn")


func _unhandled_input(e: InputEvent) -> void:
	var mv := Vector2i.ZERO
	if e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_UP: mv.y = -1
			KEY_DOWN: mv.y = 1
			KEY_LEFT: mv.x = -1
			KEY_RIGHT: mv.x = 1
			KEY_ESCAPE, KEY_BACKSPACE: _back(); return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: mv.y = -1
			JOY_BUTTON_DPAD_DOWN: mv.y = 1
			JOY_BUTTON_DPAD_LEFT: mv.x = -1
			JOY_BUTTON_DPAD_RIGHT: mv.x = 1
			JOY_BUTTON_B, JOY_BUTTON_START: _back(); return
	elif e is InputEventScreenDrag:
		scroll = clampf(scroll - e.relative.y, 0.0, _max_scroll())
		return
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		scroll = clampf(scroll + (-60.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 60.0), 0.0, _max_scroll())
		return
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		var p: Vector2 = e.position
		if Rect2(40, 30, 260, 80).has_point(p): _back(); return
		for i in ids.size():
			if _cell(i).has_point(p) and p.y > 180: sel = i; Sound.play("page", -6.0); return
		return
	if mv != Vector2i.ZERO:
		sel = clampi(sel + mv.x + mv.y * COLS, 0, ids.size() - 1)
		_follow()
		Sound.play("menu_move", -6.0)


func _max_scroll() -> float:
	return maxf(0.0, ceil(ids.size() / float(COLS)) * (CELL.y + 14) - 840.0)


func _process(dt: float) -> void:
	time += dt
	var args := OS.get_cmdline_user_args()
	if "--shot" in args and time > 0.8:
		get_viewport().get_texture().get_image().save_png(String(args[args.find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, bold := true, w := 1600.0) -> void:
	var f: Font = _bold if bold else _font
	if outline > 0: draw_string_outline(f, Vector2(pos.x - w / 2, pos.y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, outline, INK)
	draw_string(f, Vector2(pos.x - w / 2, pos.y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, col)


func _head(id: String, c: Vector2, s: float, dark: bool) -> void:
	if ArcadeSprite.draw_portrait(self, id, c, 220.0 * s, dark): return
	var def := GameData.opponent(id)
	var look: Dictionary = def.look.duplicate(true)
	look["jaw"] = Styles.of(id).get("jaw", "square")
	look["nose"] = Styles.of(id).get("nose", "")
	var mood: String = Styles.of(id).get("mood", "focus")
	if dark:
		for k in ["skin", "skinShade", "hair", "top", "eyes", "lips", "trim"]: if look.has(k): look[k] = "#08060c"
	var sk := Vec.pal(Color.html(String(look.skin)))
	draw_set_transform(c, 0.0, Vector2.ONE * s)
	Head.draw(self, {"face": BoxAnimator.MOODS.get(mood, {}), "time": time}, look, sk, Vec.pal(Color.html(String(look.get("hair", "#222222")))), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A card frame: circuit colour, or gold with a shine sweeping across.
func _frame(r: Rect2, col: Color, gold: bool, on: bool) -> void:
	draw_rect(r.grow(5), INK)
	draw_rect(r, (GOLD if gold else col).darkened(0.25))
	draw_rect(r.grow(-10), Color(0.1, 0.07, 0.14))
	if gold:
		var x := fmod(time * 300.0, r.size.x * 3.0) - r.size.x
		var sh := PackedVector2Array([Vector2(x, 0), Vector2(x + 40, 0), Vector2(x - 40, r.size.y), Vector2(x - 80, r.size.y)])
		var clip := Geometry2D.intersect_polygons(sh, PackedVector2Array([Vector2.ZERO, Vector2(r.size.x, 0), r.size, Vector2(0, r.size.y)]))
		for q in clip:
			var moved := PackedVector2Array()
			for v in q: moved.append(v + r.position)
			draw_colored_polygon(moved, Color(1, 1, 0.8, 0.25))
	if on: Vec.outline(self, PackedVector2Array([r.position - Vector2(9, 9), Vector2(r.end.x + 9, r.position.y - 9), r.end + Vector2(9, 9), Vector2(r.position.x - 9, r.end.y + 9)]), Color.WHITE, 5)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#2a1a40"), Color("#14243a"), Color("#06040a"), Color("#06040a")]))
	var got := 0
	var golds := 0
	for id in ids:
		if _beaten(id): got += 1
		if _gold(id): golds += 1
	# the grid
	for i in ids.size():
		var r := _cell(i)
		if r.end.y < 170 or r.position.y > 1080: continue
		var id: String = ids[i]
		var c: Dictionary = _circ[id]
		_frame(r, Color.html(String(c.color)), _gold(id), i == sel)
		_head(id, r.position + Vector2(r.size.x / 2, 92), 0.62, not _beaten(id))
		var nk := String(GameData.opponent(id).get("nickname", "")).to_upper()
		if _beaten(id): _text(nk, r.position + Vector2(r.size.x / 2, r.size.y - 16), 17 if nk.length() <= 12 else 13, Color.WHITE, 4, true, r.size.x - 10)
		else: _text("???", r.position + Vector2(r.size.x / 2, r.size.y - 16), 24, Color(1, 1, 1, 0.5), 0, true, r.size.x)
	# a band over the scrolled grid for the title
	draw_rect(Rect2(0, 0, 1920, 178), Color("#1e1630"))
	_text("◀ RETOUR", Vector2(170, 84), 30, Color(1, 1, 1, 0.75), 6, true, 260)
	_text("ALBUM DE CARTES", Vector2(960, 100), 72, GOLD, 12)
	_text("%d / %d cartes   •   %d en or" % [got, ids.size(), golds], Vector2(960, 158), 30, Color.WHITE, 5)
	# the big card
	var id2: String = ids[sel]
	var big := Rect2(1190, 200, 670, 840)
	var cc: Dictionary = _circ[id2]
	_frame(big, Color.html(String(cc.color)), _gold(id2), false)
	var d := GameData.opponent(id2)
	var mid := big.position.x + big.size.x / 2
	_text(String(cc.name).to_upper(), Vector2(mid, big.position.y + 56), 28, Color.html(String(cc.color)), 5, true, 600)
	_head(id2, Vector2(mid, big.position.y + 260), 1.35, not _beaten(id2))
	if not _beaten(id2):
		_text("???", Vector2(mid, big.position.y + 520), 72, Color(1, 1, 1, 0.6), 8, true, 600)
		_text("Bats ce boxeur pour gagner sa carte !", Vector2(mid, big.position.y + 620), 30, Color.WHITE, 5, true, 620)
		return
	_text(String(d.name), Vector2(mid, big.position.y + 480), 44, Color.WHITE, 8, true, 640)
	_text("« %s »" % String(d.get("nickname", "")), Vector2(mid, big.position.y + 528), 34, GOLD, 6, true, 640)
	_text("Vient de : %s" % String(d.get("origin", "")), Vector2(mid, big.position.y + 580), 24, Color(1, 1, 1, 0.85), 0, false, 640)
	_text("Palmarès : %s   •   Vie : %d" % [String(d.get("record", "")), int(d.health)], Vector2(mid, big.position.y + 616), 24, Color(1, 1, 1, 0.85), 0, false, 640)
	_wrap("« %s »" % String(d.get("quote", "")), Vector2(big.position.x + 40, big.position.y + 670), 26, big.size.x - 80, Color("#ffd8f0"))
	_text("Battu %d fois" % int(save.beaten[id2]), Vector2(mid, big.end.y - 66), 26, Color("#7dffb0"), 5, true, 600)
	if _gold(id2): _text("★ CARTE EN OR ★", Vector2(mid, big.end.y - 26), 30, GOLD, 6, true, 600)
	else: _text("Carte en or : gagne en Difficile, en Miroir ou sans prendre plus de 3 coups", Vector2(mid, big.end.y - 26), 17, Color(1, 1, 1, 0.6), 0, false, 640)


func _wrap(s: String, pos: Vector2, size_px: int, w: float, col: Color) -> void:
	var line := ""
	var y := pos.y
	for word in s.split(" "):
		var t := word if line == "" else line + " " + word
		if _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > w and line != "":
			draw_string(_font, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, col)
			y += size_px * 1.25
			line = word
		else: line = t
	draw_string(_font, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, col)
