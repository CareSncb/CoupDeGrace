class_name FinishFx
extends Node2D
## The effects around a KO finish (render/finish.gd), in two layers: "under" (behind the opponent:
## dust on the canvas, the back ropes stretched by the wall finish, the ice trail) and "over" (in
## front: the spinning top's ghost trail and swirl, the ice block and its shards, lightning, the
## launch twinkle, stars, the fire blast and its smoke).

var layer := "over"
var kind := ""          # "" = nothing to draw
var u := 0.0            # 0..1 through the finish
var pos := Vector2.ZERO # the opponent's feet on screen
var head := Vector2.ZERO
var sc := 1.0
var rot := 0.0
var time := 0.0
var cloth := Color.WHITE        # the opponent's colours, for the ghost trail
var ropes: Array = ["#f4f1e8", "#c23a32", "#2c4f9a"]
var _trail: Array = []          # recent body centres of the spinning top
var _shards: Array = []         # [dir, spin, size] of the ice block's pieces


func _ready() -> void:
	# fixed pieces (no randomness: a capture is the same every time)
	for i in 20:
		var a := TAU * i / 20.0 + sin(i * 7.1) * 0.3
		_shards.append([Vector2(cos(a), sin(a) - 0.6), sin(i * 3.3) * 9.0, 16.0 + 14.0 * absf(sin(i * 2.7))])


func _process(dt: float) -> void:
	time += dt
	if kind == "spin" and layer == "over":
		_trail.push_front(pos + Vector2(0, -230.0 * sc))
		if _trail.size() > 14: _trail.pop_back()
	elif kind == "": _trail.clear()
	queue_redraw()


func _draw() -> void:
	if kind == "": return
	if layer == "under": _under()
	else: _over()


func _under() -> void:
	match kind:
		"ice":
			if u > 0.08 and u < 0.9:
				# a shiny streak where the block slid
				var a := 0.35 * (1.0 - absf(u - 0.5) * 2.0)
				draw_colored_polygon(Vec.ellipse(pos + Vector2(0, 10), Vector2(220 * sc, 26 * sc)), Color(0.8, 0.95, 1.0, a))
		"wall":
			if u > 0.25 and u < 0.62:
				# the back ropes take him and stretch backwards in a V
				var k := sin(PI * clampf((u - 0.3) / 0.3, 0.0, 1.0))
				for r in 3:
					var y := 400.0 + r * 75.0
					var bulge := Vector2(pos.x, y - 40.0 * k + 30.0)
					var pts := PackedVector2Array([Vector2(270, y), bulge, Vector2(1650, y)])
					draw_polyline(pts, Color("#1a1024"), 16, true)
					draw_polyline(pts, Color(ropes[r]), 10, true)
		"launch", "flatten", "blast", "zap":
			var at: float = {"launch": 0.8, "flatten": 0.0, "blast": 0.78, "zap": 0.88}[kind]
			_dust(clampf((u - at) / 0.2, 0.0, 1.0))
		_:
			if u > 0.9: _dust(clampf((u - 0.9) / 0.1, 0.0, 1.0))


## A ring of dust puffs spreading from the feet.
func _dust(k: float) -> void:
	if k <= 0.0 or k >= 1.0: return
	for i in 9:
		var a := PI + PI * i / 8.0
		var p := pos + Vector2(cos(a) * (60.0 + 260.0 * k), 10.0 + sin(a) * 30.0 * k) * Vector2(sc, sc)
		draw_circle(p, (20.0 + 40.0 * k) * sc, Color(0.92, 0.86, 0.76, 0.6 * (1.0 - k)))


func _over() -> void:
	var c := pos + Vector2(0, -230.0 * sc)
	match kind:
		"spin":
			var sp := Finish.spin_speed(u)
			# ghost afterimages along the path, fading
			for i in range(_trail.size() - 1, 0, -2):
				var a := 0.22 * sp * (1.0 - float(i) / _trail.size())
				var g: Vector2 = _trail[i]
				draw_colored_polygon(Vec.ellipse(g, Vector2(120.0 * sc, 240.0 * sc)), Color(cloth, a))
			# swirl lines round the body
			var ang := Finish.spin_angle(u)
			for k in 3:
				var a0 := -ang + k * TAU / 3.0
				draw_arc(c, 200.0 * sc, a0, a0 + 1.4, 16, Color(1, 1, 1, 0.7 * sp), 6.0 * sc, true)
				draw_arc(c + Vector2(0, -140 * sc), 140.0 * sc, -a0, -a0 + 1.1, 12, Color(1, 1, 1, 0.5 * sp), 4.0 * sc, true)
		"ice": _ice(c)
		"zap":
			if u < 0.62:
				for k in 3:
					var top := Vector2(c.x + (k - 1) * 260.0, -40.0)
					ElementFx.draw_bolt(self, ElementFx.bolt(top, head + Vector2((k - 1) * 40.0, -60.0), 60.0, time, k * 3.0, 9), 7.0, 0.6 + 0.4 * sin(time * 40.0 + k))
				if fposmod(time * 6.0, 1.0) < 0.3: draw_rect(Rect2(0, 0, 1920, 1080), Color(1, 1, 0.8, 0.12))
			else:
				_smoke(head + Vector2(0, -80 * sc), clampf((u - 0.62) / 0.38, 0.0, 1.0))
		"launch":
			if u > 0.12 and u < 0.45:
				for k in 7:
					var x := pos.x + (k - 3) * 70.0 * sc
					var y0 := c.y + 200.0 + fposmod(time * 1600.0 + k * 90.0, 500.0)
					draw_line(Vector2(x, y0), Vector2(x, y0 + 120.0), Color(1, 1, 1, 0.5), 5.0, true)
			if u > 0.45 and u < 0.62:
				# the twinkle: a little star in the sky where he flew out
				var k2 := (u - 0.45) / 0.17
				var r := maxf(3.0, 50.0 * sin(PI * k2))
				var star := Fx.star(Vector2(pos.x, 90), r, r * 0.3, 4, time * 4.0)
				draw_colored_polygon(star, Color(1, 1, 0.85))
				draw_circle(Vector2(pos.x, 90), r * 0.35, Color.WHITE)
		"flatten":
			if u > 0.06 and u < 0.82: _stars(pos + Vector2(0, -150.0 * sc * (0.3 if u < 0.55 else 1.0)), 110.0 * sc)
		"wall":
			if u > 0.34 and u < 0.48:
				var k3 := (u - 0.34) / 0.14
				var star2 := Fx.star(c, 260.0 * sc * (0.5 + k3), 120.0 * sc * (0.5 + k3), 10, 0.3)
				draw_colored_polygon(star2, Color(1, 0.95, 0.6, 0.7 * (1.0 - k3)))
			if u > 0.45 and u < 0.84: _stars(head + Vector2(0, -60), 90.0 * sc)
		"blast": _blast(c)


