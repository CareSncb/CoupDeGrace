class_name CrowdThrow
extends Node2D
## The crowd reacts to a knockdown: bouquets of flowers rain on the ring when you floor him,
## tomatoes splat on the screen when you hit the floor. data/modes.json "crowd" gives how many.
## bouquets(n) and tomatoes(n) start them; lives in the HUD layer (screen space).

const INK := Color(0.05, 0.02, 0.08)

var items: Array = []   # {kind, from, to, t, delay, spin, col}


func bouquets(n: int) -> void:
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		items.append({"kind": "bouquet", "from": Vector2(960 + side * randf_range(700, 1100), randf_range(500, 1150)),
			"to": Vector2(randf_range(520, 1400), randf_range(760, 900)), "t": 0.0, "delay": i * 0.12, "spin": randf_range(-6, 6),
			"col": [Color("#ff5f8a"), Color("#ffd23a"), Color("#c89aff"), Color("#ff8a3a")][i % 4]})


func tomatoes(n: int) -> void:
	for i in n:
		items.append({"kind": "tomato", "from": Vector2(randf_range(200, 1720), 1200), "to": Vector2(randf_range(260, 1660), randf_range(200, 760)),
			"t": 0.0, "delay": i * 0.16, "spin": randf_range(-8, 8), "col": Color("#e0262f")})


func _process(dt: float) -> void:
	if items.is_empty(): return
	for it in items: it.t += dt
	items = items.filter(func(it): return it.t - it.delay < (5.0 if it.kind == "bouquet" else 3.2))
	queue_redraw()


func _draw() -> void:
	for it in items:
		var u: float = it.t - it.delay
		if u <= 0.0: continue
		var fly := 0.7
		var k := clampf(u / fly, 0.0, 1.0)
		var p: Vector2 = (it.from as Vector2).lerp(it.to, k) + Vector2(0, -sin(k * PI) * 320)
		if it.kind == "bouquet":
			var a := 1.0 - clampf((u - 4.2) * 1.5, 0.0, 1.0)
			_bouquet(p, it.spin * minf(u, fly), it.col, a)
		else:
			if k < 1.0: _tomato(p, it.spin * u, 1.0)
			else: _splat(it.to, u - fly, it.spin)


func _bouquet(p: Vector2, rot: float, col: Color, a: float) -> void:
	draw_set_transform(p, rot, Vector2.ONE * 1.7)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(4, 50), Vector2(-4, 50)]), Color(0.2, 0.6, 0.25, a))
	draw_colored_polygon(PackedVector2Array([Vector2(-22, -4), Vector2(22, -4), Vector2(8, 26), Vector2(-8, 26)]), Color(0.95, 0.95, 1.0, a))
	for q in [Vector2(-14, -14), Vector2(14, -14), Vector2(0, -26), Vector2(0, -8)]:
		draw_circle(q, 13, Color(INK, a), true, -1.0, true)
		draw_circle(q, 10, Color(col, a), true, -1.0, true)
		draw_circle(q, 4, Color(1, 0.95, 0.6, a), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _tomato(p: Vector2, rot: float, s: float) -> void:
	draw_set_transform(p, rot, Vector2.ONE * s)
	draw_circle(Vector2.ZERO, 30, INK, true, -1.0, true)
	draw_circle(Vector2.ZERO, 26, Color("#e0262f"), true, -1.0, true)
	draw_circle(Vector2(-8, -8), 7, Color(1, 1, 1, 0.5), true, -1.0, true)
	for k in 5: draw_line(Vector2.ZERO + Vector2(0, -24), Vector2(0, -24) + Vector2.from_angle(-PI / 2 + (k - 2) * 0.5) * 14, Color("#3d9a3a"), 5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A tomato squashed on the screen glass, dripping, then fading.
func _splat(c: Vector2, u: float, seed_v: float) -> void:
	var a := 1.0 - clampf((u - 1.8) * 1.2, 0.0, 1.0)
	var col := Color("#d0242a", 0.9 * a)
	var poly := PackedVector2Array()
	for i in 16:
		var r := 70.0 + 26.0 * sin(i * 2.3 + seed_v) + (18.0 if i % 3 == 0 else 0.0)
		poly.append(c + Vector2.from_angle(i * TAU / 16.0) * r * minf(1.0, u * 8.0))
	draw_colored_polygon(poly, col)
	for i in 4:
		var x := c.x - 45 + i * 30
		var len := minf(u, 2.0) * (60.0 + 25.0 * sin(i + seed_v))
		draw_line(Vector2(x, c.y + 40), Vector2(x, c.y + 60 + len), col, 14)
		draw_circle(Vector2(x, c.y + 60 + len), 9, col, true, -1.0, true)
	for i in 5: draw_circle(c + Vector2.from_angle(i * 1.3 + seed_v) * 30, 8, Color(1, 0.9, 0.5, 0.7 * a), true, -1.0, true)
	if u < 0.4:
		draw_string(ThemeDB.fallback_font, c + Vector2(-120, -90), "SPLOTCH !", HORIZONTAL_ALIGNMENT_CENTER, 240, 44, Color(1, 0.9, 0.3, 1.0 - u * 2.5))
