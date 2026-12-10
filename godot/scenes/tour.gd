extends Node2D
## LA TOURNÉE: a run of random fights (core/modes.gd, data/modes.json). You start with 3 lives;
## a lost fight costs one, and the run ends at zero. After each win, pick 1 bonus card out of 3
## (cards stack for the whole run). From the third fight some fights have a crazy rule, every
## fifth one always. The run lives in the save ("tour"), so it survives closing the game; the
## best run is "tourBest". Coins: each fight pays as usual, and the end pays per win.
## Screens: start | next (the coming fight) | cards (pick a bonus) | end (the summary).
## Touch: tap. Keyboard / pad: arrows, A / Enter, B / Escape back.

const INK := Color(0.05, 0.02, 0.06)
const GOLD := Color("#ffd23a")
const PINK := Color("#ff9af0")
const ModesUI := preload("res://scenes/modes.gd")

var screen := "start"
var save: Dictionary = {}
var tour: Dictionary = {}
var sel := 0
var time := 0.0
var flash := ""            # a line over the screen ("Tu perds une vie !")
var flash_t := 0.0
var summary: Dictionary = {}
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	save = GameData.load_save()
	tour = save.get("tour", {})
	for a in OS.get_cmdline_user_args():  # captures: --demoTour=cards|next|end
		if a.begins_with("--demoTour="): _demo(a.substr(11))
	if GameData.mode == "tour" and GameData.mode_result != "" and not tour.is_empty():
		_after_fight(GameData.mode_result == "win")
	elif not tour.is_empty() and not tour.get("over", false):
		screen = "cards" if not (tour.offer as Array).is_empty() else "next"
	GameData.mode = ""; GameData.mode_result = ""; GameData.rules = []; GameData.extra_mods = []; GameData.fight_seed = -1
	Sound.music("title")


func _demo(what: String) -> void:
	tour = Modes.plan_next(Modes.new_tour(42))
	for i in 5:
		tour = Modes.tour_result(tour, true)
		tour = Modes.plan_next(Modes.take_card(tour, String(tour.offer[0])))
	if what == "cards": tour = Modes.tour_result(tour, true)
	if what == "end":
		summary = {"n": 7, "coins": 105, "best": true}
		tour = {}
	screen = what


func _store() -> void:
	save["tour"] = tour
	GameData.write_save(save)


func _after_fight(won: bool) -> void:
	tour = Modes.tour_result(tour, won)
	if won:
		screen = "cards"
		sel = 1
		Sound.play("crowd_cheer", -6.0)
	elif tour.over:
		var T: Dictionary = Modes.data().tour
		var c := int(round(int(tour.n) * int(T.coinsPerWin) * float(tour.coinMult)))
		var best := int(tour.n) > int(save.tourBest)
		summary = {"n": int(tour.n), "coins": c, "best": best}
		save.coins = int(save.coins) + c
		if best: save.tourBest = int(tour.n)
		tour = {}
		screen = "end"
		Sound.play("bell", -4.0)
	else:
		tour = Modes.plan_next(tour)
		screen = "next"
		_flash("Tu perds une vie ! Encore %d." % int(tour.lives))
		Sound.play("crowd_ooh", -6.0)
	_store()
	if screen == "end":  # records reached: the trophies that read the save
		Trophies.check_story()
		save = GameData.load_save()


func _flash(s: String) -> void:
	flash = s
	flash_t = 3.0


# ---------------------------------------------------------------- actions

func _start() -> void:
	tour = Modes.plan_next(Modes.new_tour(randi() % 1000000 + 1))
	_store()
	screen = "next"
	Sound.play("menu_select", -4.0)


func _fight() -> void:
	var calm := tour.duplicate(true)
	calm.rules = []
	GameData.mode = "tour"
	GameData.next_opp = String(tour.next)
	GameData.rules = (tour.rules as Array).duplicate()
	GameData.extra_mods = Modes.tour_mods(calm)
	GameData.fight_seed = int(tour.seed) * 7 + int(tour.n)
	Sound.play("bell", -4.0)
	get_tree().change_scene_to_file("res://scenes/fight.tscn")


