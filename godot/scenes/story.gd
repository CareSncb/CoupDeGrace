extends Node2D
## Story mode: plays the pages of the current chapter (title cards and dialogue lines with
## portraits), then starts the fight; after the fight, plays the victory lines or Papy Rocco's
## encouragement, saves, and goes on. Text: res://data/story.json (src/data/story.js).
## Advance: tap, click, Enter, Space, A / X. Escape / Start: back to the title.

const INK := Color(0.05, 0.02, 0.06)
const CPS := 55.0  # typewriter speed, characters per second

var story: Dictionary
var save: Dictionary
var pages: Array = []      # {kind: "title"|"line"|"fight"|"end", ...}
var idx := 0
var shown := 0.0           # characters shown on the current line
var time := 0.0
var page_t := 0.0
var left_who := "nino"
var right_who := ""
var _font: Font
var _back: BoxerView.Part
var _accent := Color("#ffd23a")
var _bold: FontVariation
var _left: BoxerView.Part
var _right: BoxerView.Part
var _left_look := {}
var _right_look := {}
var _mood := {"left": "focus", "right": "focus"}


func _ready() -> void:
	_back = BoxerView.Part.new()
	_back.z_index = -2
	_back.paint = _bg
	add_child(_back)
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 0.9
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.15, 1), Vector2.ZERO)
	story = GameData.load_json("res://data/story.json")
	Sound.music("title")
	Sound.crowd(-1.0)
	save = GameData.load_save()
	_left = _portrait(Vector2(430, 690), 1.0)
	_right = _portrait(Vector2(1490, 690), -1.0)
	_build()
	_enter()


func _portrait(pos: Vector2, facing: float) -> BoxerView.Part:
	var p := BoxerView.Part.new()
	p.position = pos
	p.scale = Vector2(facing, 1.0) * 1.45
	p.z_index = -1
	p.paint = func(ci: CanvasItem) -> void:
		var side := "left" if facing > 0 else "right"
		var who: String = left_who if facing > 0 else right_who
		if who == "": return
		if ArcadeSprite.draw_portrait(ci, who, Vector2(0, -170), 420.0, false, ArcadeSprite.portrait_mood(who, _mood[side])): return
		Portrait.draw(ci, _left_look if facing > 0 else _right_look, _mood[side], 0.3)
	add_child(p)
	return p


## Builds the pages from the saved progress (and the result of the fight just played).
func _build() -> void:
	pages = []
	idx = 0
	var n: int = save.story
	var fights: Array = story.FIGHTS
	if GameData.story_result != "" and n < fights.size():
		if GameData.story_result == "win":
			for l in fights[n].win: pages.append(_line(l))
			n += 1
			save.story = n; save.tries = 0
			# the end of a chapter: Papy Rocco teaches a new super punch, equipped at once
			var levels: Array = GameData.tuning().super.levels
			for i in levels.size():
				if int(levels[i].get("unlock", 0)) == n and n > 0:
					save.superLevel = i + 1
					pages.append({"kind": "title", "title": "NOUVEAU SUPER COUP", "sub": String(levels[i].name)})
					pages.append(_line({"who": "rocco", "mood": "victory", "text": "Je t’apprends ma botte secrète : « %s ». %s Remplis ta flèche et lâche-la !" % [String(levels[i].name).capitalize(), String(levels[i].desc)]}))
			# beating some boxers gives a new element for the lit arrow (tuning.elements)
			for el in GameData.tuning().get("elements", []):
				if String(el.get("beat", "")) == String(fights[n - 1].opp):
					pages.append({"kind": "title", "title": "NOUVEAU POUVOIR", "sub": "%s !" % String(el.name)})
					pages.append(_line({"who": "rocco", "mood": "jolly", "text": "Tu lui as pris son secret : le pouvoir de la %s. %s Choisis-le dans tes coups spéciaux." % [String(el.name).to_lower(), String(el.desc)]}))
		else:
			var lose: Array = story.LOSE_LINES
			pages.append(_line(lose[int(save.tries) % lose.size()]))
			save.tries = int(save.tries) + 1
		GameData.write_save(save)
		Trophies.check_story()
		GameData.story_result = ""
		if n >= fights.size():
			for l in story.ENDING: pages.append(_line(l))
			pages.append({"kind": "title", "title": "FIN", "sub": "Merci d’avoir joué à Coup de Grâce", "end": true})
			return
		if save.tries > 0:
			pages.append({"kind": "fight", "opp": fights[n].opp})
			return
	if n == 0 and GameData.story_result == "":
		pages.append({"kind": "title", "title": "PROLOGUE", "sub": "LA SALLE DU PHARE"})
		for l in story.PROLOGUE: pages.append(_line(l))
	var opp: String = fights[n].opp
	var circ := _circuit_of(opp)
	var first := false
	for c in GameData.circuits():
		if String(c.id) == circ: first = (c.opponents as Array)[0] == opp
	if first and story.CHAPTERS.has(circ):
		var ch: Dictionary = story.CHAPTERS[circ]
		pages.append({"kind": "title", "title": ch.title, "sub": ch.subtitle})
		for l in ch.lines: pages.append(_line(l))
	for l in fights[n].before: pages.append(_line(l))
	pages.append({"kind": "fight", "opp": opp})


