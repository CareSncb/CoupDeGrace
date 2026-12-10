class_name ElementFx
extends RefCounted
## The elements of the lit arrow (tuning.elements) and the statuses they leave, drawn in the same
## inked manga style as Flame: ice (crystals, mist, a frozen crust with icicles), lightning (arcs
## that crackle and jump), and the final boss's arm lock (a striped referee cuff). All procedural.

const ICE := Color("#bff4ff")
const ICE_DEEP := Color("#4fb8e8")
const ICE_RIM := Color("#0d3550")
const ZAP := Color("#fff35a")
const ZAP_CORE := Color("#ffffff")
const ZAP_RIM := Color("#5a4300")


## A jagged lightning line from a to b: n segments, displaced sideways by up to amp, re-rolled
## every few frames (t) so it crackles.
static func bolt(a: Vector2, b: Vector2, amp: float, t: float, seed: float, n := 7) -> PackedVector2Array:
	var pts := PackedVector2Array([a])
	var d := b - a
	var side := Vector2(-d.y, d.x).normalized()
	var tick := floorf(t * 24.0)
	for i in range(1, n):
		var u := float(i) / n
		var r := sin((tick + seed) * 12.9898 + i * 78.233) * 43758.5453
		r = (r - floorf(r)) * 2.0 - 1.0
		pts.append(a + d * u + side * r * amp * sin(PI * u))
	pts.append(b)
	return pts


## A bolt drawn in three passes: dark rim, yellow body, white core.
static func draw_bolt(ci: CanvasItem, pts: PackedVector2Array, w: float, alpha := 1.0) -> void:
	if pts.size() < 2: return
	ci.draw_polyline(pts, Color(ZAP_RIM, 0.8 * alpha), w * 2.2, true)
	ci.draw_polyline(pts, Color(ZAP, alpha), w * 1.3, true)
	ci.draw_polyline(pts, Color(ZAP_CORE, alpha), w * 0.5, true)


## One ice crystal: a long diamond pointing along dir.
static func crystal(ci: CanvasItem, c: Vector2, dir: Vector2, length: float, width: float, alpha := 1.0) -> void:
	var s := Vector2(-dir.y, dir.x) * width
	var poly := PackedVector2Array([c - dir * length * 0.2, c + s, c + dir * length, c - s])
	ci.draw_colored_polygon(poly, Color(ICE, 0.85 * alpha))
	ci.draw_colored_polygon(PackedVector2Array([c - dir * length * 0.1, c + s * 0.4, c + dir * length * 0.8]), Color(1, 1, 1, 0.75 * alpha))
	Vec.outline(ci, poly, Color(ICE_RIM, 0.9 * alpha), 2.5)


## Lit gloves of ice: a crown of crystals behind, cold mist and glints in front.
static func ice_glove(ci: CanvasItem, c: Vector2, r: float, t: float, amount: float, side: float, front: bool) -> void:
	if amount <= 0.01: return
	if not front:
		for i in 9:
			var a := -PI / 2.0 + (i - 4) * 0.36 + sin(t * 2.0 + i) * 0.05
			var d := Vector2(cos(a), sin(a))
			var ln := r * (0.75 + 0.35 * sin(i * 2.7 + side)) * amount
			crystal(ci, c + d * r * 0.7, d, ln, r * 0.16, amount)
		ci.draw_circle(c, r * 1.15, Color(ICE, 0.18 * amount))
	else:
		# drifting mist and glints
		for i in 6:
			var k := fposmod(t * 0.6 + i / 6.0, 1.0)
			var p := c + Vector2(sin(i * 3.1 + t) * r * 0.7, r * 0.4 - k * r * 1.6)
			ci.draw_circle(p, r * (0.18 + 0.2 * k), Color(1, 1, 1, 0.35 * (1.0 - k) * amount))
		for i in 3:
			var g := fposmod(t * 1.3 + i * 0.37, 1.0)
			if g < 0.25:
				var p2 := c + Vector2(cos(i * 2.1) * r * 0.6, sin(i * 2.1) * r * 0.6)
				var s2 := r * 0.3 * sin(g / 0.25 * PI)
				ci.draw_line(p2 - Vector2(s2, 0), p2 + Vector2(s2, 0), Color(1, 1, 1, amount), 3.0)
				ci.draw_line(p2 - Vector2(0, s2), p2 + Vector2(0, s2), Color(1, 1, 1, amount), 3.0)


## Lit gloves of lightning: a ball of arcs around the glove, a spark that jumps off now and then.
static func zap_glove(ci: CanvasItem, c: Vector2, r: float, t: float, amount: float, side: float, front: bool) -> void:
	if amount <= 0.01: return
	if not front:
		ci.draw_circle(c, r * 1.3, Color(ZAP, 0.16 * amount))
		ci.draw_circle(c, r * 1.05, Color(1, 1, 0.8, 0.12 * amount))
	else:
		for i in 4:
			var a0 := t * 3.0 + i * TAU / 4.0 + side
			var a1 := a0 + 1.3 + sin(t * 5.0 + i) * 0.4
			var p0 := c + Vector2(cos(a0), sin(a0)) * r * 1.05
			var p1 := c + Vector2(cos(a1), sin(a1)) * r * 1.1
			draw_bolt(ci, bolt(p0, p1, r * 0.35, t, i * 7.0 + side, 5), 4.0, amount)
		if fposmod(t * 2.3, 1.0) < 0.3:
			var a2 := floorf(t * 2.3) * 2.4
			var p2 := c + Vector2(cos(a2), sin(a2)) * r
			draw_bolt(ci, bolt(p2, p2 + Vector2(cos(a2), sin(a2)) * r * 1.4, r * 0.4, t, 3.0, 5), 3.0, amount)


