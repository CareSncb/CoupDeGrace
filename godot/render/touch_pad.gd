class_name TouchPad
extends Control
## On-screen buttons for phones, multi-touch: each finger holds the button it pressed.
##   left thumb:  dodge left, dodge right, guard (below), duck (above)
##   right thumb: punches to the face (top row) and to the body (bottom row), and the Coup de grace
## Shown on mobile, or as soon as the screen is touched; hidden when a gamepad or keyboard is used.
## sink(action, down) receives the presses (the fight scene's _axis).

const BUTTONS := [
	{"act": ["left"], "pos": Vector2(150, 860), "r": 88.0, "label": "◀", "sub": "ESQUIVE"},
	{"act": ["right"], "pos": Vector2(410, 860), "r": 88.0, "label": "▶", "sub": "ESQUIVE"},
	{"act": ["down"], "pos": Vector2(280, 1000), "r": 70.0, "label": "GARDE", "sub": ""},
	{"act": ["duck"], "pos": Vector2(280, 715), "r": 70.0, "label": "▼", "sub": "BAISSE"},
	{"act": ["up", "punchL"], "pos": Vector2(1520, 745), "r": 82.0, "label": "G", "sub": "VISAGE"},
	{"act": ["up", "punchR"], "pos": Vector2(1770, 745), "r": 82.0, "label": "D", "sub": "VISAGE"},
	{"act": ["punchL"], "pos": Vector2(1520, 960), "r": 82.0, "label": "G", "sub": "CORPS"},
	{"act": ["punchR"], "pos": Vector2(1770, 960), "r": 82.0, "label": "D", "sub": "CORPS"},
	{"act": ["super"], "pos": Vector2(1290, 990), "r": 70.0, "label": "GRÂCE", "sub": ""},
]

var sink: Callable
var active := false
var ready_glow := false      # the Coup de grace button glows when a charge is ready
var _fingers := {}           # touch index -> button index
var _font: Font
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	_font = ThemeDB.fallback_font
	active = OS.has_feature("mobile")


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		active = true
		if e.pressed:
			var b := _hit(e.position)
			if b >= 0:
				_fingers[e.index] = b
				_send(b, true)
		elif _fingers.has(e.index):
			_send(_fingers[e.index], false)
			_fingers.erase(e.index)
	elif e is InputEventScreenDrag and _fingers.has(e.index):
		# sliding a thumb to a neighbouring button switches to it
		var b := _hit(e.position)
		if b >= 0 and b != _fingers[e.index]:
			_send(_fingers[e.index], false)
			_fingers[e.index] = b
			_send(b, true)
	elif (e is InputEventJoypadButton or e is InputEventKey) and e.is_pressed():
		active = false


func _hit(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in BUTTONS.size():
		var d: float = p.distance_to(BUTTONS[i].pos)
		if d < float(BUTTONS[i].r) * 1.25 and d < best_d:
			best = i; best_d = d
	return best


func _send(b: int, down: bool) -> void:
	if not sink.is_valid(): return
	for a in BUTTONS[b].act: sink.call(a, down)


func held(b: int) -> bool:
	return _fingers.values().has(b)


func _process(dt: float) -> void:
	_time += dt
	visible = active
	if visible: queue_redraw()


func _draw() -> void:
	for i in BUTTONS.size():
		var b: Dictionary = BUTTONS[i]
		var c: Vector2 = b.pos
		var r: float = b.r
		var on := held(i)
		var gold: bool = b.act.has("super")
		var col := Color("#ffd23a") if gold else (Color("#ff8a6a") if b.act.has("punchL") or b.act.has("punchR") else Color("#7fd4ff"))
		var glow := gold and ready_glow
		if glow: draw_circle(c, r + 10 + 4 * sin(_time * 8.0), Color(1, 0.85, 0.3, 0.35), true, -1.0, true)
		draw_circle(c, r, Color(0.05, 0.03, 0.08, 0.55 if not on else 0.8), true, -1.0, true)
		draw_circle(c, r * (0.92 if on else 1.0), Color(col, 0.35 if on else 0.14), true, -1.0, true)
		draw_arc(c, r, 0, TAU, 48, Color(col, 0.95 if on or glow else 0.6), 4, true)
		var big: String = b.label
		var fs := 46 if big.length() <= 2 else 26
		draw_string_outline(_font, c + Vector2(-r, fs * 0.35 - (8 if b.sub != "" else 0)), big, HORIZONTAL_ALIGNMENT_CENTER, r * 2, fs, 6, Color(0.05, 0.03, 0.08, 0.8))
		draw_string(_font, c + Vector2(-r, fs * 0.35 - (8 if b.sub != "" else 0)), big, HORIZONTAL_ALIGNMENT_CENTER, r * 2, fs, Color(1, 1, 1, 0.95))
		if b.sub != "":
			draw_string(_font, c + Vector2(-r, 38), b.sub, HORIZONTAL_ALIGNMENT_CENTER, r * 2, 17, Color(col, 0.9))
