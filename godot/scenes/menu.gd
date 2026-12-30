extends Node2D
## Opponent select: the circuits in rows of up to four boxers, with their face; the list scrolls.
## The Legends circuit opens once the Empress is beaten in the story.
## Touch: tap a card, drag to scroll. Gamepad / keyboard: d-pad or arrows to move, A / X / Enter /
## Space to fight, B / Escape back to the title.

const CARD := Vector2(340, 190)
const GAP := Vector2(24, 26)

var ids: Array = []        # [row][col] opponent ids
var row_circ: Array = []   # row -> index in circuits
var scroll := 0.0
var scroll_to := 0.0
var _drag := 0.0          # finger travel since touch down (a long drag is not a tap)
var _locked := {}          # id -> why it cannot be picked yet
var _toast := 0.0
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
	Sound.music("title")
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 0.9
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	circuits = GameData.circuits()
	var save := GameData.load_save()
	for ci in circuits.size():
		var ops: Array = circuits[ci].opponents
		for start in range(0, ops.size(), 4):
			ids.append(ops.slice(start, start + 4))
			row_circ.append(ci)
		if String(circuits[ci].id) == "legendes" and int(save.story) <= GameData.story_index("imperia"):
			for id in ops: _locked[id] = "Bats l’Impératrice en mode histoire pour ouvrir le circuit Légendes"
		var after := String(circuits[ci].get("after", ""))
		if after != "":
			var prev: Dictionary = circuits.filter(func(x): return String(x.id) == after)[0]
			if not (prev.opponents as Array).all(func(o): return save.beaten.has(o)):
				for id in ops: _locked[id] = ("Bats tous les boxeurs du circuit %s pour faire apparaître le boss secret" % prev.name) if circuits[ci].get("secret", false) else ("Bats tous les boxeurs du circuit %s pour ouvrir le circuit %s" % [prev.name, circuits[ci].name])
	if GameData.last_opp != "":
		for r in ids.size():
			var k: int = (ids[r] as Array).find(GameData.last_opp)
			if k >= 0: sel = Vector2i(k, r)
		_follow()
		scroll = scroll_to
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
	return Rect2(Vector2(x0 + k * (CARD.x + GAP.x), 170 + r * (CARD.y + GAP.y) - scroll), CARD)


## Keeps the selected row in view.
func _follow() -> void:
	var top := sel.y * (CARD.y + GAP.y)
	var view := 1000.0 - 170.0
	if top - scroll_to < 0.0: scroll_to = top
	if top + CARD.y - scroll_to > view: scroll_to = top + CARD.y - view
	scroll_to = clampf(scroll_to, 0.0, _max_scroll())


func _max_scroll() -> float:
	return maxf(0.0, ids.size() * (CARD.y + GAP.y) - GAP.y - (1000.0 - 170.0))


func _paint_face(ci: CanvasItem, id: String) -> void:
	if ArcadeSprite.draw_portrait(ci, id, Vector2.ZERO, 154.0): return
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
	_toast = maxf(0.0, _toast - dt)
	scroll = lerpf(scroll, scroll_to, minf(1.0, dt * 12.0))
	for r in ids.size():
		for k in (ids[r] as Array).size():
			var part: Node2D = _faces[ids[r][k]]
			part.position = _card(r, k).position + Vector2(78, 104)
			part.visible = part.position.y > 240 and part.position.y < 940
			part.modulate = Color(0, 0, 0, 0.85) if _locked.has(ids[r][k]) else Color.WHITE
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
			KEY_ESCAPE, KEY_BACKSPACE: get_tree().change_scene_to_file("res://scenes/title.tscn"); return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT: mv.x = -1
			JOY_BUTTON_DPAD_RIGHT: mv.x = 1
			JOY_BUTTON_DPAD_UP: mv.y = -1
			JOY_BUTTON_DPAD_DOWN: mv.y = 1
			JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_START: go = true
			JOY_BUTTON_B: get_tree().change_scene_to_file("res://scenes/title.tscn"); return
	elif e is InputEventScreenDrag:
		_drag += absf(e.relative.y)
		scroll_to = clampf(scroll_to - e.relative.y, 0.0, _max_scroll())
		scroll = scroll_to
	elif e is InputEventScreenTouch and e.pressed:
		_drag = 0.0
	elif e is InputEventScreenTouch and not e.pressed and _drag < 24.0:
		for r in ids.size():
			for k in (ids[r] as Array).size():
				if _card(r, k).has_point(e.position):
					sel = Vector2i(k, r)
					go = true
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		scroll_to = clampf(scroll_to + (-60.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 60.0), 0.0, _max_scroll())
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for r in ids.size():
			for k in (ids[r] as Array).size():
				if _card(r, k).has_point(e.position):
					sel = Vector2i(k, r)
					go = true
	if mv != Vector2i.ZERO:
		Sound.play("menu_move", -6.0)
		sel.y = clampi(sel.y + mv.y, 0, ids.size() - 1)
		sel.x = clampi(sel.x + mv.x, 0, (ids[sel.y] as Array).size() - 1)
		_follow()
	if go and _locked.has(ids[sel.y][sel.x]):
		Sound.play("block", -6.0)
		_toast = 2.5
		go = false
	if go:
		Sound.play("menu_select", -4.0)
		GameData.next_opp = ids[sel.y][sel.x]
		GameData.last_opp = GameData.next_opp
		get_tree().change_scene_to_file("res://scenes/fight.tscn")


