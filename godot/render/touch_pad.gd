class_name TouchPad
extends Control
## On-screen controls for phones, multi-touch.
##   left thumb:  a floating joystick: it appears where the thumb lands (left part of the screen).
##                left / right dodge, down holds the guard, up ducks.
##   right thumb: punches to the face (top row) and to the body (bottom row), and the Coup de grace.
## Shown on mobile, or as soon as the screen is touched; hidden when a gamepad or keyboard is used.
## sink(action, down) receives the presses (the fight scene's _axis).

const STICK_HOME := Vector2(290, 850)   # where the stick rests when no thumb is on it
const STICK_R := 130.0                  # travel of the knob
const STICK_DEAD := 0.42                # share of the travel before a direction counts
const STICK_ZONE := Rect2(0, 330, 900, 750)
const DIRS := {"left": "left", "right": "right", "down": "down", "up": "duck"}

const BUTTONS := [
	{"act": ["up", "punchL"], "pos": Vector2(1530, 760), "r": 84.0, "label": "G", "sub": "VISAGE"},
	{"act": ["up", "punchR"], "pos": Vector2(1770, 700), "r": 84.0, "label": "D", "sub": "VISAGE"},
	{"act": ["punchL"], "pos": Vector2(1560, 970), "r": 84.0, "label": "G", "sub": "CORPS"},
	{"act": ["punchR"], "pos": Vector2(1790, 915), "r": 84.0, "label": "D", "sub": "CORPS"},
	{"act": ["super"], "pos": Vector2(1330, 985), "r": 66.0, "label": "GRÂCE", "sub": ""},
]

var sink: Callable
var active := false
var ready_glow := false      # the Coup de grace button glows when a charge is ready
var _fingers := {}           # touch index -> button index
var _stick_finger := -1      # touch index driving the joystick
var _base := STICK_HOME      # joystick centre while held
var _knob := Vector2.ZERO    # knob offset from the centre
var _dir := ""               # direction held ("" = none)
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
			elif _stick_finger < 0 and STICK_ZONE.has_point(e.position):
				_stick_finger = e.index
				_base = Vector2(clampf(e.position.x, STICK_R + 30, 900 - STICK_R), clampf(e.position.y, 330 + STICK_R, 1080 - STICK_R - 20))
				_move_stick(e.position)
		elif e.index == _stick_finger:
			_stick_finger = -1
			_knob = Vector2.ZERO
			_set_dir("")
			_base = STICK_HOME
		elif _fingers.has(e.index):
			_send(_fingers[e.index], false)
			_fingers.erase(e.index)
	elif e is InputEventScreenDrag and e.index == _stick_finger:
		_move_stick(e.position)
	elif e is InputEventScreenDrag and _fingers.has(e.index):
		# sliding a thumb to a neighbouring button switches to it
		var b := _hit(e.position)
		if b >= 0 and b != _fingers[e.index]:
			_send(_fingers[e.index], false)
			_fingers[e.index] = b
			_send(b, true)
	elif (e is InputEventJoypadButton or e is InputEventKey) and e.is_pressed():
		active = false


func _move_stick(p: Vector2) -> void:
	_knob = (p - _base).limit_length(STICK_R)
	if _knob.length() < STICK_R * STICK_DEAD: _set_dir(""); return
	var d := ("left" if _knob.x < 0 else "right") if absf(_knob.x) > absf(_knob.y) else ("up" if _knob.y < 0 else "down")
	_set_dir(d)


func _set_dir(d: String) -> void:
	if d == _dir: return
	if _dir != "" and sink.is_valid(): sink.call(DIRS[_dir], false)
	_dir = d
	if d != "" and sink.is_valid(): sink.call(DIRS[d], true)


