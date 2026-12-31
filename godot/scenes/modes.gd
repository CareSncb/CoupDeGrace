extends Node2D
## MODES DE JEU: three big cards — LA TOURNÉE (its own scene), DÉFI DU JOUR (one fight a day, the
## same for everyone, with two crazy rules) and COMBATS FOUS (pick up to three crazy rules, then an
## opponent in the free-fight menu). The daily fight comes back here: a first win of the day pays
## coins and grows the streak (days in a row).
## Touch: tap. Keyboard / pad: arrows, A / Enter, B / Escape back.

const INK := Color(0.05, 0.02, 0.06)
const GOLD := Color("#ffd23a")
const PINK := Color("#ff9af0")
const MAX_RULES := 3

var view := "hub"          # hub | fous
var sel := 0
var save: Dictionary = {}
var daily: Dictionary = {}
var picked: Array = []     # crazy rules chosen for COMBATS FOUS
var time := 0.0
var toast := ""
var toast_t := 0.0
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	save = GameData.load_save()
	var day := Modes.today()
	for a in OS.get_cmdline_user_args():  # captures: --day=2026-12-25 --view=fous
		if a.begins_with("--day="): day = a.substr(6)
		if a.begins_with("--view="): view = a.substr(7)
	daily = Modes.daily_for(day)
	picked = GameData.rules.duplicate() if GameData.mode == "fous" else []
	if GameData.mode == "daily" and GameData.mode_result != "": _daily_done(GameData.mode_result == "win")
	GameData.mode = ""; GameData.mode_result = ""; GameData.rules = []; GameData.extra_mods = []; GameData.fight_seed = -1
	Sound.music("title")


## Back from the daily fight.
func _daily_done(won: bool) -> void:
	if not won:
		_say("Raté ! Tu peux réessayer autant que tu veux aujourd’hui.")
		return
	if String(save.dailyDone) == String(daily.day):
		_say("Encore gagné ! (la récompense, c’est une fois par jour)")
		return
	var yesterday := Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(String(daily.day) + "T12:00:00") - 86400)
	save.dailyStreak = int(save.dailyStreak) + 1 if String(save.dailyDone) == yesterday else 1
	save.dailyDone = daily.day
	var c := int(Modes.data().daily.coins) + 10 * mini(int(save.dailyStreak) - 1, 10)
	save.coins = int(save.coins) + c
	GameData.write_save(save)
	Trophies.check_story()  # records (streak, coins)
	save = GameData.load_save()
	Sound.play("unlock", -4.0, 1.0, 0.0)
	Sound.play("coin", -2.0, 1.0, 0.0)
	_say("DÉFI RÉUSSI ! +%d pièces — série : %d jour%s" % [c, int(save.dailyStreak), "s" if int(save.dailyStreak) > 1 else ""])


func _say(s: String) -> void:
	toast = s
	toast_t = 4.0


# ---------------------------------------------------------------- layout

func _hub_card(i: int) -> Rect2: return Rect2(130 + (i % 3) * 570, 180 + (i / 3) * 350, 520, 330)


## The two fight settings under the cards (difficulty, mirror): indices 6 and 7.
func _opt_rect(i: int) -> Rect2: return Rect2(300 + i * 680, 900, 640, 84)


const HUB_N := 8


func _rule_card(i: int) -> Rect2: return Rect2(150 + (i % 4) * 410, 200 + (i / 4) * 215, 390, 200)


func _go_rect() -> Rect2: return Rect2(660, 880, 600, 96)


func _rules() -> Array: return Modes.data().rules


# ---------------------------------------------------------------- actions

