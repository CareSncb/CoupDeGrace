extends Node2D
## SURVIE: fights in a row against random boxers from every circuit (core/modes.gd). Your health
## carries over (a little comes back after each win) and each boxer is harder than the last. One
## defeat ends the run. The run lives in the save ("survie"); the best is "survieBest".
## Screens: start | next | end. Touch: tap. Keyboard / pad: arrows, A / Enter, B / Escape back.

const INK := Color(0.05, 0.02, 0.06)
const GOLD := Color("#ffd23a")
const RED := Color("#ff3b4f")
const ModesUI := preload("res://scenes/modes.gd")

var screen := "start"
var save: Dictionary = {}
var run: Dictionary = {}
var summary: Dictionary = {}
var sel := 0
var time := 0.0
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	save = GameData.load_save()
	run = save.get("survie", {})
	for a in OS.get_cmdline_user_args():  # captures: --demoSurvie=next|end
		if a.begins_with("--demoSurvie="):
			run = Modes.survival_next(Modes.survival_result(Modes.survival_next(Modes.new_survival(9)), true, 0.45))
			screen = a.substr(13)
			if screen == "end": summary = {"n": 6, "coins": 60, "best": true}
	if GameData.mode == "survie" and GameData.mode_result != "" and not run.is_empty():
		_after_fight(GameData.mode_result == "win")
	elif not run.is_empty() and not run.get("over", false) and screen == "start":
		screen = "next"
	GameData.mode = ""; GameData.mode_result = ""; GameData.extra_mods = []; GameData.fight_seed = -1; GameData.start_hp = -1.0
	Sound.music("title")


func _store() -> void:
	save["survie"] = run
	GameData.write_save(save)


func _after_fight(won: bool) -> void:
	run = Modes.survival_result(run, won, GameData.end_hp)
	if run.over:
		var c := int(run.n) * int(Modes.data().survival.coinsPerWin)
		var best := int(run.n) > int(save.survieBest)
		summary = {"n": int(run.n), "coins": c, "best": best}
		save.coins = int(save.coins) + c
		if best: save.survieBest = int(run.n)
		run = {}
		screen = "end"
		Sound.play("bell", -4.0)
	else:
		run = Modes.survival_next(run)
		screen = "next"
		Sound.play("crowd_cheer", -6.0)
	_store()
	if run.is_empty():  # records reached: the trophies that read the save
		Trophies.check_story()
		save = GameData.load_save()


func _start() -> void:
	run = Modes.survival_next(Modes.new_survival(randi() % 1000000 + 1))
	_store()
	screen = "next"
	Sound.play("menu_select", -4.0)


func _fight() -> void:
	GameData.mode = "survie"
	GameData.next_opp = String(run.next)
	GameData.extra_mods = Modes.survival_mods(run)
	GameData.fight_seed = int(run.seed) * 11 + int(run.n)
	GameData.start_hp = float(run.hp)
	Sound.play("bell", -4.0)
	get_tree().change_scene_to_file("res://scenes/fight.tscn")


func _give_up() -> void:
	_after_fight(false)


func _back() -> void:
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/modes.tscn")


func _activate() -> void:
	match screen:
		"start": _start()
		"next": _fight() if sel == 0 else _give_up()
		"end": screen = "start"; sel = 0


func _main_rect() -> Rect2: return Rect2(660, 880, 600, 100)


func _small_rect() -> Rect2: return Rect2(1480, 940, 360, 60)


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
		if screen == "next" and _small_rect().has_point(p): _give_up(); return
		if _main_rect().has_point(p): sel = 0; _activate()
		return
	if mv != 0 and screen == "next":
		sel = wrapi(sel + mv, 0, 2)
		Sound.play("menu_move", -6.0)


func _process(dt: float) -> void:
	time += dt
	var args := OS.get_cmdline_user_args()
	if "--shot" in args and time > 0.6:
		get_viewport().get_texture().get_image().save_png(String(args[args.find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, align := HORIZONTAL_ALIGNMENT_CENTER, bold := true, w := 1600.0) -> void:
	var f: Font = _bold if bold else _font
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else pos.x
	if outline > 0: draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, INK)
	draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)


func _slant(r: Rect2, k := 16.0) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(k, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(k, 0), Vector2(r.position.x, r.end.y)])


