extends Node2D
## LE PUNCHING-BALL (mini-game, data/modes.json "minigame", rules in core/modes.gd): a pad lights
## up on the left or the right; punch it with that fist before it goes out. Each hit in a row makes
## the next pads come faster and score more. Never punch a tomato (it splats and costs seconds)!
## Keyboard: X / ← left fist, C / → right fist. Pad: X / LB left, A / RB right. Touch: tap the
## left or right half. Best score: "miniBest". Coins: core/modes.gd mini_coins.

const INK := Color(0.05, 0.02, 0.06)
const GOLD := Color("#ffd23a")
const GREEN := Color("#7dffb0")

var screen := "start"   # start | play | end
var save: Dictionary = {}
var time := 0.0
var left := 0.0          # seconds left
var score := 0
var combo := 0
var best_combo := 0
var target: Dictionary = {}   # {side -1|1, y, life, t, tomato}
var punch := [0.0, 0.0]       # glove punch animation (left, right)
var pops: Array = []          # floating words {text, pos, t, col}
var splat_t := -1.0
var result: Dictionary = {}
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	save = GameData.load_save()
	Sound.music("title")
	for a in OS.get_cmdline_user_args():  # captures: --demoMini=play|end
		if a == "--demoMini=play":
			_start(); score = 23; combo = 12; left = 17.0
			target = {"side": 1, "y": 420.0, "life": 1.0, "t": 0.3, "tomato": false}
		elif a == "--demoMini=end":
			result = {"score": 41, "coins": 13, "best": true, "combo": 17}
			screen = "end"


func _M() -> Dictionary: return Modes.data().minigame


func _start() -> void:
	screen = "play"
	left = float(_M().seconds)
	score = 0; combo = 0; best_combo = 0
	pops = []
	_next()
	Sound.play("bell", -4.0)


func _next() -> void:
	target = {"side": -1 if randf() < 0.5 else 1, "y": randf_range(330, 560), "life": Modes.pad_life(combo), "t": 0.0,
		"tomato": combo > 2 and randf() < float(_M().tomato)}


func _hit(side: int) -> void:
	if screen != "play": return
	punch[0 if side < 0 else 1] = 1.0
	if target.is_empty(): return
	if int(target.side) != side:
		Sound.play("whoosh", -6.0)
		_miss("RATÉ !")
		return
	if target.tomato:
		Sound.play("gag_sauce", -2.0)
		splat_t = 0.0
		left = maxf(0.0, left - float(_M().tomatoPenalty))
		_miss("SPLOTCH ! -%d s" % int(_M().tomatoPenalty))
		_next()
		return
	var pts := Modes.pad_points(combo)
	combo += 1
	best_combo = maxi(best_combo, combo)
	score += pts
	Sound.play("punch_face" if pts < 3 else "punch_heavy", -4.0, 1.0 + minf(combo, 20) * 0.01)
	pops.append({"text": "+%d" % pts if combo < 5 else "+%d  ×%d" % [pts, combo], "pos": Vector2(960 + int(target.side) * 380, float(target.y) - 120), "t": 0.0, "col": GOLD if pts > 1 else Color.WHITE})
	_next()


func _miss(word: String) -> void:
	combo = 0
	pops.append({"text": word, "pos": Vector2(960, 300), "t": 0.0, "col": Color("#ff5a4a")})


func _finish() -> void:
	var best := score > int(save.miniBest)
	var c := Modes.mini_coins(score)
	result = {"score": score, "coins": c, "best": best, "combo": best_combo}
	save = GameData.load_save()
	save.coins = int(save.coins) + c
	if best: save.miniBest = score
	GameData.write_save(save)
	Trophies.check_story()
	save = GameData.load_save()
	screen = "end"
	target = {}
	Sound.play("bell3", -4.0)
	if c > 0: Sound.play("coin", -2.0, 1.0, 0.0)


func _back() -> void:
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/modes.tscn")


func _unhandled_input(e: InputEvent) -> void:
	var side := 0
	var go := false
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_X, KEY_LEFT: side = -1
			KEY_C, KEY_RIGHT: side = 1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: go = true
			KEY_ESCAPE, KEY_BACKSPACE: _back(); return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_LEFT: side = -1
			JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_RIGHT: side = 1
			JOY_BUTTON_START: go = true
			JOY_BUTTON_B: _back(); return
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		var p: Vector2 = e.position
		if Rect2(40, 30, 260, 80).has_point(p): _back(); return
		if screen == "play": side = -1 if p.x < 960 else 1
		else: go = true
	if screen == "play" and side != 0: _hit(side)
	elif screen != "play" and (go or side != 0): _start()