func _choose(i: int) -> void:
	Sound.play("menu_select", -4.0)
	if view == "hub":
		match i:
			0: get_tree().change_scene_to_file("res://scenes/tour.tscn")
			1:
				GameData.mode = "daily"
				GameData.next_opp = String(daily.opp)
				GameData.rules = daily.rules.duplicate()
				GameData.fight_seed = int(daily.seed)
				get_tree().change_scene_to_file("res://scenes/fight.tscn")
			2:
				view = "fous"
				sel = 0
			3: get_tree().change_scene_to_file("res://scenes/survie.tscn")
			4: get_tree().change_scene_to_file("res://scenes/gym.tscn")
			5: get_tree().change_scene_to_file("res://scenes/album.tscn")
			6:
				var order := GameData.difficulty_order()
				save.difficulty = order[(order.find(String(save.get("difficulty", "normal"))) + 1) % order.size()]
				GameData.write_save(save)
				_say("Difficulté : %s" % String(GameData.difficulty(String(save.difficulty)).label))
			7:
				save.mirror = not save.get("mirror", false)
				GameData.write_save(save)
				_say("MODE MIROIR : tous les boxeurs sont gauchers !" if save.mirror else "Mode miroir désactivé")
	else:
		if i == _rules().size():
			if picked.is_empty():
				_say("Choisis au moins une règle folle !")
				return
			GameData.mode = "fous"
			GameData.rules = picked.duplicate()
			get_tree().change_scene_to_file("res://scenes/menu.tscn")
			return
		var id := String(_rules()[i].id)
		if picked.has(id): picked.erase(id)
		elif picked.size() < MAX_RULES: picked.append(id)
		else: _say("Trois règles au maximum !")


func _back() -> void:
	Sound.play("menu_select", -4.0)
	if view == "fous":
		view = "hub"
		sel = 2
		return
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _unhandled_input(e: InputEvent) -> void:
	var mv := Vector2i.ZERO
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_UP: mv.y = -1
			KEY_DOWN: mv.y = 1
			KEY_LEFT: mv.x = -1
			KEY_RIGHT: mv.x = 1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: _choose(sel)
			KEY_ESCAPE, KEY_BACKSPACE: _back(); return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: mv.y = -1
			JOY_BUTTON_DPAD_DOWN: mv.y = 1
			JOY_BUTTON_DPAD_LEFT: mv.x = -1
			JOY_BUTTON_DPAD_RIGHT: mv.x = 1
			JOY_BUTTON_A: _choose(sel)
			JOY_BUTTON_B, JOY_BUTTON_START: _back(); return
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		var p: Vector2 = e.position
		if Rect2(40, 30, 260, 80).has_point(p): _back(); return
		if view == "hub":
			for i in 6:
				if _hub_card(i).has_point(p): sel = i; _choose(i); return
			for i in 2:
				if _opt_rect(i).has_point(p): sel = 6 + i; _choose(6 + i); return
		else:
			if _go_rect().has_point(p): _choose(_rules().size()); return
			for i in _rules().size():
				if _rule_card(i).has_point(p): sel = i; _choose(i); return
	if mv != Vector2i.ZERO:
		if view == "hub":
			if sel >= 6: sel = (sel + mv.x) if mv.x != 0 and clampi(sel + mv.x, 6, 7) == sel + mv.x else (3 + (sel - 6) * 2 if mv.y < 0 else sel)
			elif mv.y > 0: sel = sel + 3 if sel < 3 else (6 if sel % 3 < 2 else 7)
			elif mv.y < 0: sel = maxi(sel - 3, sel % 3)
			else: sel = clampi(sel + mv.x, (sel / 3) * 3, (sel / 3) * 3 + 2)
		else:
			var n := _rules().size()
			if sel == n: sel = n - 2 if mv.y < 0 else n
			else:
				var s := sel + mv.x + mv.y * 4
				sel = n if s >= n else clampi(s, 0, n - 1)
		Sound.play("menu_move", -6.0)


func _process(dt: float) -> void:
	time += dt
	toast_t = maxf(0.0, toast_t - dt)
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


func _panel(r: Rect2, on: bool, col := Color(0.16, 0.1, 0.22, 0.95), edge := GOLD) -> void:
	var p := _slant(r)
	draw_colored_polygon(p, col)
	Vec.outline(self, p, edge if on else Color(1, 1, 1, 0.22), 6.0 if on else 2.5)