func _text(s: String, pos: Vector2, size_px: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 6, bold := true) -> void:
	var w := 1400.0
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else (pos.x - w if align == HORIZONTAL_ALIGNMENT_RIGHT else pos.x)
	var f: Font = RetroStyle.font() if RetroStyle.enabled and size_px >= 24 else (_bold if bold else _font)
	if outline > 0: draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, Color(0.06, 0.03, 0.09))
	draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)


## The largest size up to size_px at which s fits in width w.
func _fit(s: String, size_px: int, w: float, bold := true) -> int:
	var f: Font = RetroStyle.font() if RetroStyle.enabled and size_px >= 24 else (_bold if bold else _font)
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
		var c: Dictionary = circuits[row_circ[r]]
		var col := Color(c.color)
		var first := _card(r, 0)
		if first.end.y < 150 or first.position.y > 1010: continue
		if r == 0 or row_circ[r - 1] != row_circ[r]:
			_text(String(c.id).to_upper(), Vector2(first.position.x - 24, first.position.y + 104), 30, col, HORIZONTAL_ALIGNMENT_RIGHT, 6)
		for k in (ids[r] as Array).size():
			var id: String = ids[r][k]
			var def := GameData.opponent(id)
			var rc := _card(r, k)
			var locked := _locked.has(id)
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
			var nick := "???" if locked else String(def.get("nickname", def.name)).to_upper()
			_text(nick, Vector2(rc.position.x + 150, rc.position.y + 74), _fit(nick, 26, tw), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 5)
			var nm := "Verrouillé" if locked else String(def.name)
			_text(nm, Vector2(rc.position.x + 150, rc.position.y + 108), _fit(nm, 17, tw, false), Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT, 0, false)
			var ws: Dictionary = def.get("weakSpot", {})
			if on and not ws.is_empty() and not locked:
				_text("POINT FAIBLE", Vector2(rc.position.x + 150, rc.position.y + 140), 14, Color("#ffd84a"), HORIZONTAL_ALIGNMENT_LEFT, 0)
				_text(String(ws.label), Vector2(rc.position.x + 150, rc.position.y + 162), _fit(String(ws.label), 15, tw, false), Color(1, 0.9, 0.6), HORIZONTAL_ALIGNMENT_LEFT, 0, false)
	# the title stays on top of the scrolling cards
	draw_rect(Rect2(0, 0, 1920, 150), Color("#1b0f24"))
	_text("COUP DE GRÂCE", Vector2(960, 110), 84, Color("#ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, 12)
	if GameData.mode == "fous" and not GameData.rules.is_empty():
		var names := PackedStringArray()
		for r in GameData.rules: names.append(String(Modes.rule(String(r)).get("name", "")))
		_text("RÈGLES FOLLES : " + " + ".join(names).to_upper(), Vector2(960, 160), 30, Color("#ff9af0"), HORIZONTAL_ALIGNMENT_CENTER, 6)
	draw_rect(Rect2(0, 1012, 1920, 68), Color("#07040c"))
	var hint := String(_locked.get(ids[sel.y][sel.x], "")) if _toast > 0.0 else ("Touche un boxeur pour le combattre" if GameData.touch_ui() else "Flèches / croix et A pour choisir — Échap : retour")
	_text(hint, Vector2(960, 1050), 24, Color("#ffb03a") if _toast > 0.0 else Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 0, false)
	if scroll_to < _max_scroll() - 4.0: _text("▼", Vector2(1860, 1000 + sin(time * 5.0) * 5.0), 36, Color(1, 1, 1, 0.6))