func _process(dt: float) -> void:
	time += dt
	for i in 2: punch[i] = maxf(0.0, punch[i] - dt * 6.0)
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 0.9)
	if splat_t >= 0.0:
		splat_t += dt
		if splat_t > 1.2: splat_t = -1.0
	if screen == "play" and not OS.get_cmdline_user_args().has("--demoMini=play"):
		left -= dt
		target.t = float(target.t) + dt
		if float(target.t) > float(target.life):
			if not target.tomato: _miss("TROP TARD !")
			_next()
		if left <= 0.0: _finish()
	var args := OS.get_cmdline_user_args()
	if "--shot" in args and time > 0.6:
		get_viewport().get_texture().get_image().save_png(String(args[args.find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, bold := true, w := 1600.0) -> void:
	var f: Font = _bold if bold else _font
	if outline > 0: draw_string_outline(f, Vector2(pos.x - w / 2, pos.y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, outline, INK)
	draw_string(f, Vector2(pos.x - w / 2, pos.y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, col)


func _draw() -> void:
	# the gym: brick wall, wooden floor
	draw_rect(Rect2(0, 0, 1920, 1080), Color("#5a2e22"))
	for row in 18:
		for col in 22:
			var x := col * 92.0 - (46.0 if row % 2 else 0.0)
			draw_rect(Rect2(x + 3, row * 44.0 + 3, 86, 38), Color("#7a3e2c") if (row * 7 + col * 3) % 5 else Color("#6a3424"))
	draw_rect(Rect2(0, 760, 1920, 320), Color("#b8834e"))
	for k in 12: draw_line(Vector2(k * 180, 760), Vector2(k * 180 - 300, 1080), Color(0.5, 0.32, 0.18, 0.5), 4)
	_text("◀ RETOUR", Vector2(170, 84), 30, Color(1, 1, 1, 0.8), 6, true, 260)
	_text("PUNCHING-BALL", Vector2(960, 100), 72, GREEN, 12)
	match screen:
		"start":
			_pads_idle()
			var lines := ["Un coussin s’allume à gauche ou à droite :", "tape-le avec le bon poing avant qu’il s’éteigne !",
				"Plus tu enchaînes, plus ça va vite… et plus ça rapporte.", "Attention : NE TAPE PAS LES TOMATES !"]
			for i in lines.size(): _text(lines[i], Vector2(960, 250 + i * 52), 34, Color.WHITE if i < 3 else Color("#ff8a7a"), 7)
			_text("Gauche : X ou ←   •   Droite : C ou →   •   Sur l’écran : touche le côté", Vector2(960, 700), 28, Color(1, 1, 1, 0.85), 6)
			_text("Record : %d" % int(save.miniBest), Vector2(960, 800), 44, GOLD, 8)
			_text("APPUIE POUR COMMENCER", Vector2(960, 920), 48, GREEN, 9 + int(2 * sin(time * 6.0)))
		"play":
			_pads_play()
			var bar := Rect2(460, 150, 1000, 30)
			draw_rect(bar, Color(0.08, 0.04, 0.1))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * left / float(_M().seconds), bar.size.y)), GREEN if left > 5.0 else Color("#ff5a4a"))
			_text("%d s" % int(ceil(left)), Vector2(960, 177), 30, Color.WHITE, 6, true, 200)
			_text("SCORE %d" % score, Vector2(300, 200), 54, GOLD, 9, true, 500)
			if combo >= 2: _text("COMBO ×%d" % combo, Vector2(1620, 200), 46, Color("#ff9af0"), 8, true, 500)
		"end":
			_pads_idle()
			_text("TEMPS ÉCOULÉ !", Vector2(960, 260), 70, Color.WHITE, 10)
			_text("%d points" % int(result.score), Vector2(960, 400), 96, GOLD, 12)
			if result.best:
				draw_set_transform(Vector2(960, 500), -0.05, Vector2.ONE * (1.0 + 0.08 * sin(time * 8.0)))
				_text("NOUVEAU RECORD !", Vector2.ZERO, 60, GREEN, 10, true, 1200)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_text("Meilleur combo : ×%d" % int(result.combo), Vector2(960, 590), 38, Color("#ff9af0"), 7)
			_text("+%d pièces" % int(result.coins), Vector2(960, 670), 50, GOLD, 8)
			_text("APPUIE POUR REJOUER", Vector2(960, 930), 44, GREEN, 8)
	_gloves()
	for p in pops:
		_text(String(p.text), (p.pos as Vector2) + Vector2(0, -p.t * 90.0), 58, Color(p.col, 1.0 - p.t), 9, true, 700)
	if splat_t >= 0.0: _splat(1.0 - splat_t / 1.2)


## Both pad stands, unlit.
func _pads_idle() -> void:
	for sd in [-1, 1]: _stand(Vector2(960 + sd * 720, 520), false, false, 0.0)


func _pads_play() -> void:
	for sd in [-1, 1]:
		var on: bool = not target.is_empty() and int(target.side) == sd
		var y := float(target.y) if on else 470.0
		var k := 1.0 - float(target.t) / float(target.life) if on else 0.0
		_stand(Vector2(960 + sd * 380, y), on, on and target.tomato, k)


## A pad on a stand: lit pads glow and shrink a ring as their time runs out; a tomato replaces it.
func _stand(c: Vector2, lit: bool, tomato: bool, k: float) -> void:
	draw_line(Vector2(c.x, c.y), Vector2(c.x, 800), INK, 22)
	draw_line(Vector2(c.x, c.y), Vector2(c.x, 800), Color("#8a8f99"), 12)
	Vec.cel(self, Vec.ellipse(Vector2(c.x, 806), Vector2(90, 22)), Vec.pal(Color("#3a3a44")), 4, 0.5)
	if tomato:
		var wob := sin(time * 18.0) * 6.0
		Vec.cel(self, Vec.ellipse(c + Vector2(wob, 0), Vector2(110, 100)), Vec.pal(Color("#e0262f")), 6, 0.8)
		for j in 5: Vec.stroke(self, PackedVector2Array([c + Vector2(wob, -90), c + Vector2(wob, -90) + Vector2.from_angle(-PI / 2 + (j - 2) * 0.5) * 50]), Color("#3d9a3a"), 9)
		draw_circle(c + Vector2(-34 + wob, -36), 20, Color(1, 1, 1, 0.45), true, -1.0, true)
		_text("PAS MOI !", c + Vector2(0, 160), 34, Color("#ffb0a8"), 7, true, 400)
	else:
		for j in 4:
			var col: Color = [Color("#e0262f"), Color.WHITE, Color("#e0262f"), GOLD][j]
			if not lit: col = col.darkened(0.55)
			Vec.cel(self, Vec.ellipse(c, Vector2(120 - j * 28, 120 - j * 28)), Vec.pal(col), 5 if j == 0 else 2, 0.6)
		if lit:
			draw_arc(c, 140, -PI / 2, -PI / 2 + TAU * k, 48, GREEN, 12, true)
			_text("TAPE !", c + Vector2(0, 180), 40, GOLD, 8, true, 400)


## The player's two gloves at the bottom, jabbing forward when they punch.
func _gloves() -> void:
	var g := {"color": "#2fd6a0", "trim": "#f4f1e8"}
	var save_g := GameData.gear_pick("gloves", String(save.get("gloves", "classique")), save)
	if not save_g.is_empty(): g = save_g
	for i in 2:
		var sd := -1.0 if i == 0 else 1.0
		var p := float(punch[i])
		var c := Vector2(960 + sd * (420 - p * 60), 1000 - p * 320 + sin(time * 3.0 + i) * 6)
		BoxerView.glove_icon(self, c, 120 - p * 30, g)


func _splat(a: float) -> void:
	var poly := PackedVector2Array()
	for i in 20: poly.append(Vector2(960, 500) + Vector2.from_angle(i * TAU / 20.0) * (360.0 + 90.0 * sin(i * 2.1)))
	draw_colored_polygon(poly, Color("#d0242a", 0.85 * a))
	for i in 6: draw_line(Vector2(700 + i * 100, 700), Vector2(700 + i * 100, 820 + i * 30), Color("#d0242a", 0.85 * a), 26)