## The frozen crust on a body: a blue sheen on the head, frost patches on the shoulders, icicles
## hanging under the gloves and the chin, breath mist.
static func frost_body(ci: CanvasItem, head: Vector2, gl: Vector2, gr: Vector2, amount: float, t: float, back := false) -> void:
	var a := clampf(amount, 0.0, 1.0)
	# a cap of ice on the head
	var cap := Vec.ellipse(head + Vector2(0, -78), Vector2(96, 44))
	ci.draw_colored_polygon(cap, Color(ICE, 0.55 * a))
	Vec.outline(ci, cap, Color(ICE_RIM, 0.6 * a), 3.0)
	ci.draw_colored_polygon(Vec.ellipse(head + Vector2(-30, -92), Vector2(30, 10)), Color(1, 1, 1, 0.7 * a))
	# frost patches on the shoulders
	for sd in [-1.0, 1.0]:
		var sh := head + Vector2(sd * 150, 150)
		var patch := Vec.ellipse(sh, Vector2(70, 34), sd * 0.3)
		ci.draw_colored_polygon(patch, Color(ICE, 0.45 * a))
		Vec.outline(ci, patch, Color(ICE_RIM, 0.45 * a), 2.5)
	# icicles: under the chin and both gloves, growing with the frost
	var spots: Array = [[head + Vector2(0, 70), 3, 34.0]] if not back else []
	spots.append([gl + Vector2(0, 40), 3, 40.0])
	spots.append([gr + Vector2(0, 40), 3, 40.0])
	for sp in spots:
		for i in int(sp[1]):
			var x := (i - (int(sp[1]) - 1) / 2.0) * 22.0
			var ln: float = float(sp[2]) * a * (0.7 + 0.3 * sin(i * 2.3 + 1.0))
			crystal(ci, (sp[0] as Vector2) + Vector2(x, 0), Vector2.DOWN, ln, 7.0, a)
	# breath mist
	if not back:
		var k := fposmod(t * 0.8, 1.0)
		ci.draw_circle(head + Vector2(20 + k * 40, 50 - k * 30), 16.0 + k * 22.0, Color(1, 1, 1, 0.4 * (1.0 - k) * a))


## Electric jolts over a body: arcs from the head to the gloves and round the chest.
static func shock_body(ci: CanvasItem, head: Vector2, gl: Vector2, gr: Vector2, amount: float, t: float) -> void:
	var a := clampf(amount, 0.0, 1.0)
	var chest := head + Vector2(0, 220)
	draw_bolt(ci, bolt(head + Vector2(-60, -40), gl, 40.0, t, 1.0), 4.0, a)
	draw_bolt(ci, bolt(head + Vector2(60, -40), gr, 40.0, t, 2.0), 4.0, a)
	draw_bolt(ci, bolt(chest + Vector2(-140, 0), chest + Vector2(140, 30), 50.0, t, 3.0), 3.5, a)
	draw_bolt(ci, bolt(head + Vector2(0, -110), head + Vector2(0, -220), 30.0, t, 4.0, 4), 3.0, a)
	# hair standing on end: a crown of short sparks
	for i in 5:
		var ang := -PI / 2.0 + (i - 2) * 0.35
		var p := head + Vector2(cos(ang), sin(ang)) * 100.0
		draw_bolt(ci, bolt(p, p + Vector2(cos(ang), sin(ang)) * 40.0, 10.0, t, 5.0 + i, 3), 2.2, a)


## The Referee's arm lock: a black-and-white striped cuff on the wrist with a whistle charm and a
## red lock, shaking while it holds.
static func cuff(ci: CanvasItem, g: Vector2, s: float, amount: float, t: float) -> void:
	var a := clampf(amount, 0.0, 1.0)
	var c := g + Vector2(0, -52 * s)  # on the wrist, above the glove
	var w := 58.0 * s
	var h := 26.0 * s
	var band := PackedVector2Array([c + Vector2(-w, -h), c + Vector2(w, -h), c + Vector2(w, h), c + Vector2(-w, h)])
	ci.draw_colored_polygon(band, Color(0.96, 0.96, 0.96, a))
	for i in 5:
		var x0 := -w + i * w * 2.0 / 5.0
		if i % 2 == 0:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(x0, -h), c + Vector2(x0 + w * 0.4, -h), c + Vector2(x0 + w * 0.4, h), c + Vector2(x0, h)]), Color(0.08, 0.08, 0.1, a))
	Vec.outline(ci, band, Color(0, 0, 0, a), 4.0 * s)
	# the padlock, swinging
	var sw := sin(t * 7.0) * 0.4
	var lp := c + Vector2(0, h) + Vector2(sin(sw), cos(sw)) * 34.0 * s
	ci.draw_arc(lp + Vector2(0, -12 * s), 12.0 * s, PI, TAU, 10, Color(0.2, 0.2, 0.25, a), 4.0 * s)
	var body := PackedVector2Array([lp + Vector2(-16, -10) * s, lp + Vector2(16, -10) * s, lp + Vector2(16, 16) * s, lp + Vector2(-16, 16) * s])
	ci.draw_colored_polygon(body, Color(0.88, 0.15, 0.18, a))
	Vec.outline(ci, body, Color(0, 0, 0, a), 3.0 * s)
	ci.draw_circle(lp + Vector2(0, 3) * s, 4.0 * s, Color(0, 0, 0, a))