func _line(l: Dictionary) -> Dictionary:
	return {"kind": "line", "who": l.who, "mood": l.mood, "text": l.text}


func _circuit_of(opp: String) -> String:
	for c in GameData.circuits():
		if (c.opponents as Array).has(opp): return String(c.id)
	return ""


## Starts the current page.
func _enter() -> void:
	shown = 0.0
	page_t = 0.0
	if idx >= pages.size():
		get_tree().change_scene_to_file("res://scenes/title.tscn")
		return
	var p: Dictionary = pages[idx]
	match p.kind:
		"fight":
			GameData.next_opp = p.opp
			GameData.story_fight = true
			get_tree().change_scene_to_file("res://scenes/fight.tscn")
		"line":
			var side := "left" if p.who == "nino" else "right"
			if side == "left":
				if p.who != left_who or _left_look.is_empty(): _left_look = Portrait.look_of(p.who)
				left_who = p.who
			else:
				if p.who != right_who or _right_look.is_empty(): _right_look = Portrait.look_of(p.who)
				right_who = p.who
			_mood[side] = p.mood
			# the opponent of the coming fight stands on the right from the start
			if right_who == "":
				for q in pages:
					if q.kind == "line" and q.who != "nino": right_who = q.who; _right_look = Portrait.look_of(right_who); break
			_left.key = null; _right.key = null
			_left.want(left_who + _mood.left)
			_right.want(right_who + _mood.right)


func _advance() -> void:
	if idx >= pages.size(): return
	var p: Dictionary = pages[idx]
	if p.kind == "line" and shown < String(p.text).length():
		shown = String(p.text).length()
		return
	if p.kind == "title" and page_t < 0.4: return
	idx += 1
	Sound.play("page", -10.0)
	_enter()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/title.tscn"); return
		if e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C]: _advance()
	elif e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_START:
			get_tree().change_scene_to_file("res://scenes/title.tscn"); return
		if e.button_index in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_B]: _advance()
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		_advance()


func _process(dt: float) -> void:
	time += dt
	page_t += dt
	if idx < pages.size() and pages[idx].kind == "line":
		var before := int(shown)
		shown = minf(shown + dt * CPS, String(pages[idx].text).length())
		if int(shown) / 3 != before / 3: Sound.play("type", -14.0, 1.0, 0.15)
	# the speaker is lit, the other one waits in the shade
	var speaking := ""
	if idx < pages.size() and pages[idx].kind == "line":
		speaking = "left" if pages[idx].who == "nino" else "right"
	var tl: bool = pages.size() > idx and pages[idx].kind == "line"
	_left.visible = tl and left_who != ""
	_right.visible = tl and right_who != ""
	_left.modulate = Color(1, 1, 1) if speaking == "left" else Color(0.45, 0.42, 0.5)
	_right.modulate = Color(1, 1, 1) if speaking == "right" else Color(0.45, 0.42, 0.5)
	var bob := sin(time * 2.2) * 4.0
	_left.position.y = 690 + (bob if speaking == "left" else 0.0)
	_right.position.y = 690 + (bob if speaking == "right" else 0.0)
	if "--shot" in OS.get_cmdline_user_args():
		var a := OS.get_cmdline_user_args()
		var at := int(a[a.find("--shot") + 2]) if a.size() > a.find("--shot") + 2 else 0
		if idx < at and time > 0.2 * (idx + 1): idx += 1; _enter()
		if idx >= at and time > 0.2 * (at + 1) + 1.5:
			get_viewport().get_texture().get_image().save_png(String(a[a.find("--shot") + 1]))
			get_tree().quit()
	queue_redraw()
	_back.queue_redraw()


func _text(s: String, pos: Vector2, size_px: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 0, bold := true, w := 1600.0) -> void:
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else pos.x
	var f: Font = _bold if bold else _font
	if outline > 0: draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, INK)
	draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)


