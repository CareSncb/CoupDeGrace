extends Node2D
## Opponent select: the four circuits in rows, four boxers each, with their face.
## Touch: tap a card. Gamepad / keyboard: d-pad or arrows to move, A / X / Enter / Space to fight.

const CARD := Vector2(340, 190)
const GAP := Vector2(24, 26)

var ids: Array = []        # [row][col] opponent ids
var circuits: Array = []
var sel := Vector2i(0, 0)
var time := 0.0
var _font: Font
var _bold: FontVariation
var _faces := {}           # id -> Part (cached portrait)


func _ready() -> void:
	# command-line runs (demo, captures, profiling) go straight to the fight
	if Array(OS.get_cmdline_user_args()).any(func(x): return String(x) == "--demo" or String(x).begins_with("--opp=")):
		get_tree().change_scene_to_file.call_deferred("res://scenes/fight.tscn")
		return
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 0.9
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	circuits = GameData.circuits()
	for c in circuits: ids.append(c.opponents)
	if GameData.last_opp != "":
		for r in ids.size():
			var k: int = (ids[r] as Array).find(GameData.last_opp)
			if k >= 0: sel = Vector2i(k, r)
	for r in ids.size():
		for k in (ids[r] as Array).size():
			var id: String = ids[r][k]
			var part := BoxerView.Part.new()
			part.paint = _paint_face.bind(id)
			part.position = _card(r, k).position + Vector2(78, 104)
			part.scale = Vector2.ONE * 0.95
			add_child(part)
			_faces[id] = part
			part.want(0)


func _card(r: int, k: int) -> Rect2:
	var w := 4 * CARD.x + 3 * GAP.x
	var x0 := (1920.0 - w) / 2.0 + 90.0
	return Rect2(Vector2(x0 + k * (CARD.x + GAP.x), 170 + r * (CARD.y + GAP.y)), CARD)


func _paint_face(ci: CanvasItem, id: String) -> void:
	var def := GameData.opponent(id)
	var look: Dictionary = def.look.duplicate(true)
	look["jaw"] = Styles.of(id).get("jaw", "square")
	look["nose"] = Styles.of(id).get("nose", "")
	var skin := Vec.pal(Color.html(look.skin))
	skin.shade = Color.html(look.get("skinShade", look.skin)).lerp(skin.shade, 0.35)
	var hair := Vec.pal(Color.html(look.get("hair", "#222222")))
	var mood: String = Styles.of(id).get("mood", "focus")
	Head.draw(ci, {"face": BoxAnimator.MOODS.get(mood, {}), "time": 0.0}, look, skin, hair, false)


func _process(dt: float) -> void:
	time += dt
	if "--shot" in OS.get_cmdline_user_args() and time > 0.6:
		var img := get_viewport().get_texture().get_image()
		img.save_png(String(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	var mv := Vector2i.ZERO
	var go := false
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_LEFT: mv.x = -1
			KEY_RIGHT: mv.x = 1
			KEY_UP: mv.y = -1
			KEY_DOWN: mv.y = 1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: go = true
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT: mv.x = -1
			JOY_BUTTON_DPAD_RIGHT: mv.x = 1
			JOY_BUTTON_DPAD_UP: mv.y = -1
			JOY_BUTTON_DPAD_DOWN: mv.y = 1
			JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_START: go = true
	elif e is InputEventScreenTouch and e.pressed:
		for r in ids.size():
			for k in (ids[r] as Array).size():
				if _card(r, k).has_point(e.position):
					sel = Vector2i(k, r)
					go = true
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for r in ids.size():
			for k in (ids[r] as Array).size():
				if _card(r, k).has_point(e.position):
					sel = Vector2i(k, r)
					go = true
	if mv != Vector2i.ZERO:
		sel.y = clampi(sel.y + mv.y, 0, ids.size() - 1)
		sel.x = clampi(sel.x + mv.x, 0, (ids[sel.y] as Array).size() - 1)
	if go:
		GameData.next_opp = ids[sel.y][sel.x]
		GameData.last_opp = GameData.next_opp
		get_tree().change_scene_to_file("res://scenes/fight.tscn")


func _text(s: String, pos: Vector2, size_px: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 6, bold := true) -> void:
	var w := 1400.0
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else (pos.x - w if align == HORIZONTAL_ALIGNMENT_RIGHT else pos.x)
	var f: Font = _bold if bold else _font
	if outline > 0: draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, Color(0.06, 0.03, 0.09))
	draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)