func _take(i: int) -> void:
	var id := String(tour.offer[i])
	var c := Modes.card(id)
	tour = Modes.plan_next(Modes.take_card(tour, id))
	if c.has("coins"): save.coins = int(save.coins) + int(c.coins)
	_store()
	screen = "next"
	Sound.play("unlock", -4.0, 1.0, 0.0)
	_flash("%s !" % c.name)


func _give_up() -> void:
	tour.lives = 1
	_after_fight(false)


func _back() -> void:
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/modes.tscn")


func _activate() -> void:
	match screen:
		"start": _start()
		"next": _fight() if sel == 0 else _give_up()
		"cards": _take(sel)
		"end": screen = "start"; sel = 0


func _main_rect() -> Rect2: return Rect2(660, 880, 600, 100)


func _small_rect() -> Rect2: return Rect2(1480, 940, 360, 60)


func _card_rect(i: int) -> Rect2: return Rect2(180 + i * 540, 260, 480, 600)


func _unhandled_input(e: InputEvent) -> void:
	var mv := 0
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_LEFT, KEY_UP: mv = -1
			KEY_RIGHT, KEY_DOWN: mv = 1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: _activate()
			KEY_ESCAPE, KEY_BACKSPACE: _back(); return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP: mv = -1
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN: mv = 1
			JOY_BUTTON_A: _activate()
			JOY_BUTTON_B, JOY_BUTTON_START: _back(); return
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		var p: Vector2 = e.position
		if Rect2(40, 30, 260, 80).has_point(p): _back(); return
		match screen:
			"cards":
				for i in 3:
					if _card_rect(i).has_point(p): sel = i; _take(i); return
			"next":
				if _main_rect().has_point(p): _fight()
				elif _small_rect().has_point(p): _give_up()
			_:
				if _main_rect().has_point(p): _activate()
		return
	if mv != 0:
		var n := 3 if screen == "cards" else (2 if screen == "next" else 1)
		sel = wrapi(sel + mv, 0, n)
		Sound.play("menu_move", -6.0)


func _process(dt: float) -> void:
	time += dt
	flash_t = maxf(0.0, flash_t - dt)
	var args := OS.get_cmdline_user_args()
	if "--shot" in args and time > 0.6:
		get_viewport().get_texture().get_image().save_png(String(args[args.find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


# ---------------------------------------------------------------- drawing

func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, align := HORIZONTAL_ALIGNMENT_CENTER, bold := true, w := 1600.0) -> void:
	var f: Font = _bold if bold else _font
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else pos.x
	if outline > 0: draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, INK)
	draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)


func _slant(r: Rect2, k := 16.0) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(k, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(k, 0), Vector2(r.position.x, r.end.y)])


func _button(r: Rect2, label: String, on: bool, col := GOLD) -> void:
	var p := _slant(r, 20)
	draw_colored_polygon(p, col.lerp(Color.WHITE, 0.12 * sin(time * 6.0)) if on else col.darkened(0.35))
	Vec.outline(self, p, INK, 5)
	_text(label, r.position + Vector2(r.size.x / 2, r.size.y * 0.64), int(r.size.y * 0.44), INK, 0, HORIZONTAL_ALIGNMENT_CENTER, true, r.size.x)