func _bg(ci: CanvasItem) -> void:
	var circ := ""
	for q in pages:
		if q.kind == "fight": circ = _circuit_of(q.opp); break
	var accent := Color("#ffd23a")
	for c in GameData.circuits():
		if c.id == circ: accent = Color(c.color)
	# backdrop: a dark gym with manga halftone dots and slanted speed lines
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#241430"), Color("#241430").lerp(accent, 0.25), Color("#0a0610"), Color("#0a0610")]))
	for y in range(0, 1080, 36):
		for x in range(0, 1920, 36):
			var r := 2.0 + 4.0 * (1.0 - float(y) / 1080.0) * (0.5 + 0.5 * sin(x * 0.004 + time * 0.3))
			ci.draw_circle(Vector2(x + (y / 36 % 2) * 18, y), r, Color(accent, 0.07), true, -1.0, true)
	for i in 14:
		var x := fmod(i * 173.0 + time * 60.0, 2400.0) - 240.0
		ci.draw_line(Vector2(x, 0), Vector2(x - 300, 1080), Color(1, 1, 1, 0.035), 18)
	_accent = accent


func _draw() -> void:
	var accent := _accent
	if idx >= pages.size(): return
	var p: Dictionary = pages[idx]
	if p.kind == "title":
		var k := clampf(page_t * 3.0, 0.0, 1.0)
		draw_rect(Rect2(0, 380, 1920, 300), Color(INK, 0.85 * k))
		draw_rect(Rect2(0, 380, 1920, 6), Color(accent, k)); draw_rect(Rect2(0, 674, 1920, 6), Color(accent, k))
		_text(String(p.title), Vector2(960 + (1.0 - k) * 300, 520), 110, Color(accent, k), HORIZONTAL_ALIGNMENT_CENTER, 14)
		_text(String(p.sub), Vector2(960 - (1.0 - k) * 300, 620), 52, Color(1, 1, 1, k), HORIZONTAL_ALIGNMENT_CENTER, 8)
		if page_t > 0.6: _text("▼", Vector2(960, 1000 + sin(time * 6.0) * 6.0), 40, Color(1, 1, 1, 0.7))
		return
	if p.kind != "line": return
	# speech box: a white manga panel with a heavy ink border and a tail toward the speaker
	var left_side: bool = p.who == "nino"
	var box := Rect2(140, 790, 1640, 250)
	var tail_x := 520.0 if left_side else 1400.0
	draw_colored_polygon(PackedVector2Array([Vector2(tail_x - 40, 796), Vector2(tail_x + 40, 796), Vector2(tail_x + (-30 if left_side else 30), 740)]), INK)
	draw_rect(box.grow(10), INK)
	draw_rect(box, Color("#fbf7ee"))
	draw_colored_polygon(PackedVector2Array([Vector2(tail_x - 28, 792), Vector2(tail_x + 28, 792), Vector2(tail_x + (-24 if left_side else 24), 754)]), Color("#fbf7ee"))
	# name plate
	var nm := Portrait.name_of(String(p.who))
	var plate_x := 180.0 if left_side else 1780.0 - 420.0
	draw_colored_polygon(PackedVector2Array([Vector2(plate_x, 742), Vector2(plate_x + 420, 742), Vector2(plate_x + 400, 806), Vector2(plate_x - 20, 806)]), accent if not left_side else Color("#16b59a"))
	Vec.outline(self, PackedVector2Array([Vector2(plate_x, 742), Vector2(plate_x + 420, 742), Vector2(plate_x + 400, 806), Vector2(plate_x - 20, 806)]), INK, 6)
	_text(nm, Vector2(plate_x + 200, 790), 44, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 8, true, 420)
	# the text, typed out, wrapped in the box
	var txt := String(p.text).substr(0, int(shown))
	var lines := _wrap(txt, 46, 1560.0)
	for i in lines.size():
		_text(lines[i], Vector2(190, 880 + i * 58), 46, INK, HORIZONTAL_ALIGNMENT_LEFT, 0, false, 1560)
	if shown >= String(p.text).length():
		_text("▼", Vector2(1740, 1020 + sin(time * 6.0) * 5.0), 36, INK, HORIZONTAL_ALIGNMENT_LEFT, 0, true, 60)
	var n: int = save.story
	var total: int = (story.FIGHTS as Array).size()
	_text("COMBAT %d / %d" % [mini(n + 1, total), total], Vector2(1880 - 400, 60), 28, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_LEFT, 0, true, 400)


func _wrap(s: String, size_px: int, width: float) -> Array:
	var out: Array = []
	var cur := ""
	for word in s.split(" "):
		var t := word if cur == "" else cur + " " + word
		if _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > width and cur != "":
			out.append(cur); cur = word
		else:
			cur = t
	if cur != "": out.append(cur)
	return out