func _ice(c: Vector2) -> void:
	var a := clampf(u / 0.06, 0.0, 1.0)
	if u < 0.82:
		# the block: an uneven slab round the body, turning with it
		var hw := 190.0 * sc
		var top := -580.0 * sc
		var raw := [Vector2(-hw, top + 20), Vector2(-hw * 0.3, top), Vector2(hw, top + 30), Vector2(hw * 1.05, 0), Vector2(hw * 0.2, 40 * sc), Vector2(-hw * 0.95, 30 * sc)]
		var poly := PackedVector2Array()
		for p in raw: poly.append(pos + (p as Vector2).rotated(rot))
		draw_colored_polygon(poly, Color(ElementFx.ICE, 0.42 * a))
		Vec.outline(self, poly, Color(ElementFx.ICE_RIM, 0.85 * a), 5.0)
		# highlights
		for k in 3:
			var p0 := pos + Vector2(-hw * 0.7 + k * 40.0, top + 70.0).rotated(rot)
			draw_line(p0, p0 + Vector2(60, 160).rotated(rot) * sc, Color(1, 1, 1, 0.6 * a), 8.0 * sc, true)
		# cracks spread before it breaks
		var ck := clampf((u - 0.66) / 0.16, 0.0, 1.0)
		if ck > 0.0:
			for k in 4:
				var start := pos + Vector2(0, -300.0 * sc).rotated(rot)
				var dir := Vector2(cos(k * 1.7 + 0.4), sin(k * 1.7 + 0.4))
				var pts := ElementFx.bolt(start, start + dir * 260.0 * sc * ck, 26.0 * sc, 0.0, k, 5)
				draw_polyline(pts, Color(1, 1, 1, 0.9), 4.0, true)
	else:
		# shatter: the pieces fly out and fall
		var k4 := (u - 0.82) / 0.18
		for sh in _shards:
			var d: Vector2 = sh[0]
			var p2 := c + d * 520.0 * sc * k4 + Vector2(0, 900.0 * k4 * k4)
			ElementFx.crystal(self, p2, Vector2.from_angle(float(sh[1]) * k4 + d.angle()), float(sh[2]) * 2.2, float(sh[2]) * 0.5, 1.0 - k4)
		draw_circle(c, 300.0 * sc * (0.3 + k4), Color(1, 1, 1, 0.5 * (1.0 - k4)))


func _blast(c: Vector2) -> void:
	if u < 0.3:
		var k := u / 0.3
		# the fireball behind and round him, then a shock ring
		Flame.draw(self, c, 260.0 * sc * (0.4 + k), time, 1.0 - k, 2.0, Vector2.UP)
		draw_arc(c, 500.0 * sc * k, 0, TAU, 48, Color(1, 0.8, 0.4, 0.8 * (1.0 - k)), 14.0 * (1.0 - k) + 2.0, true)
	if u > 0.05 and u < 0.95: _smoke(head + Vector2(0, -70 * sc), clampf((u - 0.05) / 0.9, 0.0, 1.0))
	# the cough: one round smoke ring out of his mouth
	if u > 0.62 and u < 0.8:
		var k2 := (u - 0.62) / 0.18
		draw_arc(head + Vector2(30, 40 - 160.0 * k2) * Vector2(1, sc), (16.0 + 30.0 * k2) * sc, 0, TAU, 24, Color(0.25, 0.25, 0.25, 0.8 * (1.0 - k2)), 9.0 * sc, true)


## Rising smoke puffs.
func _smoke(at: Vector2, k: float) -> void:
	for i in 6:
		var v := fposmod(time * 0.9 + i / 6.0, 1.0)
		var p := at + Vector2(sin(i * 2.3 + time * 2.0) * 30.0, -v * 220.0) * Vector2(1.0, sc)
		draw_circle(p, (18.0 + 40.0 * v) * sc, Color(0.3, 0.3, 0.32, 0.45 * (1.0 - v) * (1.0 - k * 0.5)))


## Little stars circling a dazed head.
func _stars(at: Vector2, r: float) -> void:
	for i in 4:
		var a := time * 5.0 + i * TAU / 4.0
		var p := at + Vector2(cos(a) * r, sin(a) * r * 0.3)
		draw_colored_polygon(Fx.star(p, 18.0, 8.0, 5, a), Color("#ffe14a"))