func _heart(c: Vector2, r: float, full := true) -> void:
	var p := Vec.path(c + Vector2(0, r * 0.9)).cubic(c + Vector2(-r * 1.4, -r * 0.1), c + Vector2(-r * 0.7, -r * 1.2), c + Vector2(0, -r * 0.4)) \
		.cubic(c + Vector2(r * 0.7, -r * 1.2), c + Vector2(r * 1.4, -r * 0.1), c + Vector2(0, r * 0.9)).done()
	Vec.cel(self, p, Vec.pal(Color("#ff3b4f") if full else Color("#3a2a3a")), 4, 0.6)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#40140c"), Color("#2a1638"), Color("#06040a"), Color("#06040a")]))
	_text("◀ RETOUR", Vector2(70, 84), 30, Color(1, 1, 1, 0.75), 6, HORIZONTAL_ALIGNMENT_LEFT)
	_text("LA TOURNÉE", Vector2(960, 110), 76, Color("#ff6a3a"), 12)
	match screen:
		"start": _draw_start()
		"next": _draw_next()
		"cards": _draw_cards()
		"end": _draw_end()
	if flash_t > 0.0:
		_text(flash, Vector2(960, 1050), 40, Color("#7dffb0"), 9)


func _draw_start() -> void:
	for h in 3: _heart(Vector2(860 + h * 100, 330), 40)
	var lines := ["Des adversaires tirés au hasard, de plus en plus forts.",
		"Tu as 3 vies : chaque défaite en coûte une.",
		"Après chaque victoire, choisis 1 carte bonus parmi 3.",
		"Parfois une règle folle… et tous les 5 combats, c’est sûr !"]
	for i in lines.size(): _text(lines[i], Vector2(960, 470 + i * 56), 34, Color.WHITE, 0, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text("Record : %d victoire%s" % [int(save.tourBest), "s" if int(save.tourBest) > 1 else ""], Vector2(960, 780), 44, GOLD, 8)
	_button(_main_rect(), "C’EST PARTI !", true, Color("#ff6a3a"))


func _draw_next() -> void:
	var n := int(tour.n) + 1
	_text("COMBAT %d" % n, Vector2(960, 200), 56, Color.WHITE, 9)
	for h in maxi(3, int(tour.lives)): _heart(Vector2(120 + h * 76, 220), 28, h < int(tour.lives))
	_text("Victoires : %d" % int(tour.n), Vector2(1200, 220), 34, GOLD, 6, HORIZONTAL_ALIGNMENT_RIGHT, true, 600)
	# the opponent
	var d := GameData.opponent(String(tour.next))
	ModesUI.opp_head(self, String(tour.next), Vector2(960, 420), 1.6, time)
	_text("%s « %s »" % [d.name, d.get("nickname", "")], Vector2(960, 590), 44, Color.WHITE, 8)
	var rules: Array = tour.rules
	if not rules.is_empty():
		for i in rules.size():
			var r := Modes.rule(String(rules[i]))
			_text("RÈGLE FOLLE : %s" % String(r.name).to_upper(), Vector2(960, 650 + i * 70), 38, PINK, 8)
			_text(String(r.desc), Vector2(960, 688 + i * 70), 24, Color(1, 1, 1, 0.75), 0, HORIZONTAL_ALIGNMENT_CENTER, false)
	elif n % int(Modes.data().tour.bossEvery) == 0:
		_text("COMBAT DE BOSS", Vector2(960, 660), 38, Color("#ff6a3a"), 8)
	# the cards held
	var held: Array = tour.cards
	if not held.is_empty():
		_text("Tes cartes :", Vector2(80, 790), 26, Color(1, 1, 1, 0.7), 0, HORIZONTAL_ALIGNMENT_LEFT, false, 400)
		for i in held.size():
			var cx := 80.0 + (i % 6) * 200.0
			var cy := 812.0 + (i / 6) * 44.0
			draw_colored_polygon(_slant(Rect2(cx, cy, 190, 38), 8), Color(0.25, 0.14, 0.3))
			_text(String(Modes.card(String(held[i])).name), Vector2(cx + 95, cy + 27), 20, GOLD, 0, HORIZONTAL_ALIGNMENT_CENTER, true, 186)
	_button(_main_rect(), "COMBATTRE !", sel == 0, Color("#ff6a3a"))
	var sr := _small_rect()
	draw_colored_polygon(_slant(sr, 10), Color(0.3, 0.12, 0.14) if sel == 1 else Color(0.16, 0.1, 0.16))
	_text("Abandonner la Tournée", sr.position + Vector2(sr.size.x / 2, 40), 24, Color(1, 1, 1, 0.8), 0, HORIZONTAL_ALIGNMENT_CENTER, false, sr.size.x)


func _draw_cards() -> void:
	_text("VICTOIRE ! Choisis une carte bonus", Vector2(960, 210), 46, GOLD, 9)
	for i in 3:
		var c := Modes.card(String(tour.offer[i]))
		var r := _card_rect(i)
		var on := i == sel
		var k := 1.0 + (0.04 * sin(time * 5.0) if on else 0.0)
		var rr := Rect2(r.get_center() - r.size * k / 2, r.size * k)
		var p := _slant(rr, 22)
		draw_colored_polygon(p, Color(0.3, 0.12, 0.36) if c.get("once", false) else Color(0.14, 0.18, 0.36))
		Vec.outline(self, p, GOLD if on else Color(1, 1, 1, 0.3), 7.0 if on else 3.0)
		_card_icon(String(c.id), rr.position + Vector2(rr.size.x / 2, 190))
		_text(String(c.name).to_upper(), rr.position + Vector2(rr.size.x / 2, 380), 38, GOLD, 7, HORIZONTAL_ALIGNMENT_CENTER, true, rr.size.x - 30)
		_wrap(String(c.desc), rr.position + Vector2(40, 440), 28, rr.size.x - 80)
		if c.get("once", false): _text("tout de suite", rr.position + Vector2(rr.size.x / 2, rr.size.y - 30), 22, PINK, 0, HORIZONTAL_ALIGNMENT_CENTER, false, rr.size.x)
		else: _text("pour toute la Tournée", rr.position + Vector2(rr.size.x / 2, rr.size.y - 30), 22, Color("#7dffb0"), 0, HORIZONTAL_ALIGNMENT_CENTER, false, rr.size.x)


func _draw_end() -> void:
	_text("FIN DE LA TOURNÉE", Vector2(960, 300), 70, Color.WHITE, 10)
	_text("%d victoire%s" % [int(summary.n), "s" if int(summary.n) > 1 else ""], Vector2(960, 440), 90, GOLD, 12)
	if summary.get("best", false):
		var k := 1.0 + 0.08 * sin(time * 8.0)
		draw_set_transform(Vector2(960, 540), -0.05, Vector2.ONE * k)
		_text("NOUVEAU RECORD !", Vector2.ZERO, 64, Color("#ff6a3a"), 10, HORIZONTAL_ALIGNMENT_CENTER, true, 1200)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_text("+%d pièces" % int(summary.coins), Vector2(960, 660), 52, GOLD, 8)
	_text("Record : %d" % int(save.tourBest), Vector2(960, 740), 34, Color(1, 1, 1, 0.8), 0, HORIZONTAL_ALIGNMENT_CENTER, false)
	_button(_main_rect(), "REJOUER", true, Color("#ff6a3a"))


func _wrap(s: String, pos: Vector2, size_px: int, w: float) -> void:
	var line := ""
	var y := pos.y
	for word in s.split(" "):
		var t := word if line == "" else line + " " + word
		if _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > w and line != "":
			draw_string(_font, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, Color.WHITE)
			y += size_px * 1.25
			line = word
		else: line = t
	draw_string(_font, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, Color.WHITE)


## A drawing per bonus card.
func _card_icon(id: String, c: Vector2) -> void:
	draw_set_transform(c, 0.0, Vector2.ONE * 1.6)
	match id:
		"plomb": BoxerView.glove_icon(self, Vector2.ZERO, 50, {"color": "#6a6f7a", "trim": "#c8ccd6"})
		"piment":
			Vec.cel(self, Vec.path(Vector2(-50, -20)).cubic(Vector2(-20, 40), Vector2(40, 50), Vector2(60, 10)).cubic(Vector2(30, 20), Vector2(0, 0), Vector2(-30, -34)).done(), Vec.pal(Color("#e3242b")), 5, 0.8)
			Vec.cel(self, Vec.ellipse(Vector2(-46, -34), Vector2(16, 10), 0.6), Vec.pal(Color("#3d9a3a")), 4, 0.5)
		"plume":
			Vec.cel(self, Vec.path(Vector2(-40, 50)).cubic(Vector2(-30, -10), Vector2(10, -50), Vector2(50, -60)).cubic(Vector2(30, -10), Vector2(0, 30), Vector2(-40, 50)).done(), Vec.pal(Color("#f4f1e8")), 4, 0.6)
		"ressort":
			var pts := PackedVector2Array()
			for k in 11: pts.append(Vector2(-46 + k * 9.2, (-24 if k % 2 else 24)))
			draw_polyline(pts, INK, 14, true)
			draw_polyline(pts, Color("#c8ccd6"), 8, true)
		"trefle":
			for k in 4: Vec.cel(self, Vec.ellipse(Vector2.from_angle(k * TAU / 4.0 + 0.785) * 24 + Vector2(0, -6), Vector2(22, 22)), Vec.pal(Color("#2fae4a")), 4, 0.6)
		"armure":
			Vec.cel(self, Vec.path(Vector2(-44, -50)).line(Vector2(44, -50)).line(Vector2(40, 10)).quad(Vector2(0, 60), Vector2(-40, 10)).done(), Vec.pal(Color("#c89a5a")), 5, 0.7)
		"vitamine":
			Vec.cel(self, Vec.ellipse(Vector2.ZERO, Vector2(50, 50)), Vec.pal(Color("#ff9a1c")), 5, 0.8)
			for k in 8: Vec.stroke(self, PackedVector2Array([Vector2.ZERO, Vector2.from_angle(k * TAU / 8.0) * 44]), Color(1, 0.85, 0.5), 3)
		"fusee":
			Vec.cel(self, Vec.path(Vector2(0, -60)).quad(Vector2(30, -20), Vector2(24, 40)).line(Vector2(-24, 40)).quad(Vector2(-30, -20), Vector2(0, -60)).done(), Vec.pal(Color("#e8e8f0")), 4, 0.7)
			draw_colored_polygon(Flame.shape(Vector2(0, 44), 18, 2.0, 4, time, 1, Vector2.DOWN), Color("#ffb02e"))
		"escargot":
			Vec.cel(self, Vec.path(Vector2(-60, 40)).line(Vector2(50, 40)).quad(Vector2(60, 10), Vector2(40, 0)).line(Vector2(-60, 30)).done(), Vec.pal(Color("#c8e07a")), 4, 0.5)
			Vec.cel(self, Vec.ellipse(Vector2(-6, 0), Vector2(40, 38)), Vec.pal(Color("#c86a3a")), 5, 0.7)
			draw_arc(Vector2(-6, 0), 20, 0, 5.5, 16, Color(0.4, 0.2, 0.1), 4, true)
		"tirelire":
			Vec.cel(self, Vec.ellipse(Vector2.ZERO, Vector2(60, 44)), Vec.pal(Color("#ff9ad0")), 5, 0.8)
			draw_rect(Rect2(-14, -46, 28, 8), INK)
		"coeur": _heart(Vector2.ZERO, 50)
		"pari":
			Vec.cel(self, Vec.path(Vector2(-40, -40)).line(Vector2(40, -40)).line(Vector2(40, 40)).line(Vector2(-40, 40)).done(), Vec.pal(Color.WHITE), 5, 0.6)
			for q in [Vector2(-20, -20), Vector2(20, 20), Vector2(0, 0)]: draw_circle(q, 8, INK, true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