func _button(r: Rect2, label: String, on: bool, col := RED) -> void:
	var p := _slant(r, 20)
	draw_colored_polygon(p, col.lerp(Color.WHITE, 0.12 * sin(time * 6.0)) if on else col.darkened(0.35))
	Vec.outline(self, p, INK, 5)
	_text(label, r.position + Vector2(r.size.x / 2, r.size.y * 0.64), int(r.size.y * 0.44), INK, 0, HORIZONTAL_ALIGNMENT_CENTER, true, r.size.x)


## The player's health carried into the next fight.
func _health_bar(c: Vector2, frac: float) -> void:
	var r := Rect2(c - Vector2(400, 26), Vector2(800, 52))
	draw_colored_polygon(_slant(r, 14), Color(0.1, 0.06, 0.12))
	var f := Rect2(r.position + Vector2(6, 6), Vector2((r.size.x - 12) * frac, r.size.y - 12))
	draw_colored_polygon(_slant(f, 10), Color("#2fd6a0") if frac > 0.5 else (Color("#ffd23a") if frac > 0.25 else RED))
	Vec.outline(self, _slant(r, 14), Color(1, 1, 1, 0.6), 3)
	_text("TA VIE : %d %%" % int(round(frac * 100.0)), c + Vector2(0, 14), 32, Color.WHITE, 6)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#3a0a10"), Color("#1a0a24"), Color("#06040a"), Color("#06040a")]))
	_text("◀ RETOUR", Vector2(70, 84), 30, Color(1, 1, 1, 0.75), 6, HORIZONTAL_ALIGNMENT_LEFT)
	_text("SURVIE", Vector2(960, 110), 80, RED, 12)
	match screen:
		"start":
			var lines := ["Des combats à la suite contre des boxeurs de tous les circuits.",
				"Ta vie ne remonte pas entre les combats : juste un petit peu après chaque victoire.",
				"Chaque adversaire est un peu plus fort que le précédent.",
				"Une seule défaite, et c’est fini !"]
			for i in lines.size(): _text(lines[i], Vector2(960, 360 + i * 60), 34, Color.WHITE, 0, HORIZONTAL_ALIGNMENT_CENTER, false)
			_text("Record : %d victoire%s" % [int(save.survieBest), "s" if int(save.survieBest) > 1 else ""], Vector2(960, 720), 48, GOLD, 8)
			_button(_main_rect(), "C’EST PARTI !", true)
		"next":
			_text("COMBAT %d" % (int(run.n) + 1), Vector2(960, 200), 56, Color.WHITE, 9)
			_text("Victoires : %d" % int(run.n), Vector2(1840, 210), 34, GOLD, 6, HORIZONTAL_ALIGNMENT_RIGHT, true, 600)
			var d := GameData.opponent(String(run.next))
			ModesUI.opp_head(self, String(run.next), Vector2(960, 420), 1.6, time)
			_text("%s « %s »" % [d.name, d.get("nickname", "")], Vector2(960, 590), 44, Color.WHITE, 8)
			if int(run.n) > 0: _text("Il est %d %% plus fort que d’habitude" % int(round(float(Modes.data().survival.damageStep) * int(run.n) * 100.0)), Vector2(960, 650), 28, Color("#ff9a6a"), 5)
			_health_bar(Vector2(960, 760), float(run.hp))
			_button(_main_rect(), "COMBATTRE !", sel == 0)
			var sr := _small_rect()
			draw_colored_polygon(_slant(sr, 10), Color(0.3, 0.12, 0.14) if sel == 1 else Color(0.16, 0.1, 0.16))
			_text("Arrêter ici", sr.position + Vector2(sr.size.x / 2, 40), 24, Color(1, 1, 1, 0.8), 0, HORIZONTAL_ALIGNMENT_CENTER, false, sr.size.x)
		"end":
			_text("FIN DE LA SURVIE", Vector2(960, 300), 70, Color.WHITE, 10)
			_text("%d victoire%s" % [int(summary.n), "s" if int(summary.n) > 1 else ""], Vector2(960, 440), 90, GOLD, 12)
			if summary.get("best", false):
				draw_set_transform(Vector2(960, 540), -0.05, Vector2.ONE * (1.0 + 0.08 * sin(time * 8.0)))
				_text("NOUVEAU RECORD !", Vector2.ZERO, 64, RED, 10, HORIZONTAL_ALIGNMENT_CENTER, true, 1200)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_text("+%d pièces" % int(summary.coins), Vector2(960, 660), 52, GOLD, 8)
			_text("Record : %d" % int(save.survieBest), Vector2(960, 740), 34, Color(1, 1, 1, 0.8), 0, HORIZONTAL_ALIGNMENT_CENTER, false)
			_button(_main_rect(), "REJOUER", true)
