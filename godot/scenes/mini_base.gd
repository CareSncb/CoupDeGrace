class_name MiniBase
extends Node2D
## What the gym's mini-games share: fonts, outlined text, the gym room, the back button, the end
## of a game (best score in the save, coins, trophies) and the start / end screens.
## A game sets `game_id` (data/modes.json "minigames") and overrides _start, _play_input, _play
## and _draw_play.

const INK := Color(0.05, 0.02, 0.06)
const GOLD := Color("#ffd23a")
const GREEN := Color("#7dffb0")
const RED := Color("#ff5a4a")
const PINK := Color("#ff9af0")

var game_id := "punch"
var screen := "start"   # start | play | end
var save: Dictionary = {}
var time := 0.0
var score := 0
var result: Dictionary = {}
var pops: Array = []    # floating words {text, pos, t, col}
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


func _info() -> Dictionary: return Modes.minigame(game_id)


func _best() -> int: return int(save.get(String(_info().best), 0))


## Override: start a game (call super).
func _start() -> void:
	screen = "play"
	score = 0
	pops = []
	Sound.play("bell", -4.0)


## Ends the game: best score, coins, trophies. `extra` goes into the result for the end screen.
func _finish(title: String, extra := {}) -> void:
	var key := String(_info().best)
	save = GameData.load_save()
	var best := score > int(save.get(key, 0))
	var c := Modes.mini_coins(score, int(_info().coinDiv))
	result = {"score": score, "coins": c, "best": best, "title": title}
	result.merge(extra)
	save.coins = int(save.coins) + c
	if best: save[key] = score
	GameData.write_save(save)
	Trophies.check_story()
	save = GameData.load_save()
	screen = "end"
	Sound.play("bell3", -4.0)
	if c > 0: Sound.play("coin", -2.0, 1.0, 0.0)


func _back() -> void:
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/gym.tscn")


func pop(text: String, pos: Vector2, col: Color) -> void:
	pops.append({"text": text, "pos": pos, "t": 0.0, "col": col})


## Override: a play input. dir: "left" | "right" | "down" | "tap".
func _play_input(_dir: String) -> void:
	pass


## Override: a play frame.
func _play(_dt: float) -> void:
	pass


## Override: the play screen (drawn over the room).
func _draw_play() -> void:
	pass


## Override: the start screen's rules, one line each (the last one in red).
func _rules() -> Array: return []


## Override: the keys line of the start screen.
func _keys() -> String: return ""


## Override: what the screen behind the text shows on the start and end screens.
func _draw_idle() -> void:
	pass


## Override: the end screen's middle lines [[text, colour], ...].
func _end_lines() -> Array: return []


## Override: the room behind everything.
func _draw_room() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color("#5a2e22"))
	for row in 18:
		for col in 22:
			var x := col * 92.0 - (46.0 if row % 2 else 0.0)
			draw_rect(Rect2(x + 3, row * 44.0 + 3, 86, 38), Color("#7a3e2c") if (row * 7 + col * 3) % 5 else Color("#6a3424"))
	draw_rect(Rect2(0, 760, 1920, 320), Color("#b8834e"))
	for k in 12: draw_line(Vector2(k * 180, 760), Vector2(k * 180 - 300, 1080), Color(0.5, 0.32, 0.18, 0.5), 4)


func _unhandled_input(e: InputEvent) -> void:
	var dir := ""
	var go := false
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_LEFT, KEY_X, KEY_A, KEY_Q: dir = "left"
			KEY_RIGHT, KEY_C, KEY_D: dir = "right"
			KEY_DOWN, KEY_S: dir = "down"
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: go = true; dir = "tap"
			KEY_ESCAPE, KEY_BACKSPACE: _back(); return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_X: dir = "left"
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER: dir = "right"
			JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_Y: dir = "down"
			JOY_BUTTON_A, JOY_BUTTON_START: go = true; dir = "tap"
			JOY_BUTTON_B: _back(); return
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		var p: Vector2 = e.position
		if Rect2(40, 30, 260, 80).has_point(p): _back(); return
		go = true
		dir = _touch_dir(p)
	if dir == "" and not go: return
	if screen == "play": _play_input(dir)
	elif go or dir != "": _start()


## Override: what a touch at p means while playing.
func _touch_dir(_p: Vector2) -> String: return "tap"


func _process(dt: float) -> void:
	time += dt
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 0.9)
	if screen == "play": _play(dt)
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
	_draw_room()
	_text("◀ RETOUR", Vector2(170, 84), 30, Color(1, 1, 1, 0.8), 6, true, 260)
	_text(String(_info().name).to_upper(), Vector2(960, 100), 72, GREEN, 12)
	match screen:
		"start":
			_draw_idle()
			var lines := _rules()
			for i in lines.size(): _text(String(lines[i]), Vector2(960, 250 + i * 52), 34, Color.WHITE if i < lines.size() - 1 else Color("#ff8a7a"), 7)
			_text(_keys(), Vector2(960, 700), 28, Color(1, 1, 1, 0.85), 6)
			_text("Record : %d" % _best(), Vector2(960, 800), 44, GOLD, 8)
			_text("APPUIE POUR COMMENCER", Vector2(960, 920), 48, GREEN, 9 + int(2 * sin(time * 6.0)))
		"play":
			_draw_play()
		"end":
			_draw_idle()
			_text(String(result.title), Vector2(960, 260), 70, Color.WHITE, 10)
			_text("%d points" % int(result.score), Vector2(960, 400), 96, GOLD, 12)
			if result.best:
				draw_set_transform(Vector2(960, 500), -0.05, Vector2.ONE * (1.0 + 0.08 * sin(time * 8.0)))
				_text("NOUVEAU RECORD !", Vector2.ZERO, 60, GREEN, 10, true, 1200)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var el := _end_lines()
			for i in el.size(): _text(String(el[i][0]), Vector2(960, 590 + i * 50), 38, el[i][1], 7)
			_text("+%d pièces" % int(result.coins), Vector2(960, 590 + el.size() * 50 + 40), 50, GOLD, 8)
			_text("APPUIE POUR REJOUER", Vector2(960, 930), 44, GREEN, 8)
	for p in pops:
		_text(String(p.text), (p.pos as Vector2) + Vector2(0, -p.t * 90.0), 58, Color(p.col, 1.0 - p.t), 9, true, 700)
