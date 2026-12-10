extends MiniBase
## LA SALLE DE GYM: picks one of the mini-games (data/modes.json "minigames"), each with its best
## score. ← → or touch to choose, Entrée / A to play, Échap / B to go back to the modes.

const SCENES := {"punch": "res://scenes/minigame.tscn", "dodge": "res://scenes/dodge.tscn", "getup": "res://scenes/getup.tscn"}

var sel := 0


func _ready() -> void:
	super._ready()
	screen = "menu"


func _games() -> Array: return Modes.data().minigames


func _card(i: int) -> Rect2: return Rect2(150 + i * 560, 260, 500, 620)


func _back() -> void:
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/modes.tscn")


func _go(i: int) -> void:
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file(String(SCENES[String(_games()[i].id)]))


func _unhandled_input(e: InputEvent) -> void:
	var n := _games().size()
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_LEFT, KEY_A, KEY_Q: sel = (sel + n - 1) % n; Sound.play("menu_move", -8.0)
			KEY_RIGHT, KEY_D: sel = (sel + 1) % n; Sound.play("menu_move", -8.0)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _go(sel)
			KEY_ESCAPE, KEY_BACKSPACE: _back()
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT: sel = (sel + n - 1) % n; Sound.play("menu_move", -8.0)
			JOY_BUTTON_DPAD_RIGHT: sel = (sel + 1) % n; Sound.play("menu_move", -8.0)
			JOY_BUTTON_A, JOY_BUTTON_START: _go(sel)
			JOY_BUTTON_B: _back()
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		var p: Vector2 = e.position
		if Rect2(40, 30, 260, 80).has_point(p): _back(); return
		for i in n:
			if _card(i).has_point(p): _go(i)


func _draw() -> void:
	_draw_room()
	_text("◀ RETOUR", Vector2(170, 84), 30, Color(1, 1, 1, 0.8), 6, true, 260)
	_text("LA SALLE DE GYM", Vector2(960, 130), 76, GREEN, 12)
	_text("Trois mini-jeux pour gagner des pièces", Vector2(960, 200), 34, Color.WHITE, 7)
	var cols := [Color("#ffd23a"), Color("#ff5a4a"), Color("#ff9af0")]
	for i in _games().size():
		var g: Dictionary = _games()[i]
		var r := _card(i)
		var on := i == sel
		if on: r = r.grow(10 + 4 * sin(time * 5.0))
		draw_rect(r.grow(8), INK)
		draw_rect(r, Color("#2a1a34") if not on else Color("#3a2448"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 10)), cols[i])
		var c := r.get_center() + Vector2(0, -120)
		_icon(String(g.id), c)
		_text(String(g.name).to_upper(), Vector2(r.get_center().x, r.position.y + 380), 44, cols[i], 8, true, r.size.x)
		var words := String(g.desc).split(" ")
		var line := ""
		var y := r.position.y + 440
		for w in words:
			if (line + " " + w).length() > 26:
				_text(line, Vector2(r.get_center().x, y), 28, Color.WHITE, 5, false, r.size.x - 20); y += 36; line = w
			else: line = w if line == "" else line + " " + w
		if line != "": _text(line, Vector2(r.get_center().x, y), 28, Color.WHITE, 5, false, r.size.x - 20)
		_text("Record : %d" % int(save.get(String(g.best), 0)), Vector2(r.get_center().x, r.end.y - 30), 38, GOLD, 7, true, r.size.x)


func _icon(id: String, c: Vector2) -> void:
	match id:
		"punch":
			for j in 4:
				var col: Color = [Color("#e0262f"), Color.WHITE, Color("#e0262f"), GOLD][j]
				Vec.cel(self, Vec.ellipse(c, Vector2(110 - j * 26, 110 - j * 26)), Vec.pal(col), 5 if j == 0 else 2, 0.6)
		"dodge":
			Vec.cel(self, Vec.ellipse(c + Vector2(40, 0), Vector2(90, 84), time * 2.0), Vec.pal(Color("#e0262f")), 5, 0.8)
			for j in 3: draw_line(c + Vector2(40, -76), c + Vector2(40, -76) + Vector2.from_angle(-PI / 2 + (j - 1) * 0.6) * 44, Color("#3d9a3a"), 10)
			for j in 3: draw_line(c + Vector2(-60 - j * 40, -30 + j * 30), c + Vector2(-140 - j * 40, -30 + j * 30), Color(1, 1, 1, 0.6), 8)
		"getup":
			var f := Vec.pal(Color("#f7f3ea"))
			Vec.cel(self, Vec.ellipse(c + Vector2(0, 30), Vector2(90, 80)), f, 5, 0.8)
			Vec.cel(self, Vec.ellipse(c + Vector2(-30, -70), Vector2(46, 42)), f, 5, 0.8)
			for k in 3: Vec.cel(self, Vec.ellipse(c + Vector2(-50 + k * 18, -116 - (k % 2) * 6), Vector2(13, 16)), Vec.pal(Color("#e0262f")), 3, 0.5)
			Vec.cel(self, PackedVector2Array([c + Vector2(-70, -74), c + Vector2(-110, -64), c + Vector2(-70, -56)]), Vec.pal(Color("#f2b81c")), 3, 0.4)
			draw_circle(c + Vector2(-44, -80), 7, INK, true, -1.0, true)
			_text("%d" % (1 + int(time * 1.5) % 10), c + Vector2(110, -40), 90, Color("#e8242f"), 10, true, 200)