## Shows the knob pushed toward d (captures only).
func demo_stick(d: String) -> void:
	_knob = {"left": Vector2(-1, 0), "right": Vector2(1, 0), "up": Vector2(0, -1), "down": Vector2(0, 1)}.get(d, Vector2.ZERO) * STICK_R * 0.8
	_dir = d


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
	_draw_stick()
	for i in BUTTONS.size():
		var b: Dictionary = BUTTONS[i]
		var c: Vector2 = b.pos
		var r: float = b.r
		var on := held(i)
		var gold: bool = b.act.has("super")
		var face: bool = b.act.has("up")
		var col := Color("#ffd23a") if gold else (Color("#ff7a59") if face else Color("#ff4f7b"))
		var glow := gold and ready_glow
		if on: r *= 0.93
		if glow:
			for k in 3: draw_circle(c, r + 8 + k * 7 + 4 * sin(_time * 8.0), Color(1, 0.7, 0.2, 0.12), true, -1.0, true)
		# glassy disc: dark core, coloured rim light, soft top shine
		draw_circle(c + Vector2(0, 6), r, Color(0, 0, 0, 0.3), true, -1.0, true)
		draw_circle(c, r, Color(0.06, 0.04, 0.1, 0.62 if not on else 0.85), true, -1.0, true)
		draw_circle(c, r * 0.86, Color(col, 0.42 if on else (0.32 if glow else 0.16)), true, -1.0, true)
		draw_arc(c, r - 2, 0, TAU, 64, Color(col, 1.0 if on or glow else 0.8), 3.5, true)
		draw_arc(c, r * 0.72, PI * 1.15, PI * 1.85, 24, Color(1, 1, 1, 0.22), 6, true)
		var big: String = b.label
		var fs := 50 if big.length() <= 2 else 24
		var ty := fs * 0.35 - (10 if b.sub != "" else 0)
		draw_string_outline(_font, c + Vector2(-r, ty), big, HORIZONTAL_ALIGNMENT_CENTER, r * 2, fs, 6, Color(0.05, 0.03, 0.08, 0.8))
		draw_string(_font, c + Vector2(-r, ty), big, HORIZONTAL_ALIGNMENT_CENTER, r * 2, fs, Color(1, 1, 1, 0.97))
		if b.sub != "":
			draw_string(_font, c + Vector2(-r, 36), b.sub, HORIZONTAL_ALIGNMENT_CENTER, r * 2, 16, Color(1, 1, 1, 0.75))


## The joystick: a ring with the four actions around it, and a knob following the thumb.
func _draw_stick() -> void:
	var c := _base
	var R := STICK_R + 40.0
	var live := _stick_finger >= 0 or _dir != ""
	draw_circle(c, R, Color(0.06, 0.04, 0.1, 0.42 if live else 0.3), true, -1.0, true)
	draw_arc(c, R, 0, TAU, 72, Color("#7fd4ff", 0.75 if live else 0.45), 3.0, true)
	draw_arc(c, STICK_R * STICK_DEAD, 0, TAU, 40, Color(1, 1, 1, 0.12), 2.0, true)
	var labels := {"left": ["ESQUIVE", Vector2(-1, 0)], "right": ["ESQUIVE", Vector2(1, 0)], "up": ["BAISSE", Vector2(0, -1)], "down": ["GARDE", Vector2(0, 1)]}
	for d in labels:
		var v: Vector2 = labels[d][1]
		var on: bool = _dir == d
		var col := Color("#ffd23a") if on else Color(1, 1, 1, 0.55)
		var tip := c + v * (R - 16)
		var side := Vector2(-v.y, v.x)
		if on: draw_arc(c, R, v.angle() - 0.55, v.angle() + 0.55, 20, Color("#ffd23a"), 7.0, true)
		draw_colored_polygon(PackedVector2Array([tip, tip - v * 20 + side * 16, tip - v * 20 - side * 16]), col)
		var lp := c + v * (R + 34) + Vector2(0, 7)
		if v.y != 0: lp = c + v * (R + (26 if v.y > 0 else 18)) + Vector2(0, 7)
		draw_string_outline(_font, lp - Vector2(80, 0), String(labels[d][0]), HORIZONTAL_ALIGNMENT_CENTER, 160, 18, 5, Color(0.05, 0.03, 0.08, 0.8))
		draw_string(_font, lp - Vector2(80, 0), String(labels[d][0]), HORIZONTAL_ALIGNMENT_CENTER, 160, 18, col)
	var k := c + _knob
	draw_circle(k + Vector2(0, 8), 62, Color(0, 0, 0, 0.3), true, -1.0, true)
	draw_circle(k, 62, Color("#1d6f9a", 0.95), true, -1.0, true)
	draw_circle(k, 54, Color("#2f9bd0", 0.95), true, -1.0, true)
	draw_circle(k + Vector2(-12, -14), 30, Color(1, 1, 1, 0.18), true, -1.0, true)
	draw_arc(k, 62, 0, TAU, 48, Color("#bfeaff", 0.9), 3.0, true)
