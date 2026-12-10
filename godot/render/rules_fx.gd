class_name RulesFx
extends Node2D
## What the crazy rules (data/modes.json, fx field) look like. One node under the boxers (world
## space: the floor) and one over everything (screen space: bubbles, lights, bars, names).
## The fight scene does the rest: bouncing, sizes, slow motion, the chicken referee.

var fx: Array = []      # fx ids of the rules in play
var names: Array = []   # their names, shown in a corner
var over := false       # this node is the screen-space one
var time := 0.0
var _font: Font
var _bubbles: Array = []


func _ready() -> void:
	_font = ThemeDB.fallback_font
	for i in 16: _bubbles.append(Vector3(randf() * 1920.0, randf() * 1200.0, 30.0 + randf() * 70.0))


func has(id: String) -> bool: return fx.has(id)


func _process(dt: float) -> void:
	time += dt
	if over and has("foam"):
		for i in _bubbles.size():
			var b: Vector3 = _bubbles[i]
			b.y -= dt * (40.0 + b.z * 0.6)
			b.x += sin(time * 1.3 + i) * dt * 30.0
			if b.y < -120.0: b = Vector3(randf() * 1920.0, 1200.0, 30.0 + randf() * 70.0)
			_bubbles[i] = b
	if not fx.is_empty(): queue_redraw()


func _draw() -> void:
	if fx.is_empty(): return
	if over: _draw_over()
	else: _draw_under()


func _draw_under() -> void:
	if has("soap"):
		# a wet shine on the canvas and suds round the feet
		for k in 7:
			var y := 760.0 + k * 52.0
			var x := 960.0 + sin(time * 0.7 + k) * 200.0
			draw_line(Vector2(x - 300 + k * 20, y), Vector2(x + 260 - k * 10, y + 6), Color(1, 1, 1, 0.22), 10, true)
		for k in 14:
			var q := Vector2(700 + (k * 73) % 520, 760 + (k * 37) % 120 + sin(time * 2.0 + k) * 4)
			draw_circle(q, 9 + (k % 3) * 5, Color(1, 1, 1, 0.55), true, -1.0, true)
	if has("moon"):
		# the Moon: a dark sky with stars over the stands, grey dust on the ring
		draw_rect(Rect2(-400, -400, 2720, 1060), Color(0.03, 0.04, 0.12, 0.72))
		for k in 60:
			var q := Vector2(fmod(k * 197.0, 2600.0) - 340.0, fmod(k * 83.0, 900.0) - 320.0)
			draw_circle(q, 1.5 + (k % 3), Color(1, 1, 1, 0.5 + 0.5 * sin(time * 2.0 + k)), true, -1.0, true)
		draw_circle(Vector2(1600, 80), 70, Color("#5aa7ff"), true, -1.0, true)  # the Earth, far away
		draw_circle(Vector2(1580, 60), 30, Color("#4ec06a"), true, -1.0, true)
		draw_rect(Rect2(-400, 660, 2720, 900), Color(0.6, 0.62, 0.7, 0.25))


func _draw_over() -> void:
	if has("disco"):
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.05, 0, 0.12, 0.25))
		for i in 7:
			var spot := Vector2(960 + sin(time * 1.1 + i * 1.7) * 820, 560 + cos(time * 0.9 + i * 2.3) * 420)
			draw_circle(spot, 150, Color.from_hsv(fmod(i * 0.14 + time * 0.2, 1.0), 0.8, 1.0, 0.16), true, -1.0, true)
	if has("foam"):
		for b in _bubbles:
			var c := Vector2(b.x, b.y)
			draw_circle(c, b.z, Color(1, 1, 1, 0.38), true, -1.0, true)
			draw_arc(c, b.z, 0, TAU, 32, Color(0.75, 0.9, 1, 0.8), 3, true)
			draw_circle(c + Vector2(-b.z * 0.35, -b.z * 0.35), b.z * 0.2, Color(1, 1, 1, 0.8), true, -1.0, true)
	if has("turbo"):
		for k in 24:
			var a := k * TAU / 24.0 + 0.1
			var r0 := 820.0 + fmod(time * 900.0 + k * 97.0, 300.0)
			var d := Vector2(cos(a), sin(a) * 0.6)
			draw_line(Vector2(960, 540) + d * r0, Vector2(960, 540) + d * (r0 + 140), Color(1, 1, 1, 0.35), 4, true)
	if has("glass"):
		for c in [Vector2(0, 0), Vector2(1920, 0), Vector2(0, 1080), Vector2(1920, 1080)]:
			for k in 5:
				var dir: Vector2 = (Vector2(960, 540) - c).normalized().rotated((k - 2) * 0.25)
				var pts := PackedVector2Array([c])
				var p: Vector2 = c
				for j in 4:
					p += dir.rotated(sin(k * 7.0 + j * 3.0) * 0.5) * 60.0
					pts.append(p)
				draw_polyline(pts, Color(0.2, 0.3, 0.4, 0.5), 7, true); draw_polyline(pts, Color(0.9, 0.97, 1, 0.9), 3, true)
	if has("slowmo"):
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.55, 0.4, 0.2, 0.12))
		draw_rect(Rect2(0, 0, 1920, 70), Color.BLACK)
		draw_rect(Rect2(0, 1010, 1920, 70), Color.BLACK)
	# the rules in play, bottom right
	for i in names.size():
		var s := "★ " + String(names[i])
		var y := 1040.0 - (names.size() - 1 - i) * 40.0 - (70.0 if has("slowmo") else 0.0)
		draw_string_outline(_font, Vector2(1240, y), s, HORIZONTAL_ALIGNMENT_RIGHT, 650, 30, 7, Color(0.05, 0.02, 0.06))
		draw_string(_font, Vector2(1240, y), s, HORIZONTAL_ALIGNMENT_RIGHT, 650, 30, Color("#ff9af0"))
