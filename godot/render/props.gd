class_name Props
extends Node2D
## Thrown objects (data: src/data/throws.js). Draws the object in flight from the opponent's hand
## to the player's face, growing as it comes at the camera, then either bursting on a hit or
## flying past on a dodge. shape() draws each object, ink outline and flat colours like the boxers.

const INK := Color(0.05, 0.02, 0.06)
const TARGET := Vector2(960, 690)   # the player's face, seen from behind

var flight = null      # {prop, from, u, lob, side}: the object on its way (null when none)
var after: Array = []  # objects past their arrival: {prop, pos, vel, scale, rot, t, hit}
var time := 0.0


## The flying object this frame (u 0..1 from release to arrival); null clears it.
func set_flight(prop: String, from: Vector2, u: float, lob: bool, side: float) -> void:
	if flight == null or flight.prop != prop or u < float(flight.u):
		flight = {"prop": prop, "from": from, "u": u, "lob": lob, "side": side}
	flight.u = u


## The object reached the player: hit (bursts on the face) or missed (flies on past).
func arrive(hit: bool) -> void:
	if flight == null: return
	var p := _at(1.0)
	var vel := Vector2(-float(flight.side) * 260.0, 900.0) if not hit else Vector2.ZERO
	after.append({"prop": flight.prop, "pos": p, "vel": vel, "scale": _scale(1.0), "rot": time * 9.0, "t": 0.0, "hit": hit})
	flight = null


func clear() -> void:
	flight = null


func _at(u: float) -> Vector2:
	var from: Vector2 = flight.from
	var p := from.lerp(TARGET, u)
	p.y -= sin(u * PI) * (300.0 if flight.lob else 70.0)
	return p


func _scale(u: float) -> float:
	return lerpf(1.0, 3.2, pow(u, 1.6))


func _process(dt: float) -> void:
	time += dt
	for a in after:
		a.t += dt
		a.pos += a.vel * dt
		a.scale += dt * (6.0 if a.hit else 3.0)
	after = after.filter(func(a): return a.t < (0.35 if a.hit else 0.5))
	queue_redraw()


func _draw() -> void:
	if flight != null:
		var u: float = flight.u
		var p := _at(u)
		var s := _scale(u)
		# a shadow racing over the canvas tells where it will land
		draw_set_transform(Vector2(lerpf(float(flight.from.x), TARGET.x, u), lerpf(760.0, 960.0, u)), 0.0, Vector2(s, s * 0.35))
		draw_circle(Vector2.ZERO, 26, Color(0, 0, 0, 0.18 + 0.2 * u))
		# speed lines behind it
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var back := _at(maxf(0.0, u - 0.12))
		for k in 3:
			var off := Vector2(0, (k - 1) * 14.0 * s)
			draw_line(back + off, p + off * 0.5, Color(1, 1, 1, 0.35), 3.0)
		draw_set_transform(p, 0.0, Vector2(s, s))
		draw_circle(Vector2.ZERO, 44, Color(1, 1, 0.85, 0.28))
		draw_circle(Vector2.ZERO, 36, Color(1, 1, 0.9, 0.35))
		draw_set_transform(p, time * 9.0 * (0.4 if flight.prop in ["brick", "log", "sponge", "boot"] else 1.0), Vector2(s, s))
		shape(self, String(flight.prop), time)
	for a in after:
		var k: float = a.t / (0.35 if a.hit else 0.5)
		if a.hit:
			# burst: a star of ink and the object flattened on the "lens"
			draw_set_transform(a.pos, 0.0, Vector2.ONE * a.scale)
			draw_colored_polygon(Fx.star(Vector2.ZERO, 46, 18, 9, 0.3), Color(1, 0.95, 0.7, 0.9 * (1.0 - k)))
			draw_set_transform(a.pos, a.rot, Vector2(a.scale * 1.2, a.scale * 0.8))
			modulate.a = 1.0
			shape(self, String(a.prop), time, 1.0 - k)
		else:
			draw_set_transform(a.pos, a.rot + a.t * 12.0, Vector2.ONE * a.scale)
			shape(self, String(a.prop), time, 1.0 - k)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _blob(ci: CanvasItem, pts: PackedVector2Array, col: Color, a: float, w := 4.0) -> void:
	ci.draw_colored_polygon(pts, Color(col, a))
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, Color(INK, a), w, true)