## The largest size up to size_px at which s fits in width w.
func _fit(s: String, size_px: int, w: float, bold := true) -> int:
	var f: Font = _bold if bold else _font
	var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	return size_px if tw <= w else maxi(10, int(size_px * w / tw))


func _draw() -> void:
	if _font == null: return  # leaving for a command-line fight
	# backdrop: dark hall, slow spotlight beams
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#1b0f24"), Color("#1b0f24"), Color("#07040c"), Color("#07040c")]))
	for i in 3:
		var x := 960.0 + sin(time * 0.3 + i * 2.1) * 700.0
		draw_polygon(PackedVector2Array([Vector2(x - 40, -10), Vector2(x + 40, -10), Vector2(x + 380, 1100), Vector2(x - 380, 1100)]),
			PackedColorArray([Color(1, 0.9, 0.6, 0.07), Color(1, 0.9, 0.6, 0.07), Color(1, 0.9, 0.6, 0.0), Color(1, 0.9, 0.6, 0.0)]))
	_text("COUP DE GRÂCE", Vector2(960, 110), 84, Color("#ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, 12)
	for r in ids.size():
		var c: Dictionary = circuits[r]
		var col := Color(c.color)
		var first := _card(r, 0)
		_text(String(c.id).to_upper(), Vector2(first.position.x - 24, first.position.y + 104), 30, col, HORIZONTAL_ALIGNMENT_RIGHT, 6)
		for k in (ids[r] as Array).size():
			var id: String = ids[r][k]
			var def := GameData.opponent(id)
			var rc := _card(r, k)
			var on := sel == Vector2i(k, r)
			var poly := PackedVector2Array([rc.position + Vector2(16, 0), Vector2(rc.end.x, rc.position.y), rc.end - Vector2(16, 0), Vector2(rc.position.x, rc.end.y)])
			draw_polygon(poly, PackedColorArray([col.darkened(0.55), col.darkened(0.55), Color(0.06, 0.03, 0.09), Color(0.06, 0.03, 0.09)]))
			if on:
				var g := 0.5 + 0.5 * sin(time * 6.0)
				var halo := PackedVector2Array()
				for q in poly: halo.append(q + (q - rc.get_center()).normalized() * (6 + g * 4))
				Vec.outline(self, halo, Color(1, 0.85, 0.3, 0.6 + g * 0.4), 5)
			Vec.outline(self, poly, col if on else Color(1, 1, 1, 0.3), 3)
			var tw := CARD.x - 150.0 - 26.0
			var nick := String(def.get("nickname", def.name)).to_upper()
			_text(nick, Vector2(rc.position.x + 150, rc.position.y + 74), _fit(nick, 26, tw), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 5)
			_text(String(def.name), Vector2(rc.position.x + 150, rc.position.y + 108), _fit(String(def.name), 17, tw, false), Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT, 0, false)
			var ws: Dictionary = def.get("weakSpot", {})
			if on and not ws.is_empty():
				_text("POINT FAIBLE", Vector2(rc.position.x + 150, rc.position.y + 140), 14, Color("#ffd84a"), HORIZONTAL_ALIGNMENT_LEFT, 0)
				_text(String(ws.label), Vector2(rc.position.x + 150, rc.position.y + 162), _fit(String(ws.label), 15, tw, false), Color(1, 0.9, 0.6), HORIZONTAL_ALIGNMENT_LEFT, 0, false)
	_text("Touche un boxeur — ou flèches / croix et A pour choisir", Vector2(960, 1050), 24, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 0, false)
