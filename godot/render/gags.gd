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