static func _disc(ci: CanvasItem, c: Vector2, r: float, col: Color, a: float, w := 4.0) -> void:
	ci.draw_circle(c, r + w * 0.5, Color(INK, a))
	ci.draw_circle(c, r - w * 0.5, Color(col, a))


static func _ellipse(c: Vector2, rx: float, ry: float, n := 20, a0 := 0.0, a1 := TAU) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func _rect(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## Draws an object centred on the origin, about 60 px across. a: opacity.
static func shape(ci: CanvasItem, prop: String, t: float, a := 1.0) -> void:
	match prop:
		"note":
			_disc(ci, Vector2(-8, 14), 13, Color("#18121c"), a)
			ci.draw_line(Vector2(4, 12), Vector2(4, -26), Color(INK, a), 6)
			_blob(ci, PackedVector2Array([Vector2(4, -28), Vector2(22, -16), Vector2(20, -8), Vector2(4, -18)]), Color("#18121c"), a, 2)
		"snowball":
			_disc(ci, Vector2.ZERO, 26, Color("#f4f8ff"), a)
			ci.draw_circle(Vector2(8, 8), 9, Color(0.75, 0.85, 1.0, 0.8 * a))
			ci.draw_circle(Vector2(-9, -10), 5, Color(1, 1, 1, a))
		"croissant":
			for i in 5:
				var ang := lerpf(-2.3, -0.84, i / 4.0)
				var c := Vector2(cos(ang), sin(ang) + 0.9) * 24.0
				_blob(ci, _ellipse(c, 13 - absf(i - 2) * 2.5, 11 - absf(i - 2) * 2.0, 14), Color("#e9a24a"), a, 3)
		"castanet":
			_blob(ci, _ellipse(Vector2(0, 0), 24, 20, 18), Color("#6b3a1e"), a)
			ci.draw_line(Vector2(-22, 0), Vector2(22, 0), Color(INK, a), 3)
			ci.draw_arc(Vector2(0, -22), 8, PI, TAU, 10, Color("#d43a2a", a), 3)
		"bulb":
			_disc(ci, Vector2(0, -6), 22, Color("#fff3a0"), a)
			_blob(ci, _rect(Rect2(-10, 14, 20, 16)), Color("#a8adb6"), a, 3)
			ci.draw_line(Vector2(-6, -6), Vector2(6, -6), Color("#d08a1a", a), 3)
		"compact":
			_disc(ci, Vector2.ZERO, 26, Color("#ff8fc4"), a)
			_disc(ci, Vector2.ZERO, 16, Color("#dff2ff"), a, 3)
			ci.draw_line(Vector2(-8, -6), Vector2(2, -12), Color(1, 1, 1, a), 3)
		"horseshoe":
			ci.draw_arc(Vector2.ZERO, 20, PI * 0.15, PI * 1.85, 24, Color(INK, a), 16)
			ci.draw_arc(Vector2.ZERO, 20, PI * 0.15, PI * 1.85, 24, Color("#a9b2bd", a), 10)
			for k in 4: ci.draw_circle(Vector2(20, 0).rotated(PI * 0.4 + k * 0.42 * PI), 2.5, Color(INK, a))
		"rose":
			ci.draw_line(Vector2(0, 8), Vector2(0, 34), Color("#2f7a2f", a), 5)
			_disc(ci, Vector2(0, -4), 16, Color("#d4203a"), a)
			ci.draw_arc(Vector2(0, -4), 8, 0, PI * 1.5, 12, Color("#8a0f22", a), 3)
		"icecube":
			_blob(ci, _rect(Rect2(-22, -22, 44, 44)), Color("#bfe8ff"), a)
			ci.draw_line(Vector2(-14, -14), Vector2(-4, -14), Color(1, 1, 1, a), 4)
		"stamp":
			_blob(ci, _rect(Rect2(-6, -30, 12, 24)), Color("#8a5a32"), a, 3)
			_disc(ci, Vector2(0, -32), 9, Color("#8a5a32"), a, 3)
			_blob(ci, _rect(Rect2(-22, -6, 44, 16)), Color("#3a2a20"), a, 3)
			_blob(ci, _rect(Rect2(-22, 10, 44, 8)), Color("#c8202a"), a, 3)
		"feather":
			_blob(ci, PackedVector2Array([Vector2(0, -34), Vector2(12, -10), Vector2(8, 20), Vector2(0, 30), Vector2(-8, 20), Vector2(-12, -10)]), Color("#f2ead8"), a)
			ci.draw_line(Vector2(0, -30), Vector2(0, 32), Color("#8a5a32", a), 3)
		"fan":
			var pts := PackedVector2Array([Vector2(0, 18)])
			pts.append_array(_ellipse(Vector2(0, 18), 34, 34, 12, PI * 1.1, PI * 1.9))
			_blob(ci, pts, Color("#d4304a"), a)
			for k in 5: ci.draw_line(Vector2(0, 18), Vector2(0, 18) + Vector2(34, 0).rotated(PI * 1.1 + k * PI * 0.2), Color(INK, a), 2)
		"bolt":
			var hex := PackedVector2Array()
			for k in 6: hex.append(Vector2(24, 0).rotated(k * TAU / 6.0))
			_blob(ci, hex, Color("#9aa4b0"), a)
			_disc(ci, Vector2.ZERO, 9, Color("#2a2a30"), a, 3)
		"bat":
			_blob(ci, PackedVector2Array([Vector2(0, -8), Vector2(12, -14), Vector2(34, -18), Vector2(26, -2), Vector2(30, 10), Vector2(14, 4), Vector2(0, 14),
				Vector2(-14, 4), Vector2(-30, 10), Vector2(-26, -2), Vector2(-34, -18), Vector2(-12, -14)]), Color("#2a2030"), a, 3)
			ci.draw_circle(Vector2(-4, -4), 2, Color(1, 0.3, 0.3, a))
			ci.draw_circle(Vector2(4, -4), 2, Color(1, 0.3, 0.3, a))
		"gem":
			_blob(ci, PackedVector2Array([Vector2(0, -26), Vector2(22, -8), Vector2(0, 28), Vector2(-22, -8)]), Color("#e0203f"), a)
			ci.draw_line(Vector2(-22, -8), Vector2(22, -8), Color(INK, a), 2)
			ci.draw_line(Vector2(-6, -18), Vector2(-12, -10), Color(1, 1, 1, a), 3)
		"mic":
			_blob(ci, _rect(Rect2(-7, 4, 14, 30)), Color("#1a1a20"), a, 3)
			_disc(ci, Vector2(0, -10), 17, Color("#c0c6cf"), a)
			for k in 3: ci.draw_line(Vector2(-12, -16 + k * 6), Vector2(12, -16 + k * 6), Color(INK, 0.5 * a), 2)
		"brick":
			_blob(ci, _rect(Rect2(-30, -16, 60, 32)), Color("#b5482e"), a)
			ci.draw_line(Vector2(-30, 0), Vector2(30, 0), Color("#e8d4b8", a), 3)
			ci.draw_line(Vector2(0, -16), Vector2(0, 0), Color("#e8d4b8", a), 3)
		"log":
			_blob(ci, _rect(Rect2(-30, -14, 52, 28)), Color("#7a4a24"), a)
			_blob(ci, _ellipse(Vector2(22, 0), 10, 14, 14), Color("#d9a866"), a, 3)
			ci.draw_arc(Vector2(22, 0), 5, 0, TAU, 10, Color(INK, 0.6 * a), 2)
		"floppy":
			_blob(ci, _rect(Rect2(-24, -24, 48, 48)), Color("#24346a"), a)
			_blob(ci, _rect(Rect2(-12, -24, 22, 14)), Color("#c8ced8"), a, 2)
			_blob(ci, _rect(Rect2(-16, 6, 32, 18)), Color("#f4f1e8"), a, 2)
		"coin":
			_disc(ci, Vector2.ZERO, 24, Color("#ffcf3a"), a)
			ci.draw_arc(Vector2.ZERO, 15, 0, TAU, 20, Color("#b87a10", a), 3)
			ci.draw_line(Vector2(-12, -12), Vector2(-4, -18), Color(1, 1, 1, a), 3)
		"yarn":
			_disc(ci, Vector2.ZERO, 24, Color("#c86ad8"), a)
			for k in 3: ci.draw_arc(Vector2(-4 + k * 4, 0), 16 - k * 4, -1.2, 1.6, 10, Color("#8a3a9a", a), 2)
			ci.draw_line(Vector2(20, 12), Vector2(36 + sin(t * 9.0) * 6.0, 24), Color("#c86ad8", a), 3)
		"glowstick":
			var r := Rect2(-30, -7, 60, 14)
			ci.draw_rect(r.grow(8), Color(1, 0.2, 0.7, 0.25 * a))
			_blob(ci, _rect(r), Color("#ff4fb0"), a, 3)
			ci.draw_line(Vector2(-24, -2), Vector2(24, -2), Color(1, 0.85, 0.95, a), 3)
		"sponge":
			_blob(ci, _rect(Rect2(-28, -18, 56, 36)), Color("#ffd84a"), a)
			for q in [Vector2(-14, -6), Vector2(4, 6), Vector2(14, -8), Vector2(-4, 10)]: ci.draw_circle(q, 4, Color("#c8a020", a))
		"candy":
			for sd in [-1.0, 1.0]: _blob(ci, PackedVector2Array([Vector2(sd * 18, 0), Vector2(sd * 36, -14), Vector2(sd * 36, 14)]), Color("#ff9ad0"), a, 3)
			_disc(ci, Vector2.ZERO, 20, Color("#ff4f9a"), a)
			ci.draw_arc(Vector2.ZERO, 11, 0.0, 4.5, 12, Color(1, 1, 1, a), 4)
		"wheel":
			_disc(ci, Vector2.ZERO, 24, Color("#ffd23a"), a)
			_disc(ci, Vector2.ZERO, 10, Color("#8a8f99"), a, 3)
			for k in 4: ci.draw_line(Vector2.from_angle(k * TAU / 4.0) * 10, Vector2.from_angle(k * TAU / 4.0) * 20, Color(INK, a), 3)
		"boot":
			_blob(ci, PackedVector2Array([Vector2(-14, -34), Vector2(12, -34), Vector2(12, 4), Vector2(34, 12), Vector2(34, 26), Vector2(-16, 26)]), Color("#6a4424"), a)
			ci.draw_line(Vector2(-18, 22), Vector2(34, 22), Color(0.15, 0.12, 0.1, a), 6)
			for k in 3: ci.draw_line(Vector2(-8, -24 + k * 10), Vector2(8, -20 + k * 10), Color(0.95, 0.9, 0.8, a), 2)
		"bone":
			for sd in [-1.0, 1.0]:
				_disc(ci, Vector2(sd * 30, -8), 10, Color("#f4efe0"), a, 3)
				_disc(ci, Vector2(sd * 30, 8), 10, Color("#f4efe0"), a, 3)
			_blob(ci, _rect(Rect2(-30, -7, 60, 14)), Color("#f4efe0"), a, 3)
		"pie":
			_blob(ci, PackedVector2Array([Vector2(-32, 4), Vector2(32, 4), Vector2(26, 20), Vector2(-26, 20)]), Color("#c88a4a"), a, 3)
			_blob(ci, _ellipse(Vector2(0, 0), 32, 12), Color("#fffaf0"), a, 3)
			for k in 4: _disc(ci, Vector2(-18 + k * 12, -10 - (k % 2) * 6), 8, Color("#fffaf0"), a, 2.5)
			_disc(ci, Vector2(0, -20), 6, Color("#e0262f"), a, 2.5)
		"card":
			# a spinning playing card (squashed as it turns)
			var tf := Transform2D(sin(t * 14.0) * 0.6, Vector2(absf(cos(t * 9.0)) * 0.8 + 0.2, 1.0), 0.0, Vector2.ZERO)
			_blob(ci, tf * _rect(Rect2(-18, -26, 36, 52)), Color("#f7f3ea"), a, 3)
			_blob(ci, tf * _ellipse(Vector2.ZERO, 8, 8), Color("#e0262f"), a, 2)
		"invisible":
			# nothing to see… only a dotted outline and a shimmer
			for k in 16:
				var u := k * TAU / 16.0 + t * 2.0
				ci.draw_circle(Vector2(cos(u) * 26, sin(u) * 20), 2.5, Color(1, 1, 1, 0.55 * a), true, -1.0, true)
			ci.draw_arc(Vector2.ZERO, 14, t * 6.0, t * 6.0 + 1.5, 8, Color(0.8, 0.95, 1.0, 0.5 * a), 2.5, true)
		"pepper":
			_blob(ci, PackedVector2Array([Vector2(-30, -10), Vector2(-10, 10), Vector2(20, 18), Vector2(34, 8), Vector2(18, 2), Vector2(-4, -12)]), Color("#e0262f"), a, 3)
			_blob(ci, PackedVector2Array([Vector2(-34, -16), Vector2(-24, -24), Vector2(-20, -12)]), Color("#3d9a3a"), a, 2.5)
		"ghostlet":
			var g := PackedVector2Array()
			for k in 13: g.append(Vector2(cos(PI + k * PI / 12.0) * 22, -6 + sin(PI + k * PI / 12.0) * 24))
			for k in 5: g.append(Vector2(22 - k * 11, 22 + (k % 2) * -8 + sin(t * 10.0 + k) * 3))
			_blob(ci, g, Color("#f4f8ff"), a, 3)
			for sd in [-1.0, 1.0]: ci.draw_circle(Vector2(sd * 8, -6), 4, Color(INK, a), true, -1.0, true)
			ci.draw_circle(Vector2(0, 6), 4, Color(INK, a), true, -1.0, true)
		"scarab":
			_blob(ci, _ellipse(Vector2(0, 2), 18, 22), Color("#2a8a7a"), a, 3)
			ci.draw_line(Vector2(0, -16), Vector2(0, 22), Color(INK, a), 3)
			_disc(ci, Vector2(0, -22), 8, Color("#1e5a50"), a, 2.5)
			for sd in [-1.0, 1.0]:
				for k in 3: ci.draw_line(Vector2(sd * 16, -6 + k * 10), Vector2(sd * 28, -10 + k * 12 + sin(t * 20.0 + k) * 3), Color(INK, a), 3)
		"tomato":
			_disc(ci, Vector2.ZERO, 24, Color("#e0262f"), a)
			ci.draw_circle(Vector2(-8, -8), 6, Color(1, 1, 1, 0.6 * a))
			_blob(ci, PackedVector2Array([Vector2(-12, -22), Vector2(0, -16), Vector2(12, -22), Vector2(4, -26), Vector2(0, -34), Vector2(-4, -26)]), Color("#3d9a3a"), a, 2.5)
		"oilcan":
			_blob(ci, _rect(Rect2(-18, -14, 36, 30)), Color("#c8a040"), a, 3)
			_blob(ci, PackedVector2Array([Vector2(-6, -14), Vector2(6, -14), Vector2(2, -40), Vector2(-2, -40)]), Color("#8a8f99"), a, 2.5)
			ci.draw_arc(Vector2(18, 0), 10, -1.4, 1.4, 10, Color(INK, a), 4)
		"crepe":
			# a flipping pancake (squashed as it turns over)
			var tf := Transform2D(t * 8.0, Vector2(1.0, 0.45 + 0.4 * absf(sin(t * 7.0))), 0.0, Vector2.ZERO)
			_blob(ci, tf * _ellipse(Vector2.ZERO, 28, 28), Color("#f2c87a"), a, 3)
			for q in [Vector2(-10, -6), Vector2(8, 8), Vector2(12, -10)]: ci.draw_circle(tf * q, 4, Color(0.7, 0.45, 0.2, a))
		"pacifier":
			_blob(ci, _ellipse(Vector2(0, 0), 22, 12), Color("#8ad0ff"), a, 3)
			_disc(ci, Vector2(0, -10), 8, Color("#fff0c8"), a, 2.5)
			ci.draw_arc(Vector2(0, 16), 11, 0, TAU, 20, Color(INK, a), 6, true)
			ci.draw_arc(Vector2(0, 16), 11, 0, TAU, 20, Color("#ff9ad0", a), 3.5, true)
		"sock":
			_blob(ci, PackedVector2Array([Vector2(-10, -30), Vector2(10, -30), Vector2(10, 8), Vector2(30, 14), Vector2(28, 28), Vector2(-4, 26), Vector2(-10, 12)]), Color("#e8e4d8"), a, 3)
			ci.draw_rect(Rect2(-10, -24, 20, 6), Color("#e0262f", a))
			for k in 3: ci.draw_arc(Vector2(-14 + k * 14, -40 - k * 4), 6, PI, TAU, 8, Color(0.5, 0.8, 0.3, 0.7 * a), 3)
		"slipper":
			_blob(ci, _ellipse(Vector2.ZERO, 34, 15), Color("#e05a8a"), a, 3)
			_blob(ci, PackedVector2Array([Vector2(-6, -14), Vector2(28, -12), Vector2(30, 6), Vector2(-4, 4)]), Color("#ff9ad0"), a, 3)
			_disc(ci, Vector2(12, -14), 8, Color("#fff4fa"), a, 2.5)
		"fish":
			var wag := sin(t * 18.0) * 8.0
			_blob(ci, _ellipse(Vector2.ZERO, 28, 14), Color("#5aa8d8"), a, 3)
			_blob(ci, PackedVector2Array([Vector2(24, 0), Vector2(42, -14 + wag), Vector2(42, 14 + wag)]), Color("#5aa8d8"), a, 3)
			ci.draw_circle(Vector2(-16, -3), 3.5, Color(INK, a))
		"starfish":
			var st := PackedVector2Array()
			for k in 10: st.append(Vector2.from_angle(k * PI / 5.0 - PI / 2 + t * 3.0) * (28.0 if k % 2 == 0 else 12.0))
			_blob(ci, st, Color("#ff8a5a"), a, 3)
		"snowflake":
			for k in 6:
				var d := Vector2.from_angle(k * TAU / 6.0 + t * 2.0)
				ci.draw_line(Vector2.ZERO, d * 28, Color(INK, a), 8)
				ci.draw_line(Vector2.ZERO, d * 28, Color(0.9, 0.97, 1.0, a), 4)
				ci.draw_line(d * 16, d * 16 + d.rotated(0.8) * 10, Color(0.9, 0.97, 1.0, a), 3)
				ci.draw_line(d * 16, d * 16 + d.rotated(-0.8) * 10, Color(0.9, 0.97, 1.0, a), 3)
		"asteroid":
			var ast := PackedVector2Array()
			for k in 9: ast.append(Vector2.from_angle(k * TAU / 9.0 + t * 2.0) * (22.0 + (k * 7 % 5) * 2.0))
			_blob(ci, ast, Color("#8a7a6a"), a, 3)
			for q in [Vector2(-6, -4), Vector2(8, 6)]: ci.draw_circle(q, 5, Color(0.4, 0.34, 0.3, a))
			for k in 3: ci.draw_line(Vector2(20 + k * 4, -10 + k * 10), Vector2(44 + k * 6, -16 + k * 10), Color(1, 0.7, 0.3, 0.7 * a), 3)
		"flask":
			_blob(ci, PackedVector2Array([Vector2(-6, -30), Vector2(6, -30), Vector2(6, -10), Vector2(22, 20), Vector2(-22, 20), Vector2(-6, -10)]), Color("#e8f4ff"), a, 3)
			_blob(ci, PackedVector2Array([Vector2(-14, 4), Vector2(14, 4), Vector2(22, 20), Vector2(-22, 20)]), Color("#39e639"), a, 2)
			for k in 3: ci.draw_circle(Vector2(-6 + k * 6, -36 - fmod(t * 60.0 + k * 10.0, 30.0)), 4, Color(0.6, 1.0, 0.6, 0.7 * a))
		"vinyl":
			_disc(ci, Vector2.ZERO, 28, Color("#1a1a20"), a)
			ci.draw_arc(Vector2.ZERO, 18, t * 8.0, t * 8.0 + 1.2, 8, Color(1, 1, 1, 0.35 * a), 2)
			_disc(ci, Vector2.ZERO, 9, Color("#ff3af0"), a, 2)
		"bee":
			for sd in [-1.0, 1.0]: _blob(ci, _ellipse(Vector2(sd * 8, -16), 10, 14), Color(0.85, 0.95, 1.0, 0.8), a, 2)
			_blob(ci, _ellipse(Vector2.ZERO, 22, 15), Color("#ffd23a"), a, 3)
			for k in 2: ci.draw_rect(Rect2(-6 + k * 12, -14, 6, 28), Color(INK, a))
			ci.draw_circle(Vector2(-16, -3), 3, Color(INK, a))
		"honeypot":
			_blob(ci, PackedVector2Array([Vector2(-22, -14), Vector2(22, -14), Vector2(26, 10), Vector2(18, 26), Vector2(-18, 26), Vector2(-26, 10)]), Color("#e8a83a"), a, 3)
			_blob(ci, _rect(Rect2(-18, -24, 36, 10)), Color("#c8742a"), a, 3)
			_blob(ci, PackedVector2Array([Vector2(-14, -14), Vector2(-4, -14), Vector2(-6, 0), Vector2(-12, 2)]), Color("#ffd23a"), a, 2)
		"redcard":
			var tf := Transform2D(sin(t * 10.0) * 0.3, Vector2(absf(cos(t * 7.0)) * 0.6 + 0.4, 1.0), 0.0, Vector2.ZERO)
			_blob(ci, tf * _rect(Rect2(-16, -24, 32, 48)), Color("#e0262f"), a, 3)
		_:
			_disc(ci, Vector2.ZERO, 22, Color("#ffffff"), a)
