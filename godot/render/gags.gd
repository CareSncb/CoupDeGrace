class_name Gags
extends Node2D
## Draws the wacky incidents (tuning.gags and each opponent's own gag): a prop, a comic-book
## sound word and a little motion, for the time the incident lasts. Lives in the world, under the HUD.
## start(event) begins one; head and waist are updated by the fight scene every frame.

var id := ""
var kind := ""
var t := 0.0          # seconds since the start
var dur := 1.0        # seconds the incident lasts
var head := Vector2(960, 300)   # opponent's head on screen
var waist := Vector2(960, 640)  # opponent's waist on screen
var _font: FontVariation


func _ready() -> void:
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 1.1
	z_index = 5


func start(e: Dictionary) -> void:
	id = String(e.id); kind = String(e.kind)
	t = 0.0; dur = float(e.frames) / 60.0 + 0.4
	visible = true


func _process(dt: float) -> void:
	if id == "": return
	t += dt
	if t > dur:
		id = ""; visible = false
	queue_redraw()


## A comic-book sound word: yellow letters, thick black outline, tilted, popping in.
func sfx(text: String, pos: Vector2, size_px: int, rot := -0.12, col := Color("#ffe14a"), delay := 0.0) -> void:
	var k := clampf((t - delay) * 6.0, 0.0, 1.0)
	if k <= 0.0: return
	var s := (1.0 + 0.35 * (1.0 - k)) * (1.0 + 0.04 * sin(t * 14.0))
	draw_set_transform(pos, rot, Vector2(s, s))
	var w := 900.0
	draw_string_outline(_font, Vector2(-w / 2, size_px * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, 16, Color(0.05, 0.02, 0.08))
	draw_string(_font, Vector2(-w / 2, size_px * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ink(poly: PackedVector2Array, col: Color, line := 5.0) -> void:
	draw_colored_polygon(poly, col)
	var closed := poly.duplicate(); closed.append(poly[0])
	draw_polyline(closed, Color(0.05, 0.02, 0.08), line, true)


func _disc(c: Vector2, r: float, col: Color, line := 5.0) -> void:
	draw_circle(c, r + line * 0.5, Color(0.05, 0.02, 0.08), true, -1.0, true)
	draw_circle(c, r - line * 0.5, col, true, -1.0, true)


func _out() -> float:  # 0 → 1 → 0 envelope so props appear and leave
	return clampf(t * 4.0, 0.0, 1.0) * clampf((dur - t) * 4.0, 0.0, 1.0)


func _draw() -> void:
	if id == "": return
	var e := _out()
	match id:
		"short":
			var c := waist + Vector2(0, 30)
			draw_set_transform(c, -0.06 + sin(t * 3.0) * 0.03, Vector2.ONE * e)
			_ink(PackedVector2Array([Vector2(-190, -46), Vector2(190, -46), Vector2(190, 46), Vector2(-190, 46)]), Color(0.04, 0.03, 0.06))
			draw_string(_font, Vector2(-190, 18), "CENSURÉ", HORIZONTAL_ALIGNMENT_CENTER, 380, 54, Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("CRAAAC !", head + Vector2(250, -40), 76, 0.15)
		"sneeze":
			for i in 14:
				var a := -0.5 + i * 0.08
				var d := 40.0 + fmod(t * 600.0 + i * 37.0, 260.0)
				draw_circle(head + Vector2(30, 40) + Vector2.from_angle(a) * d, 7.0 + (i % 3) * 3.0, Color(0.75, 0.95, 1.0, 0.75 * e), true, -1.0, true)
			sfx("ATCHOUM !", head + Vector2(240, 30), 84, 0.1)
		"phone", "tick", "selfie":
			var p := waist + Vector2(150, -20) if id == "phone" else head + Vector2(170, 40)
			p += Vector2(sin(t * 60.0) * 5.0, 0) if id == "phone" else Vector2.ZERO
			draw_set_transform(p, 0.25, Vector2.ONE * e)
			if id == "tick":
				_disc(Vector2.ZERO, 46, Color("#ffd23a"))
				_disc(Vector2.ZERO, 34, Color("#fff8e6"), 3)
				draw_line(Vector2.ZERO, Vector2.from_angle(t * 6.0) * 26, Color.BLACK, 4, true)
				draw_line(Vector2(0, -46), Vector2(0, -64), Color("#ffd23a"), 8)
			else:
				_ink(PackedVector2Array([Vector2(-30, -55), Vector2(30, -55), Vector2(30, 55), Vector2(-30, 55)]), Color("#24242c"))
				draw_rect(Rect2(-22, -44, 44, 80), Color("#7fd4ff"))
				if id == "selfie" and fmod(t, 0.8) < 0.12:
					draw_circle(Vector2.ZERO, 140, Color(1, 1, 1, 0.8), true, -1.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 3:
				draw_arc(p, 70.0 + i * 22.0, -0.7, 0.7, 12, Color(1, 1, 1, 0.7 * e), 4, true)
			var word := "DRIIIING !" if id == "phone" else ("TIC TAC" if id == "tick" else "CLIC !")
			sfx(word, p + Vector2(160, -110), 64, 0.18)
		"mum":
			var b := Vector2(1560, 300)
			draw_set_transform(b, 0.0, Vector2.ONE * e)
			_ink(PackedVector2Array([Vector2(-190, -70), Vector2(190, -70), Vector2(190, 50), Vector2(-60, 50), Vector2(-120, 110), Vector2(-100, 50), Vector2(-190, 50)]), Color.WHITE)
			draw_string(_font, Vector2(-190, -2), "MON CHÉRI ♥", HORIZONTAL_ALIGNMENT_CENTER, 380, 44, Color("#d0203a"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("...MAMAN ?!", head + Vector2(-240, -60), 60, -0.1, Color("#ffb0c8"))
		"pigeon", "boomerang", "crown":
			_head_prop(e)
		"croissant":
			var k := clampf(t / 0.7, 0.0, 1.0)
			var p := Vector2(1700, 200).lerp(head + Vector2(10, 60), k) + Vector2(0, -sin(k * PI) * 200)
			if k < 1.0:
				_ink(PackedVector2Array([p + Vector2(-50, 10), p + Vector2(-20, -22), p + Vector2(20, -22), p + Vector2(50, 10), p + Vector2(0, 0)]), Color("#e0a050"))
			else:
				sfx("MIAM !", head + Vector2(220, 0), 80, 0.12)
				for i in 8:
					draw_circle(head + Vector2(10 + sin(i * 2.3) * 60, 90 + fmod(t * 200.0 + i * 30.0, 160.0)), 6, Color("#e0a050"), true, -1.0, true)
		"shock":
			for i in 7:
				var a := TAU * i / 7.0 + t * 3.0
				var p0 := waist + Vector2(0, -150) + Vector2.from_angle(a) * 120
				var pts := PackedVector2Array([p0])
				for j in 5: pts.append(pts[-1] + Vector2.from_angle(a + (0.7 if j % 2 else -0.7)) * 40)
				draw_polyline(pts, Color(0.6, 0.95, 1.0, e), 7, true)
			sfx("BZZZZT !", head + Vector2(-230, -30), 80, -0.15, Color("#9ff3ff"))
		"mirror":
			var p := head + Vector2(-150, 40)
			draw_line(p + Vector2(0, 50), p + Vector2(0, 130), Color("#c79a3a"), 14, true)
			_disc(p, 52 * e, Color("#c9e8ff"))
			draw_colored_polygon(Fx.star(p + Vector2(-20, -18), 18, 5, 4, t * 3.0), Color.WHITE)
			sfx("TROP BELLE !", head + Vector2(230, -60), 58, 0.1, Color("#ffb0e8"))
		"red":
			var p := Vector2(400 + sin(t * 2.0) * 40, 330)
			var pts := PackedVector2Array()
			for i in 9: pts.append(p + Vector2(i * 22, sin(t * 10.0 + i) * 14))
			for i in range(8, -1, -1): pts.append(p + Vector2(i * 22, 60 + sin(t * 10.0 + i) * 14))
			_ink(pts, Color("#e0202a"), 4)
			for s in [-1, 1]:
				draw_circle(head + Vector2(s * 26, 70) + Vector2(s * 30, -fmod(t * 120.0, 90.0)), 16 + fmod(t * 40.0, 20.0), Color(1, 1, 1, 0.5 * e), true, -1.0, true)
			sfx("GRRRR !", head + Vector2(240, 0), 80, 0.1, Color("#ff6a5a"))
		"bow":
			for i in 10:
				var x := 500.0 + i * 100.0
				var y := fmod(t * 380.0 + i * 70.0, 600.0)
				draw_colored_polygon(Fx.star(Vector2(x, 150 + y), 14, 6, 5, t + i), Color("#ff5a8a", e))
			sfx("BRAVOOO !", Vector2(960, 200), 76, -0.05)
		"duck":
			var x := lerpf(-120.0, 2040.0, t / dur)
			var p := Vector2(x, 900 + absf(sin(t * 7.0)) * -40)
			_disc(p, 52, Color("#ffd400"))
			_disc(p + Vector2(42, -62), 34, Color("#ffd400"))
			_ink(PackedVector2Array([p + Vector2(70, -66), p + Vector2(104, -58), p + Vector2(70, -50)]), Color("#ff8a1a"), 3)
			draw_circle(p + Vector2(52, -72), 6, Color.BLACK, true, -1.0, true)
			sfx("COIN COIN !", p + Vector2(0, -170), 64, 0.1)
		"mascot":
			var x := lerpf(-260.0, 2180.0, t / dur)
			var p := Vector2(x, 760 + absf(sin(t * 9.0)) * -50)
			_disc(p, 150, Color("#ff9a3a"))
			_disc(p + Vector2(-50, -50), 40, Color.WHITE); _disc(p + Vector2(50, -50), 40, Color.WHITE)
			draw_circle(p + Vector2(-50 + sin(t * 9.0) * 12, -45), 16, Color.BLACK, true, -1.0, true)
			draw_circle(p + Vector2(50 + cos(t * 11.0) * 12, -55), 16, Color.BLACK, true, -1.0, true)
			draw_arc(p + Vector2(0, 20), 60, 0.3, PI - 0.3, 16, Color.BLACK, 8, true)
			for s in [-1, 1]: draw_line(p + Vector2(s * 140, -20), p + Vector2(s * 220, -120 + sin(t * 12.0 * s) * 50), Color("#ff9a3a"), 30, true)
			sfx("YOUHOUUU !", p + Vector2(0, -230), 66, 0.08)
		"ball":
			var x := lerpf(2040.0, -120.0, t / dur)
			var p := Vector2(x, 880 - absf(sin(t * 5.0)) * 300)
			var r := 70.0
			_disc(p, r, Color.WHITE)
			for i in 3:
				var a := t * 6.0 + i * TAU / 3.0
				draw_colored_polygon(PackedVector2Array([p, p + Vector2.from_angle(a) * r * 0.95, p + Vector2.from_angle(a + 0.9) * r * 0.95]), [Color("#ff3a4a"), Color("#3aa0ff"), Color("#ffd23a")][i])
			sfx("BOING !", p + Vector2(0, -150), 60, -0.1)
		"mariachi":
			for i in 4:
				var x := lerpf(-200.0 - i * 160.0, 2200.0, t / dur)
				var p := Vector2(x, 840 + absf(sin(t * 8.0 + i)) * -30)
				_ink(PackedVector2Array([p + Vector2(-90, 0), p + Vector2(90, 0), p + Vector2(40, -20), p + Vector2(20, -70), p + Vector2(-20, -70), p + Vector2(-40, -20)]), Color("#e0b040"), 4)
				draw_string(_font, p + Vector2(-20, -100 - fmod(t * 80.0 + i * 20.0, 80.0)), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color.WHITE)
			sfx("¡OLÉ !", Vector2(960, 260), 84, -0.08)
		"paper":
			for i in 12:
				var p := Vector2(300 + i * 120 + sin(t * 2.0 + i) * 40, fmod(t * 260.0 + i * 90.0, 900.0) + 60)
				draw_set_transform(p, sin(t * 3.0 + i), Vector2.ONE)
				_ink(PackedVector2Array([Vector2(-30, -40), Vector2(30, -40), Vector2(30, 40), Vector2(-30, 40)]), Color("#fffbe8"), 3)
				for l in 3: draw_line(Vector2(-18, -20 + l * 16), Vector2(18, -20 + l * 16), Color(0.4, 0.4, 0.5), 3)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("SIGNEZ ICI !", Vector2(960, 240), 72, -0.06)
		"lights":
			var dark := clampf(t * 5.0, 0.0, 0.93) * clampf((dur - t) * 3.0, 0.0, 1.0)
			draw_rect(Rect2(-400, -400, 2720, 1880), Color(0, 0, 0, dark))
			for p in [head + Vector2(-30, 40), head + Vector2(30, 40), Vector2(900, 900), Vector2(1020, 900)]:
				if fmod(t, 1.3) > 0.12: draw_circle(p, 12, Color(1, 1, 1, dark), true, -1.0, true)
			sfx("CLIC !", Vector2(960, 300), 80, 0.0, Color(1, 1, 1))
		"banana":
			var p := Vector2(560, 1000)
			_ink(PackedVector2Array([p + Vector2(-80, 0), p + Vector2(-20, -30), p + Vector2(0, -10), p + Vector2(20, -30), p + Vector2(80, 0), p + Vector2(0, 14)]), Color("#ffe14a"))
			sfx("SPLOUTCH !", Vector2(700, 760), 80, -0.15)
		"lace":
			for s in [-1, 1]:
				var pts := PackedVector2Array()
				for i in 10: pts.append(Vector2(960 + s * (120 + i * 16), 1040 - sin(i * 0.9 + t * 4.0) * 14))
				draw_polyline(pts, Color.WHITE, 6, true)
			sfx("OUPS...", Vector2(1260, 780), 72, 0.12, Color("#9fe0ff"))
		"bubble":
			# it grows from the mouth, wobbles, then pops all over the face
			var grow := clampf(t / (dur * 0.7), 0.0, 1.0)
			var mouth := head + Vector2(0, 60)
			if grow < 1.0:
				var r := 20.0 + 150.0 * grow * grow
				_disc(mouth + Vector2(0, r * 0.3), r * (1.0 + 0.03 * sin(t * 20.0)), Color("#ff8ac8"))
				draw_circle(mouth + Vector2(-r * 0.4, -r * 0.1), r * 0.18, Color(1, 1, 1, 0.7), true, -1.0, true)
			else:
				for i in 10:
					var a := TAU * i / 10.0
					draw_circle(mouth + Vector2.from_angle(a) * (60 + 40 * sin(i * 3.0)), 18, Color("#ff8ac8"), true, -1.0, true)
				sfx("PLOC !", head + Vector2(240, -20), 96, 0.15, Color("#ff8ac8"))
		"hiccup":
			for i in 3:
				var k := fmod(t * 1.6 + i / 3.0, 1.0)
				sfx("HIC !", head + Vector2(150 + i * 60, 40 - k * 120), 58, 0.1 * (i - 1), Color("#bfe8ff"))
		"disco":
			var down := clampf(t * 2.0, 0.0, 1.0) * clampf((dur - t) * 2.0, 0.0, 1.0)
			draw_rect(Rect2(-400, -400, 2720, 1880), Color(0.02, 0, 0.08, 0.55 * down))
			var ball := Vector2(960, -80 + 280 * down)
			draw_line(Vector2(960, -200), ball, Color(0.7, 0.7, 0.75), 4)
			_disc(ball, 70, Color("#c8ccd6"))
			for i in 16:
				var q := ball + Vector2.from_angle(i * 0.9 + t * 2.0) * (20 + (i % 3) * 16)
				draw_rect(Rect2(q - Vector2(8, 8), Vector2(16, 16)), Color.from_hsv(fmod(i * 0.13 + t, 1.0), 0.4, 1.0))
			for i in 8:
				var spot := Vector2(960 + sin(t * 1.7 + i * 1.3) * 760, 600 + cos(t * 1.3 + i * 2.1) * 360)
				draw_circle(spot, 70, Color.from_hsv(fmod(i * 0.125 + t * 0.3, 1.0), 0.8, 1.0, 0.35 * down), true, -1.0, true)
			sfx("DISCOOO !", Vector2(960, 420), 96, -0.06 + sin(t * 8.0) * 0.06, Color("#ff9af0"))
		"cat":
			var x := lerpf(2060.0, -140.0, t / dur)
			var p := Vector2(x, 950)
			var orange := Color("#f29a3a")
			_ink(PackedVector2Array([p + Vector2(-70, -10), p + Vector2(60, -10), p + Vector2(60, 30), p + Vector2(-70, 30)]), orange)
			_disc(p + Vector2(-80, -30), 36, orange)
			for sd in [-1.0, 1.0]: _ink(PackedVector2Array([p + Vector2(-80 + sd * 26, -50), p + Vector2(-80 + sd * 30, -86), p + Vector2(-80 + sd * 8, -62)]), orange, 4)
			for sd in [-1.0, 1.0]: draw_circle(p + Vector2(-80 + sd * 13, -34), 6, Color.BLACK, true, -1.0, true)
			var tail := PackedVector2Array()
			for i in 8: tail.append(p + Vector2(60 + i * 12, -10 - i * 10 + sin(t * 8.0 + i * 0.6) * 10))
			draw_polyline(tail, Color(0.05, 0.02, 0.08), 18, true)
			draw_polyline(tail, orange, 11, true)
			for i in 4:
				var leg := p + Vector2(-50 + i * 34, 30)
				draw_line(leg, leg + Vector2(sin(t * 16.0 + i * PI) * 12, 34), orange, 12, true)
			sfx("MIAOU !", p + Vector2(-60, -170), 70, -0.1)
		"cake":
			var p := Vector2(560, 860)
			draw_set_transform(p, 0.0, Vector2.ONE * e)
			_ink(PackedVector2Array([Vector2(-150, 0), Vector2(150, 0), Vector2(150, 110), Vector2(-150, 110)]), Color("#ffb0d0"))
			_ink(PackedVector2Array([Vector2(-110, -90), Vector2(110, -90), Vector2(110, 0), Vector2(-110, 0)]), Color("#fff3e0"))
			for i in 5:
				var cx := -80.0 + i * 40.0
				draw_rect(Rect2(cx - 6, -140, 12, 50), Color("#7fd4ff"))
				draw_colored_polygon(Flame.shape(Vector2(cx, -140), 10, 2.0, 4, t * 3.0 + i, i, Vector2.UP), Color("#ffb02e"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("JOYEUX ANNIVERSAIRE !", Vector2(960, 300), 70, -0.06, Color("#ffb0d0"))
		"fly":
			var c := Vector2(960, 700) + Vector2(sin(t * 9.0) * 120, cos(t * 13.0) * 60)
			draw_circle(c, 12, Color(0.1, 0.1, 0.12), true, -1.0, true)
			for sd in [-1.0, 1.0]: draw_circle(c + Vector2(sd * 12, -10), 10, Color(0.8, 0.9, 1.0, 0.6 + 0.3 * sin(t * 60.0)), true, -1.0, true)
			sfx("BZZZZ !", c + Vector2(150, -90), 56, 0.12, Color("#c8ffd0"))
		"pouch":
			for i in 12:
				var a := -PI / 2 + (i - 5.5) * 0.22
				var d := fmod(t * 520.0 + i * 41.0, 520.0)
				var q := waist + Vector2(0, -60) + Vector2.from_angle(a) * d + Vector2(0, d * d * 0.0016)
				draw_set_transform(q, t * 6.0 + i, Vector2.ONE * 0.8)
				Props.shape(self, "candy", t)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("MIAM, DES BONBONS !", head + Vector2(260, -40), 56, 0.12, Color("#ff9ad0"))
		"roller":
			var k := clampf(t / dur, 0.0, 1.0)
			var p := (waist + Vector2(60, 300)).lerp(Vector2(2100, 980), k)
			draw_set_transform(p, sin(t * 10.0) * 0.1, Vector2.ONE)
			_ink(PackedVector2Array([Vector2(-50, -60), Vector2(10, -60), Vector2(10, -10), Vector2(60, 0), Vector2(60, 20), Vector2(-50, 20)]), Color("#f4f1e8"))
			for wx in [-34, 0, 40]: _disc(Vector2(wx, 34), 14, Color("#ffd23a"), 4)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("ROULE, ROULE !", Vector2(1500, 760), 60, 0.1)
		"sock":
			for i in 6:
				var pts := PackedVector2Array()
				var x0 := 760.0 + i * 70.0
				for j in 10: pts.append(Vector2(x0 + sin(t * 4.0 + j * 0.8 + i) * 22, 1000 - j * 60 - fmod(t * 120.0, 60.0)))
				draw_polyline(pts, Color(0.55, 0.85, 0.3, 0.6 * e), 9, true)
			sfx("PFOUAAAH !", Vector2(960, 360), 90, -0.08, Color("#b8ff7a"))
		"egg":
			var p := waist + Vector2(220, 120)
			var crack := t > 0.6
			_disc(p, 60, Color("#f4efe0"))
			if crack:
				draw_polyline(PackedVector2Array([p + Vector2(-56, -6), p + Vector2(-30, 10), p + Vector2(-10, -12), p + Vector2(14, 8), p + Vector2(36, -10), p + Vector2(56, 4)]), Color(0.05, 0.02, 0.08), 5, true)
				var bob := absf(sin(t * 8.0)) * 20.0
				_disc(p + Vector2(0, -70 - bob), 34, Color("#7ed957"))
				for sd in [-1.0, 1.0]: draw_circle(p + Vector2(sd * 12, -76 - bob), 6, Color.BLACK, true, -1.0, true)
				sfx("COUIC !", p + Vector2(120, -170), 64, 0.15, Color("#b8ff7a"))
			else:
				sfx("CRAC…", p + Vector2(110, -110), 56, 0.15)
		"squirt":
			# the flower on his chest squirts the referee (off to the right)
			var f := waist + Vector2(-40, -150)
			for k in 5: _disc(f + Vector2.from_angle(k * TAU / 5.0) * 14, 10, Color("#ffd23a"), 3)
			_disc(f, 8, Color("#e0262f"), 3)
			var jet := PackedVector2Array()
			for i in 14:
				var u := i / 13.0 * clampf(t * 2.5, 0.0, 1.0)
				jet.append(f.lerp(Vector2(1780, 320), u) + Vector2(0, -sin(u * PI) * 140))
			draw_polyline(jet, Color(0.55, 0.85, 1.0, 0.85 * e), 16, true)
			for i in 8: draw_circle(Vector2(1780, 320) + Vector2(sin(t * 9.0 + i) * 60, fmod(t * 300.0 + i * 50.0, 300.0)), 7, Color(0.6, 0.9, 1.0, 0.8 * e), true, -1.0, true)
			sfx("PSCHIIIT !", Vector2(1500, 220), 64, 0.1, Color("#9ae8ff"))
		"rabbit":
			var p := head + Vector2(0, -150 - minf(t, 0.6) * 160)
			var bob := sin(t * 10.0) * 6.0
			_ink(PackedVector2Array([p + Vector2(-50, 40), p + Vector2(50, 40), p + Vector2(40, 90), p + Vector2(-40, 90)]), Color("#1a1420"))
			for sd in [-1.0, 1.0]: _ink(PackedVector2Array([p + Vector2(sd * 10, -10 + bob), p + Vector2(sd * 24, -96 + bob), p + Vector2(sd * 34, -90 + bob), p + Vector2(sd * 26, -6 + bob)]), Color("#f7f3ea"), 4)
			_disc(p + Vector2(0, 14 + bob), 34, Color("#f7f3ea"), 4)
			for sd in [-1.0, 1.0]: draw_circle(p + Vector2(sd * 12, 6 + bob), 5, Color.BLACK, true, -1.0, true)
			draw_circle(p + Vector2(0, 20 + bob), 5, Color("#ff9ad0"), true, -1.0, true)
			sfx("TADAAA !", p + Vector2(220, -60), 62, 0.12)
		"box":
			# an invisible box: only the mime's hands show where the walls are
			var c := waist + Vector2(0, -170)
			var w := 230.0 - sin(t * 3.0) * 20.0
			for sd in [-1.0, 1.0]:
				for k in 2:
					var hp := c + Vector2(sd * w, -60 + k * 120 + sin(t * 6.0 + k) * 8)
					_disc(hp, 26, Color("#f4f1e8"), 4)
			var dash := Color(1, 1, 1, 0.35 * e)
			for i in 12:
				var y := c.y - 200 + i * 34
				draw_line(Vector2(c.x - w - 30, y), Vector2(c.x - w - 30, y + 18), dash, 4)
				draw_line(Vector2(c.x + w + 30, y), Vector2(c.x + w + 30, y + 18), dash, 4)
			sfx("…", c + Vector2(0, -280), 90, 0.0, Color.WHITE)
		"sauce":
			for i in 14:
				var a := -PI / 2 + (i - 6.5) * 0.3
				var d := minf(t * 900.0, 380.0 + (i % 3) * 60.0)
				var q := head + Vector2.from_angle(a) * d + Vector2(0, d * d * 0.001)
				_disc(q, 14 + (i % 3) * 5, Color("#e0262f") if i % 2 == 0 else Color("#5fbf3a"), 3)
			sfx("SPLAAATCH !", head + Vector2(0, -200), 76, -0.1, Color("#ff6a3a"))
		"sheet":
			var k := clampf(t / dur * 1.6, 0.0, 1.0)
			var p := (head + Vector2(0, -40)).lerp(head + Vector2(260, -520), k)
			draw_set_transform(p, sin(t * 6.0) * 0.4, Vector2.ONE)
			var g := PackedVector2Array()
			for j in 13: g.append(Vector2(cos(PI + j * PI / 12.0) * 90, sin(PI + j * PI / 12.0) * 110))
			for j in 7: g.append(Vector2(90 - j * 30, 60 + (j % 2) * 30 + sin(t * 9.0 + j) * 10))
			_ink(g, Color("#f4f8ff"))
			for sd in [-1.0, 1.0]: _disc(Vector2(sd * 30, -20), 14, Color(0.05, 0.02, 0.08), 2)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("HOUUUU ?!", Vector2(600, 300), 70, -0.1, Color("#d8e4ff"))
		"unravel":
			var spool := waist + Vector2(0, -120)
			var pts := PackedVector2Array()
			for i in 40:
				var u := i / 39.0 * clampf(t * 1.2, 0.0, 1.0)
				pts.append(spool + Vector2(u * 900 + sin(u * 30.0 + t * 4.0) * 40, u * 300 + cos(u * 20.0) * 60))
			draw_polyline(pts, Color(0.05, 0.02, 0.08), 22, true)
			draw_polyline(pts, Color("#ece2c6"), 15, true)
			sfx("ÇA SE DÉFAIT !", Vector2(1400, 420), 60, 0.08)
		"garlic":
			var p := Vector2(560, 760)
			draw_set_transform(p, sin(t * 4.0) * 0.1, Vector2.ONE * e)
			_ink(PackedVector2Array([Vector2(0, -80), Vector2(50, -20), Vector2(60, 30), Vector2(20, 60), Vector2(-20, 60), Vector2(-60, 30), Vector2(-50, -20)]), Color("#f4efe0"))
			for sd in [-1.0, 1.0]: draw_line(Vector2(sd * 22, -40), Vector2(sd * 14, 50), Color(0.7, 0.65, 0.55), 3)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 5:
				var pts := PackedVector2Array()
				for j in 8: pts.append(p + Vector2(-60 + i * 30 + sin(t * 5.0 + j + i) * 14, -100 - j * 40))
				draw_polyline(pts, Color(0.6, 0.85, 0.3, 0.6 * e), 8, true)
			sfx("BEUAAARK ! DE L’AIL !", head + Vector2(0, -190), 60, -0.08, Color("#c8ff8a"))
		"squeak":
			var p := head + Vector2(-190, 40)
			draw_set_transform(p, -0.6, Vector2.ONE * e)
			_ink(PackedVector2Array([Vector2(-34, -24), Vector2(34, -24), Vector2(34, 30), Vector2(-34, 30)]), Color("#c8a040"))
			_ink(PackedVector2Array([Vector2(-6, -24), Vector2(6, -24), Vector2(60, -90), Vector2(52, -96)]), Color("#8a8f99"), 4)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 6:
				var d := fmod(t * 160.0 + i * 30.0, 180.0)
				draw_circle(p + Vector2(90 + d, -100 + d * 0.6), 7, Color(0.25, 0.2, 0.1, 0.8 * e), true, -1.0, true)
			sfx("CRIIIC… CROOOC…", head + Vector2(200, -160), 58, 0.1, Color("#d0d4dc"))
		"souffle":
			var p := Vector2(1380, 820)
			var rise := clampf(t * 1.5, 0.0, 1.0) * (1.0 - clampf((t - 1.2) * 3.0, 0.0, 1.0) * 0.8)
			draw_set_transform(p, 0.0, Vector2.ONE * e)
			_ink(PackedVector2Array([Vector2(-80, 0), Vector2(80, 0), Vector2(70, 90), Vector2(-70, 90)]), Color("#f7f3ea"))
			_ink(PackedVector2Array([Vector2(-76, 0), Vector2(-60, -140 * rise), Vector2(0, -170 * rise), Vector2(60, -140 * rise), Vector2(76, 0)]), Color("#f2c14e"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("PFFFFT…" if t > 1.2 else "IL MONTE…", p + Vector2(0, -240), 60, 0.06)
		"lullaby":
			for i in 8:
				var q := Vector2(200 + i * 220, 900 - fmod(t * 160.0 + i * 70.0, 500.0)) + Vector2(sin(t * 3.0 + i) * 30, 0)
				draw_circle(q, 14, Color(1, 1, 1, 0.8 * e), true, -1.0, true)
				draw_line(q + Vector2(12, 0), q + Vector2(12, -50), Color(1, 1, 1, 0.8 * e), 5)
			for i in 3: sfx("Z", head + Vector2(80 + i * 50, -120 - i * 60 - sin(t * 2.0 + i) * 10), 40 + i * 14, 0.2, Color("#b8d8ff"), i * 0.3)
			sfx("FAIS DODO, GROS BÉBÉ !", Vector2(960, 260), 64, -0.06, Color("#ffd0f0"))
		"vacuum":
			# the robot sucks up the referee's towel: it flies in, swirling, and vanishes in its mouth
			var k := clampf(t / dur * 1.4, 0.0, 1.0)
			var mouth := head + Vector2(0, 40)
			var p := Vector2(1760, 420).lerp(mouth, k * k)
			draw_set_transform(p, t * 9.0, Vector2.ONE * (1.0 - k * 0.8))
			_ink(PackedVector2Array([Vector2(-60, -40), Vector2(60, -30), Vector2(50, 40), Vector2(-56, 30)]), Color("#f4f4f8"))
			draw_line(Vector2(-50, -10), Vector2(46, 0), Color("#39a0e6"), 6)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 10:
				var a2 := t * 6.0 + i * TAU / 10.0
				var r := 120.0 + fmod(t * 300.0 + i * 40.0, 260.0) * -0.4 + 100.0
				draw_line(mouth + Vector2.from_angle(a2) * r, mouth + Vector2.from_angle(a2 + 0.3) * (r - 40), Color(1, 1, 1, 0.5 * e), 4)
			sfx("VRRRRRSHHHH !", Vector2(1380, 240), 70, 0.08, Color("#9ae8ff"))
		"photos":
			# grandma shows photo after photo of her grandchildren
			for i in 4:
				var d := clampf((t - i * 0.35) * 3.0, 0.0, 1.0)
				if d <= 0.0: continue
				var p := head + Vector2(-330 + i * 220, 160 - d * 40)
				draw_set_transform(p, (i - 1.5) * 0.12, Vector2.ONE * d)
				_ink(PackedVector2Array([Vector2(-80, -64), Vector2(80, -64), Vector2(80, 64), Vector2(-80, 64)]), Color("#f7f3ea"), 4)
				draw_rect(Rect2(-66, -50, 132, 84), Color("#8ad0ff"))
				_disc(Vector2(0, -8), 20, Color("#f0c8a8"), 3)
				draw_arc(Vector2(0, -6), 10, 0.3, PI - 0.3, 8, Color(0.05, 0.02, 0.08), 3)
				draw_rect(Rect2(-24, 14, 48, 20), Color(["#ff6a8a", "#5fbf3a", "#ffd23a", "#9a6cff"][i]))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("ET LÀ, C’EST LE PETIT AU SKI !", Vector2(960, 230), 56, -0.05, Color("#ffd0f0"))
		"parrot":
			var p := head + Vector2(180 + sin(t * 3.0) * 120, -260 + sin(t * 7.0) * 30)
			var flap := sin(t * 22.0) * 0.8
			_ink(PackedVector2Array([p + Vector2(-40, 0), p + Vector2(40, -10), p + Vector2(50, 20), p + Vector2(-30, 30)]), Color("#2fae4a"))
			for sd in [-1.0, 1.0]: _ink(PackedVector2Array([p + Vector2(-6, 0), p + Vector2(10 + sd * 20, -70 * flap * sd), p + Vector2(28, 0)]), Color("#1f8a3a"), 4)
			_ink(PackedVector2Array([p + Vector2(-40, 0), p + Vector2(-66, 14), p + Vector2(-40, 18)]), Color("#f2c14e"), 3)
			_ink(PackedVector2Array([p + Vector2(40, 10), p + Vector2(100, 30), p + Vector2(44, 24)]), Color("#e0262f"), 3)
			sfx("COCO VEUT UN CROUTON !" if t < dur * 0.5 else "MAL DE MER ! MAL DE MER !", p + Vector2(0, -110), 54, -0.06, Color("#b8ff7a"))
		"octopus":
			var p := head + Vector2(0, -40)
			draw_set_transform(p, 0.0, Vector2.ONE * e)
			for i in 6:
				var tent := PackedVector2Array()
				var a0 := PI * 0.15 + i * PI * 0.14
				for j in 9: tent.append(Vector2.from_angle(a0) * (60 + j * 22) + Vector2(sin(t * 6.0 + j * 0.7 + i) * 18, 0))
				draw_polyline(tent, Color(0.05, 0.02, 0.08), 26, true)
				draw_polyline(tent, Color("#c85ad8"), 18, true)
			_disc(Vector2(0, -90), 80, Color("#c85ad8"))
			for sd in [-1.0, 1.0]: _disc(Vector2(sd * 30, -80), 16, Color.WHITE, 3)
			for sd in [-1.0, 1.0]: draw_circle(Vector2(sd * 30 + sin(t * 4.0) * 5, -78), 7, Color.BLACK, true, -1.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("SPLOUTCH !", head + Vector2(260, -260), 66, 0.12, Color("#e8a8ff"))
		"avalanche":
			for i in 24:
				var x := 120.0 + i * 75.0 + sin(i * 3.7) * 30.0
				var y := -80.0 + fmod(t * (500.0 + (i % 5) * 80.0) + i * 47.0, 1200.0)
				_disc(Vector2(x, y), 22 + (i % 4) * 10, Color("#f4f8ff"), 4)
			var pile := clampf(t * 0.8, 0.0, 1.0) * 140.0
			_ink(PackedVector2Array([Vector2(0, 1080), Vector2(0, 1080 - pile), Vector2(480, 1080 - pile * 1.4), Vector2(960, 1080 - pile), Vector2(1440, 1080 - pile * 1.3), Vector2(1920, 1080 - pile), Vector2(1920, 1080)]), Color("#f4f8ff"))
			sfx("BRRRROUMMM !", Vector2(960, 260), 86, -0.06, Color("#d8f0ff"))
		"alien":
			var p := Vector2(1600, 700 - absf(sin(t * 4.0)) * 60)
			_ink(PackedVector2Array([p + Vector2(-90, 30), p + Vector2(90, 30), p + Vector2(60, 60), p + Vector2(-60, 60)]), Color("#8a96a2"))
			_disc(p + Vector2(0, -10), 46, Color("#7ed957"))
			for sd in [-1.0, 1.0]:
				_disc(p + Vector2(sd * 18, -18), 13, Color.BLACK, 3)
				draw_line(p + Vector2(sd * 20, -54), p + Vector2(sd * 34, -100), Color(0.05, 0.02, 0.08), 5)
				_disc(p + Vector2(sd * 34, -104), 8, Color("#ffd23a"), 3)
			var wave := sin(t * 14.0) * 0.6
			draw_line(p + Vector2(40, 10), p + Vector2(40, 10) + Vector2.from_angle(-1.2 + wave) * 70, Color("#7ed957"), 10)
			sfx("BLIP BLOP ! COUCOU !", p + Vector2(-60, -200), 56, 0.08, Color("#b8ff7a"))
		"explosion":
			var r := minf(t * 900.0, 420.0)
			for i in 12:
				var a2 := i * TAU / 12.0 + 0.2
				_ink(PackedVector2Array([head, head + Vector2.from_angle(a2 - 0.12) * r, head + Vector2.from_angle(a2) * r * 1.25, head + Vector2.from_angle(a2 + 0.12) * r]), Color("#ffd23a") if i % 2 == 0 else Color("#ff6a3a"), 4)
			for i in 6: draw_circle(head + Vector2.from_angle(i * 1.1 + t) * (r * 0.6), 30 + i * 6, Color(0.3, 0.3, 0.32, 0.55 * e), true, -1.0, true)
			sfx("KABOUM !", head + Vector2(0, -260), 96, -0.1, Color("#ffe14a"))
		"bass":
			for i in 5:
				var rr := fmod(t * 500.0 + i * 110.0, 560.0)
				draw_arc(waist + Vector2(0, -100), rr, 0, TAU, 64, Color(1.0, 0.23, 0.94, (1.0 - rr / 560.0) * 0.8 * e), 12, true)
			for sd in [-1.0, 1.0]:
				var sp := Vector2(960 + sd * 720, 760)
				var pump := 1.0 + absf(sin(t * 16.0)) * 0.15
				_ink(PackedVector2Array([sp + Vector2(-90, -150), sp + Vector2(90, -150), sp + Vector2(90, 150), sp + Vector2(-90, 150)]), Color("#1a1a20"))
				_disc(sp + Vector2(0, 40), 60 * pump, Color("#3a3a4a"), 4)
				_disc(sp + Vector2(0, -90), 26 * pump, Color("#3a3a4a"), 3)
			sfx("BOUM ! BOUM ! BOUM !", Vector2(960, 220), 76, -0.04 + sin(t * 16.0) * 0.04, Color("#ff9af0"))
		"swarm":
			for i in 22:
				var ph := i * 0.9
				var q := Vector2(1600, 400) + Vector2(cos(t * 5.0 + ph) * (100 + i * 8), sin(t * 7.0 + ph * 1.3) * (60 + i * 5)) + Vector2(-t * 40.0, 0)
				_disc(q, 10, Color("#ffd23a"), 3)
				draw_line(q + Vector2(-3, -8), q + Vector2(-3, 8), Color.BLACK, 3)
				draw_circle(q + Vector2(2, -10), 6, Color(0.85, 0.95, 1.0, 0.8), true, -1.0, true)
			sfx("BZZZZZZZ !", Vector2(1500, 200), 76, 0.1, Color("#ffe14a"))
		"stuffing":
			for i in 16:
				var a2 := -PI / 2 + (i - 7.5) * 0.24
				var d := minf(t * 700.0, 300.0 + (i % 4) * 50.0)
				var q := waist + Vector2(0, -160) + Vector2.from_angle(a2) * d + Vector2(0, maxf(0.0, t - 0.5) * 240.0)
				for k in 3: draw_circle(q + Vector2(k * 12 - 12, sin(k + i) * 8), 16, Color(0.98, 0.97, 0.95, e), true, -1.0, true)
			sfx("POUF ! POUF ! POUF !", Vector2(960, 260), 70, -0.06, Color("#fff4e0"))
		"yellowcard":
			# the Referee pulls a yellow card... and shows it to himself
			var p := head + Vector2(150, -60)
			draw_set_transform(p, -0.25 + sin(t * 3.0) * 0.08, Vector2.ONE * e)
			_ink(PackedVector2Array([Vector2(-40, -60), Vector2(40, -60), Vector2(40, 60), Vector2(-40, 60)]), Color("#ffd23a"))
			_disc(Vector2(-20, 70), 26, Color("#1a1a1a"), 4)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var ar := head + Vector2(110, -120)
			draw_polyline(PackedVector2Array([ar + Vector2(40, -60), ar + Vector2(0, 0), ar + Vector2(-30, 20)]), Color("#ffe14a"), 8, true)
			sfx("FAUTE… DE MOI ?!", head + Vector2(0, -260), 66, -0.08)


func _head_prop(e: float) -> void:
	match id:
		"pigeon":
			var p := head + Vector2(10, -120 + sin(t * 9.0) * 4)
			_disc(p, 44 * e, Color("#9aa4b4"))
			_disc(p + Vector2(40, -30), 24 * e, Color("#8a94a4"))
			_ink(PackedVector2Array([p + Vector2(60, -34), p + Vector2(80, -28), p + Vector2(60, -22)]), Color("#ffb03a"), 3)
			draw_circle(p + Vector2(48, -36), 5, Color.BLACK, true, -1.0, true)
			_ink(PackedVector2Array([p + Vector2(-40, -10), p + Vector2(-100, -40 + sin(t * 20.0) * 20), p + Vector2(-30, 20)]), Color("#7a8494"), 3)
			for i in 4:
				draw_circle(head + Vector2(-60 + i * 40, -40 + fmod(t * 160.0 + i * 50.0, 260.0)), 8, Color(1, 1, 1, 0.8 * e), true, -1.0, true)
			sfx("ROUCOU !", head + Vector2(250, -150), 64, 0.15)
		"boomerang":
			var k := clampf(t / 0.6, 0.0, 1.0)
			var p := Vector2(1800, 100).lerp(head + Vector2(0, -60), k)
			draw_set_transform(p, t * 18.0, Vector2.ONE)
			_ink(PackedVector2Array([Vector2(-70, 0), Vector2(0, -30), Vector2(70, 0), Vector2(50, 16), Vector2(0, -6), Vector2(-50, 16)]), Color("#c0782a"), 4)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if k >= 1.0:
				for i in 5:
					var a := t * 4.0 + TAU * i / 5.0
					draw_colored_polygon(Fx.star(head + Vector2(0, -40) + Vector2(cos(a) * 110, sin(a) * 30), 22, 8, 5, a), Color("#ffe14a"))
				sfx("TOC !", head + Vector2(230, -60), 90, 0.15)
		"crown":
			var k := clampf(t / 0.8, 0.0, 1.0)
			var p := (head + Vector2(0, -90)).lerp(Vector2(1180, 980), k) + Vector2(0, -sin(k * PI) * 160)
			draw_set_transform(p, k * 5.0, Vector2.ONE)
			_ink(PackedVector2Array([Vector2(-60, 30), Vector2(-60, -20), Vector2(-30, 5), Vector2(0, -40), Vector2(30, 5), Vector2(60, -20), Vector2(60, 30)]), Color("#ffd23a"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			sfx("CLING !", Vector2(1240, 820), 64, 0.1)
			sfx("MA COURONNE !", head + Vector2(-250, -40), 56, -0.12, Color("#ffb0c8"), 0.5)