## An opponent's head (for the daily card and the tour).
static func opp_head(ci: CanvasItem, id: String, c: Vector2, s: float, time: float) -> void:
	if ArcadeSprite.draw_portrait(ci, id, c, 210.0 * s): return
	var def := GameData.opponent(id)
	var look: Dictionary = def.look.duplicate(true)
	look["jaw"] = Styles.of(id).get("jaw", "square")
	look["nose"] = Styles.of(id).get("nose", "")
	var sk := Vec.pal(Color.html(String(look.skin)))
	ci.draw_set_transform(c, 0.0, Vector2.ONE * s)
	Head.draw(ci, {"face": {"eyes": "narrow", "mouth": "smirk", "lid": 0.3, "brow": 0.5, "look": 0.0}, "time": time}, look, sk, Vec.pal(Color.html(String(look.get("hair", "#222222")))), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#3a1040"), Color("#13243a"), Color("#06040a"), Color("#06040a")]))
	for k in 16:  # rays
		var a := k * TAU / 16.0 + time * 0.05
		draw_colored_polygon(PackedVector2Array([Vector2(960, 560), Vector2(960, 560) + Vector2.from_angle(a - 0.08) * 1400, Vector2(960, 560) + Vector2.from_angle(a + 0.08) * 1400]), Color(1, 1, 1, 0.025))
	_text("◀ RETOUR", Vector2(70, 84), 30, Color(1, 1, 1, 0.75), 6, HORIZONTAL_ALIGNMENT_LEFT)
	if view == "hub": _draw_hub()
	else: _draw_fous()
	if toast_t > 0.0:
		_text(toast, Vector2(960, 1040), 36, Color("#7dffb0"), 8)


func _draw_hub() -> void:
	_text("MODES DE JEU", Vector2(960, 120), 72, GOLD, 12)
	var tour: Dictionary = save.get("tour", {})
	var live: bool = not tour.is_empty() and not tour.get("over", false)
	var titles := ["LA TOURNÉE", "DÉFI DU JOUR", "COMBATS FOUS", "SURVIE", "MINI-JEUX", "ALBUM DE CARTES"]
	var cols := [Color("#ff6a3a"), Color("#39e6ff"), PINK, Color("#ff3b4f"), Color("#7dffb0"), GOLD]
	for i in 6:
		var r := _hub_card(i)
		var on := i == sel
		var k := 1.0 + (0.03 * sin(time * 5.0) if on else 0.0)
		_panel(Rect2(r.get_center() - r.size * k / 2, r.size * k), on)
		var c := r.position + Vector2(r.size.x / 2, 0)
		_text(titles[i], c + Vector2(0, 62), 44, cols[i], 8, HORIZONTAL_ALIGNMENT_CENTER, true, r.size.x)
		var line := func(txt: String, y: float, col: Color = Color.WHITE, b: bool = false) -> void:
			_text(txt, Vector2(c.x + 70, r.position.y + y), 24 if not b else 26, col, 5 if b else 0, HORIZONTAL_ALIGNMENT_CENTER, b, 340)
		match i:
			0:
				for h in 3: _heart(r.position + Vector2(70 + h * 0, 150 + h * 56), 24)
				line.call("Combats au hasard,", 140)
				line.call("une carte bonus", 172)
				line.call("après chaque victoire.", 204)
				if live: line.call("En cours : combat %d" % (int(tour.n) + 1), 250, Color("#7dffb0"), true)
				line.call("Record : %d" % int(save.tourBest), 296, GOLD, true)
			1:
				opp_head(self, String(daily.opp), r.position + Vector2(100, 200), 0.8, time)
				var d := GameData.opponent(String(daily.opp))
				line.call(String(d.name), 140, Color.WHITE, true)
				for j in (daily.rules as Array).size():
					line.call("★ " + String(Modes.rule(String(daily.rules[j])).name), 180 + j * 32, PINK)
				var done := String(save.dailyDone) == String(daily.day)
				line.call("RÉUSSI ✓" if done else "+%d pièces" % int(Modes.data().daily.coins), 260, Color("#7dffb0") if done else GOLD, true)
				line.call("Série : %d jour%s" % [int(save.dailyStreak), "s" if int(save.dailyStreak) > 1 else ""], 298)
			2:
				for j in 3: _rule_icon(String(["savon", "lune", "poulet"][j]), r.position + Vector2(100, 130 + j * 70), 0.55)
				line.call("Ring savonneux,", 150)
				line.call("arbitre poulet, Lune…", 182)
				line.call("Choisis tes règles,", 240, PINK, true)
				line.call("puis ton adversaire !", 276, PINK, true)
			3:
				_skull(r.position + Vector2(100, 210))
				line.call("Combats à la suite,", 150)
				line.call("ta vie ne remonte pas.", 182)
				line.call("Une défaite : fini !", 214)
				line.call("Record : %d" % int(save.survieBest), 286, GOLD, true)
			4:
				_pad_icon(r.position + Vector2(100, 210))
				line.call("Punching-ball,", 150)
				line.call("Esquive-tomates,", 182)
				line.call("Relève-toi !", 214)
				line.call("Records : %d / %d / %d" % [int(save.miniBest), int(save.get("dodgeBest", 0)), int(save.get("getupBest", 0))], 286, GOLD, true)
			5:
				_card_icon(r.position + Vector2(100, 210))
				var n := (save.beaten as Dictionary).size()
				line.call("Une carte par boxeur", 150)
				line.call("battu. Cartes en or", 182)
				line.call("pour les exploits !", 214)
				line.call("%d / %d" % [n, GameData.all_opponents().size()], 286, GOLD, true)
	var dl := String(GameData.difficulty(String(save.get("difficulty", "normal"))).label).to_upper()
	var opts := ["DIFFICULTÉ : %s" % dl, "MODE MIROIR : %s" % ("OUI" if save.get("mirror", false) else "NON")]
	for i in 2:
		var o := _opt_rect(i)
		_panel(o, sel == 6 + i, Color(0.22, 0.12, 0.3, 0.95) if i == 0 or not save.get("mirror", false) else Color(0.1, 0.3, 0.42, 0.95))
		_text(opts[i], o.position + Vector2(o.size.x / 2, 56), 34, Color.WHITE, 6, HORIZONTAL_ALIGNMENT_CENTER, true, o.size.x)
	_text("Ces réglages comptent pour tous les combats.", Vector2(960, 1030), 22, Color(1, 1, 1, 0.55), 0, HORIZONTAL_ALIGNMENT_CENTER, false)


func _skull(c: Vector2) -> void:
	Vec.cel(self, Vec.ellipse(c + Vector2(0, -10), Vector2(52, 48)), Vec.pal(Color("#f4f1e8")), 5, 0.7)
	Vec.cel(self, Vec.path(c + Vector2(-30, 24)).line(c + Vector2(30, 24)).line(c + Vector2(26, 52)).line(c + Vector2(-26, 52)).done(), Vec.pal(Color("#f4f1e8")), 5, 0.5)
	for sd in [-1.0, 1.0]: draw_circle(c + Vector2(sd * 20, -10), 13, INK, true, -1.0, true)
	BoxerView.glove_icon(self, c + Vector2(48, 30), 26, {"color": "#ff3b4f", "trim": "#f4f1e8"})


func _pad_icon(c: Vector2) -> void:
	for k in 3: draw_arc(c, 30 + k * 18, 0, TAU, 32, [Color("#ff3b4f"), Color.WHITE, Color("#ff3b4f")][k], 14, true)
	draw_circle(c, 18, Color("#ffd23a"), true, -1.0, true)
	BoxerView.glove_icon(self, c + Vector2(40, 46), 30, {"color": "#2fd6a0", "trim": "#f4f1e8"})


func _card_icon(c: Vector2) -> void:
	for k in 3:
		var o := c + Vector2(-26 + k * 22, 0)
		draw_set_transform(o, (k - 1) * 0.18, Vector2.ONE)
		var p := PackedVector2Array([Vector2(-40, -60), Vector2(40, -60), Vector2(40, 60), Vector2(-40, 60)])
		draw_colored_polygon(p, [Color("#3a6ac8"), Color("#9a6cff"), GOLD][k])
		Vec.outline(self, p, INK, 4)
		draw_circle(Vector2(0, -10), 18, Color(1, 1, 1, 0.5), true, -1.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_fous() -> void:
	_text("COMBATS FOUS", Vector2(960, 130), 72, PINK, 12)
	_text("Choisis jusqu’à trois règles folles", Vector2(960, 178), 28, Color(1, 1, 1, 0.7), 0, HORIZONTAL_ALIGNMENT_CENTER, false)
	for i in _rules().size():
		var rd: Dictionary = _rules()[i]
		var r := _rule_card(i)
		var on := picked.has(String(rd.id))
		_panel(r, i == sel, Color(0.36, 0.12, 0.4, 0.95) if on else Color(0.16, 0.1, 0.22, 0.95), GOLD)
		if on: Vec.outline(self, _slant(r.grow(-6)), PINK, 4)
		_rule_icon(String(rd.id), r.position + Vector2(70, 80), 0.75)
		_text(String(rd.name), r.position + Vector2(140, 60), 24, PINK if on else Color.WHITE, 5, HORIZONTAL_ALIGNMENT_LEFT, true, 245)
		_wrap(String(rd.desc), r.position + Vector2(140, 98), 20, 235)
		if on: _text("✓", r.position + Vector2(r.size.x - 40, 50), 44, Color("#7dffb0"), 6)
	var g := _go_rect()
	_panel(g, sel == _rules().size(), GOLD if not picked.is_empty() else Color(0.3, 0.26, 0.34))
	_text("CHOISIR L’ADVERSAIRE ▶", g.position + Vector2(g.size.x / 2, 64), 42, INK, 0, HORIZONTAL_ALIGNMENT_CENTER, true, g.size.x)


## A few lines of small text, wrapped to a width.
func _wrap(s: String, pos: Vector2, size_px: int, w: float) -> void:
	var line := ""
	var y := pos.y
	for word in s.split(" "):
		var t := word if line == "" else line + " " + word
		if _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > w and line != "":
			draw_string(_font, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, w, size_px, Color(1, 1, 1, 0.8))
			y += size_px * 1.2
			line = word
		else: line = t
	draw_string(_font, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, w, size_px, Color(1, 1, 1, 0.8))


func _heart(c: Vector2, r: float) -> void:
	var p := Vec.path(c + Vector2(0, r * 0.9)).cubic(c + Vector2(-r * 1.4, -r * 0.1), c + Vector2(-r * 0.7, -r * 1.2), c + Vector2(0, -r * 0.4)) \
		.cubic(c + Vector2(r * 0.7, -r * 1.2), c + Vector2(r * 1.4, -r * 0.1), c + Vector2(0, r * 0.9)).done()
	Vec.cel(self, p, Vec.pal(Color("#ff3b4f")), 4, 0.6)


## A small drawing per crazy rule.
func _rule_icon(id: String, c: Vector2, s: float) -> void:
	draw_set_transform(c, 0.0, Vector2.ONE * s)
	var w := Vec.pal(Color("#f7f3ea"))
	match id:
		"savon":
			Vec.cel(self, Vec.ellipse(Vector2.ZERO, Vector2(54, 34), -0.2), Vec.pal(Color("#ff9ad0")), 4, 0.7)
			for k in 3: draw_circle(Vector2(-30 + k * 34, -50 - k * 8), 12 + k * 3, Color(1, 1, 1, 0.8), true, -1.0, true)
		"trampoline":
			Vec.cel(self, Vec.ellipse(Vector2(0, 20), Vector2(60, 18)), Vec.pal(Color("#3a6ac8")), 4, 0.5)
			Vec.cel(self, Vec.ellipse(Vector2(0, -36 - absf(sin(time * 5.0)) * 20), Vector2(18, 18)), Vec.pal(Color("#ff6a3a")), 4, 0.6)
		"lune":
			Vec.cel(self, Vec.ellipse(Vector2.ZERO, Vector2(50, 50)), Vec.pal(Color("#f2e6a8")), 4, 0.7)
			for q in [Vector2(-14, -10), Vector2(16, 12), Vector2(10, -22)]: draw_circle(q, 8, Color("#c9b978"), true, -1.0, true)
		"tetes":
			Vec.cel(self, Vec.ellipse(Vector2(0, -16), Vector2(50, 46)), Vec.pal(Color("#e8b08a")), 4, 0.7)
			Vec.cel(self, Vec.ellipse(Vector2(0, 46), Vector2(14, 20)), Vec.pal(Color("#e8b08a")), 3, 0.5)
		"mini":
			Vec.cel(self, Vec.ellipse(Vector2(0, 10), Vector2(16, 22)), Vec.pal(Color("#e8b08a")), 3, 0.5)
			Vec.cel(self, Vec.ellipse(Vector2(0, -20), Vector2(12, 12)), Vec.pal(Color("#e8b08a")), 3, 0.5)
		"gants":
			BoxerView.glove_icon(self, Vector2.ZERO, 50, {"color": "#e23b3b", "trim": "#f4f1e8"})
		"mousse":
			for k in 4: draw_circle(Vector2(-30 + k * 22, -20 + (k % 2) * 34), 20 + (k % 2) * 6, Color(0.8, 0.92, 1, 0.75), true, -1.0, true)
		"cinema":
			Vec.cel(self, Vec.path(Vector2(-50, -30)).line(Vector2(50, -30)).line(Vector2(50, 30)).line(Vector2(-50, 30)).done(), Vec.pal(Color("#2a2a32")), 4, 0.4)
			for k in 5: draw_rect(Rect2(-46 + k * 20, -26, 10, 8), Color.WHITE)
		"poulet":
			Vec.cel(self, Vec.ellipse(Vector2(0, 10), Vector2(40, 34)), w, 4, 0.7)
			Vec.cel(self, Vec.ellipse(Vector2(-16, -30), Vector2(20, 20)), w, 4, 0.7)
			Vec.cel(self, Vec.ellipse(Vector2(-16, -54), Vector2(10, 10)), Vec.pal(Color("#e0262f")), 3, 0.4)
			Vec.cel(self, PackedVector2Array([Vector2(-34, -32), Vector2(-54, -26), Vector2(-34, -22)]), Vec.pal(Color("#f2b81c")), 3, 0.3)
		"disco":
			Vec.cel(self, Vec.ellipse(Vector2.ZERO, Vector2(46, 46)), Vec.pal(Color("#c8ccd6")), 4, 0.6)
			for k in 8: draw_rect(Rect2(Vector2.from_angle(k * 0.8 + time) * 26 - Vector2(6, 6), Vector2(12, 12)), Color.from_hsv(k * 0.12, 0.5, 1.0))
		"turbo":
			for k in 3: Vec.stroke(self, PackedVector2Array([Vector2(-50, -20 + k * 20), Vector2(30, -20 + k * 20)]), Color("#39e6ff"), 6)
			draw_colored_polygon(PackedVector2Array([Vector2(20, -40), Vector2(56, 0), Vector2(20, 40)]), Color("#ff6a3a"))
		"fragile":
			Vec.cel(self, Vec.path(Vector2(-30, -50)).line(Vector2(30, -50)).line(Vector2(20, 40)).line(Vector2(-20, 40)).done(), Vec.pal(Color("#bfe8ff")), 4, 0.6)
			Vec.stroke(self, PackedVector2Array([Vector2(-10, -40), Vector2(4, -10), Vector2(-6, 10), Vector2(8, 34)]), Color(0.2, 0.3, 0.4), 3)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
