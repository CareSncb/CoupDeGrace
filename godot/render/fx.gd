class_name Fx
extends Node2D
## Impact effects. Each kind reads differently at a glance:
##   light    small white star, short
##   strong   orange star with speed lines
##   counter  big gold star, shock ring, radial lines (with slow motion in the scene)
##   critical huge white-gold burst, double ring, screen flash (Coup de grace)
##   blocked  blue shield arcs and a few sparks, no star
##   whiff    a grey swoosh where the glove passed
##   hurt     red star on the player's side when he is hit

var items: Array = []
## The weak-spot tell: a twinkle on the opponent while his weak spot is open (pos, 0..1).
var tell_pos := Vector2.ZERO
var tell := 0.0
var _time := 0.0


func add(kind: String, pos: Vector2, dir: float = 1.0) -> void:
	var life: float = {"light": 0.14, "strong": 0.22, "counter": 0.38, "critical": 0.5, "blocked": 0.2, "whiff": 0.18, "hurt": 0.24}.get(kind, 0.2)
	items.append({"kind": kind, "pos": pos, "t": 0.0, "life": life, "dir": dir, "rot": randf() * TAU})


func _process(dt: float) -> void:
	_time += dt
	for it in items: it.t += dt
	items = items.filter(func(it): return it.t < it.life)
	queue_redraw()


## Fast overshooting grow (0 -> 1.25 -> 1) in the first fifth of the life, then holds.
static func pop_curve(u: float) -> float:
	var k := minf(1.0, u * 5.0)
	return k * (1.0 + 0.25 * sin(k * PI))


static func star(c: Vector2, r_out: float, r_in: float, n: int, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n * 2:
		var r := r_out if k % 2 == 0 else r_in
		var a := rot + k * PI / n
		pts.append(c + Vector2(cos(a), sin(a)) * r * (0.85 + 0.3 * float((k * 7) % 3) / 2.0))
	return pts


func _draw() -> void:
	_draw_tell()
	const INK := Color(0.1, 0.05, 0.09)
	for it in items:
		var u: float = it.t / it.life
		var c: Vector2 = it.pos
		var pop := pop_curve(u)
		match it.kind:
			"light", "hurt", "strong":
				var big := 1.0 if it.kind == "light" else 1.6
				var col := Color.WHITE if it.kind == "light" else (Color("#ff4d3d") if it.kind == "hurt" else Color("#ffb02e"))
				var s := star(c, 70 * big * pop, 30 * big * pop, 7, it.rot)
				draw_colored_polygon(s, Color(col, 1.0 - u * 0.6))
				Vec.outline(self, s, Color(INK, 1.0 - u), 5)
				draw_colored_polygon(star(c, 34 * big * pop, 16 * big * pop, 7, it.rot + 0.2), Color(1, 1, 0.9, 1.0 - u))
				if it.kind != "light": _lines(c, 9, 90 * big, 150 * big, u, Color(1, 0.95, 0.8, 1.0 - u), 6)
			"counter":
				_ring(c, 60 + u * 260, 14 * (1.0 - u), Color(1, 0.85, 0.3, 1.0 - u))
				_lines(c, 14, 110, 260, u, Color(1, 0.95, 0.6, 1.0 - u), 8)
				var s := star(c, 130 * pop, 52 * pop, 8, it.rot)
				draw_colored_polygon(s, Color("#ffd23a", 1.0 - u * 0.5))
				Vec.outline(self, s, Color(INK, 1.0 - u), 6)
				draw_colored_polygon(star(c, 64 * pop, 28 * pop, 8, it.rot + 0.2), Color(1, 1, 0.92, 1.0 - u))
			"critical":
				_ring(c, 80 + u * 420, 20 * (1.0 - u), Color(1, 1, 1, 1.0 - u))
				_ring(c, 40 + u * 260, 12 * (1.0 - u), Color(1, 0.8, 0.25, 1.0 - u))
				_lines(c, 18, 140, 420, u, Color(1, 1, 0.85, 1.0 - u), 10)
				var s := star(c, 190 * pop, 70 * pop, 9, it.rot)
				draw_colored_polygon(s, Color("#fff2b0", 1.0 - u * 0.4))
				Vec.outline(self, s, Color(INK, 1.0 - u), 7)
			"blocked":
				for k in 3:
					var r := 60.0 + k * 22.0 + u * 40.0
					var a0: float = -PI / 2 - 0.9 + it.dir * 0.2
					draw_arc(c, r, a0, a0 + 1.8, 24, Color(0.6, 0.85, 1.0, (1.0 - u) * (1.0 - k * 0.25)), 7 - k * 2, true)
				for k in 6:
					var a := -PI / 2 + (k - 2.5) * 0.4
					var p := c + Vector2(cos(a), sin(a)) * (50 + u * 120)
					draw_circle(p, 5 * (1.0 - u), Color(1, 1, 1, 1.0 - u), true, -1.0, true)
			"whiff":
				var a0: float = PI + (0.3 if it.dir > 0 else -0.3)
				for k in 3:
					draw_arc(c, 90 + k * 18, a0 - 0.8 * it.dir, a0 + (0.6 + u) * it.dir, 20, Color(1, 1, 1, 0.5 * (1.0 - u) * (1.0 - k * 0.3)), 5, true)


func _ring(c: Vector2, r: float, w: float, col: Color) -> void:
	if w > 0.5: draw_arc(c, r, 0, TAU, 48, col, w, true)


func _lines(c: Vector2, n: int, r0: float, r1: float, u: float, col: Color, w: float) -> void:
	for k in n:
		var a := k * TAU / n + 0.15
		var a_in := r0 + (r1 - r0) * u * 0.6
		var a_out := r0 + (r1 - r0) * minf(1.0, u * 1.6)
		if a_out > a_in:
			draw_line(c + Vector2(cos(a), sin(a)) * a_in, c + Vector2(cos(a), sin(a)) * a_out, col, w * (1.0 - u), true)


## A four-point twinkle with a soft halo: the opponent's weak spot is open right now.
func _draw_tell() -> void:
	if tell <= 0.01: return
	var k := tell * (0.75 + 0.25 * sin(_time * 22.0))
	var c := tell_pos
	draw_circle(c, 70 * k, Color(1, 0.95, 0.6, 0.16 * tell), true, -1.0, true)
	draw_circle(c, 40 * k, Color(1, 0.95, 0.7, 0.22 * tell), true, -1.0, true)
	draw_colored_polygon(Fx.star(c, 64 * k, 9 * k, 4, _time * 1.5), Color(1, 0.92, 0.5, 0.8 * tell))
	draw_colored_polygon(Fx.star(c, 36 * k, 6 * k, 4, _time * 1.5 + PI / 4), Color(1, 1, 1, 0.9 * tell))
	draw_circle(c, 8 * k, Color(1, 1, 1, tell), true, -1.0, true)
