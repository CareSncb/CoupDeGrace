class_name Ads
extends Node2D
## A fake ad between rounds (data/modes.json "ads", all invented products): a TV screen slides in
## with the brand, a drawing, a slogan and silly small print, then slides out when the bell rings.
## Lives in the HUD layer; show_ad(ad, seconds) starts one.

const INK := Color(0.05, 0.02, 0.08)

var ad: Dictionary = {}
var t := 0.0
var dur := 4.0
var _font: Font
var _bold: FontVariation
var _tv := Transform2D()  # where the TV is this frame


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.1
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.16, 1), Vector2.ZERO)
	visible = false


func show_ad(a: Dictionary, seconds: float) -> void:
	ad = a
	t = 0.0
	dur = seconds
	visible = true


func _process(dt: float) -> void:
	if not visible: return
	t += dt
	if t > dur: visible = false
	queue_redraw()


func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, bold := true, w := 1000.0) -> void:
	var f: Font = _bold if bold else _font
	if outline > 0: draw_string_outline(f, Vector2(pos.x - w / 2, pos.y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, outline, INK)
	draw_string(f, Vector2(pos.x - w / 2, pos.y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, col)


func _draw() -> void:
	if ad.is_empty(): return
	var k_in := clampf((t - 0.5) * 4.0, 0.0, 1.0)
	var k_out := clampf((dur - t) * 4.0, 0.0, 1.0)
	var k := minf(k_in, k_out)
	if k <= 0.0: return
	var e := 1.0 - pow(1.0 - k, 3.0)
	var col := Color.html(String(ad.color))
	_tv = Transform2D((1.0 - e) * 0.2, Vector2(960, 560 + (1.0 - e) * 700))
	draw_set_transform_matrix(_tv)
	# the TV
	var tv := Rect2(-560, -270, 1120, 540)
	draw_rect(tv.grow(26), INK)
	draw_rect(tv.grow(18), Color("#3a3a46"))
	draw_rect(tv, col.darkened(0.55))
	for i in 9:  # sun rays behind the product
		var a := i * TAU / 9.0 + t * 0.6
		draw_colored_polygon(PackedVector2Array([Vector2(-280, 20), Vector2(-280, 20) + Vector2.from_angle(a - 0.12) * 600, Vector2(-280, 20) + Vector2.from_angle(a + 0.12) * 600]), Color(col, 0.18))
	for y in range(int(tv.position.y), int(tv.end.y), 6): draw_line(Vector2(tv.position.x, y), Vector2(tv.end.x, y), Color(0, 0, 0, 0.12), 2)
	_art(String(ad.art), Vector2(-300, 30), col)
	# the words
	var bob := sin(t * 5.0) * 6.0
	_text(String(ad.brand), Vector2(200, -140 + bob), 62, col, 12, true, 620)
	_wrap(String(ad.line), Vector2(200, -40), 36, 600, Color.WHITE)
	_text(String(ad.small), Vector2(200, 200), 22, Color(1, 1, 1, 0.65), 0, false, 640)
	draw_colored_polygon(PackedVector2Array([Vector2(-560, -270), Vector2(-330, -270), Vector2(-350, -226), Vector2(-560, -226)]), Color("#ff3b4f"))
	_text("PUBLICITÉ", Vector2(-450, -238), 26, Color.WHITE, 0, true, 220)
	var left := int(ceil(dur - t))
	_text("Le combat reprend dans %d…" % left if left > 0 else "BOXE !", Vector2(0, 330), 30, Color("#ffe14a"), 7, true, 900)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _wrap(s: String, pos: Vector2, size_px: int, w: float, c: Color) -> void:
	var line := ""
	var y := pos.y
	for word in s.split(" "):
		var tt := word if line == "" else line + " " + word
		if _bold.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > w and line != "":
			_text(line, Vector2(pos.x, y), size_px, c, 7, true, w)
			y += size_px * 1.25
			line = word
		else: line = tt
	_text(line, Vector2(pos.x, y), size_px, c, 7, true, w)


func _ink(poly: PackedVector2Array, c: Color, line := 6.0) -> void:
	draw_colored_polygon(poly, c)
	var closed := poly.duplicate(); closed.append(poly[0])
	draw_polyline(closed, INK, line, true)


func _disc(c: Vector2, r: float, col: Color, line := 6.0) -> void:
	draw_circle(c, r + line * 0.5, INK, true, -1.0, true)
	draw_circle(c, r - line * 0.5, col, true, -1.0, true)


func _ell(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 28: p.append(c + Vector2(cos(i * TAU / 28.0) * rx, sin(i * TAU / 28.0) * ry))
	return p


## The product: a big cartoon drawing, wobbling.
func _art(id: String, c: Vector2, col: Color) -> void:
	draw_set_transform_matrix(_tv * Transform2D(sin(t * 4.0) * 0.08, c))
	match id:
		"bottle":
			_ink(PackedVector2Array([Vector2(-60, -60), Vector2(-30, -110), Vector2(-30, -170), Vector2(30, -170), Vector2(30, -110), Vector2(60, -60), Vector2(60, 160), Vector2(-60, 160)]), col)
			draw_rect(Rect2(-60, -10, 120, 80), Color.WHITE)
			for i in 6: draw_circle(Vector2(-30 + (i % 3) * 30, -40 - fmod(t * 120.0 + i * 30.0, 120.0)), 8, Color(1, 1, 1, 0.8), true, -1.0, true)
		"sock":
			_ink(PackedVector2Array([Vector2(-50, -170), Vector2(50, -170), Vector2(50, 60), Vector2(150, 90), Vector2(140, 170), Vector2(-30, 160), Vector2(-50, 90)]), Color("#f4f1e8"))
			draw_rect(Rect2(-50, -140, 100, 30), col)
			for i in 3: draw_arc(Vector2(-60 + i * 60, -210 - i * 10), 22, PI, TAU, 10, Color(0.55, 0.85, 0.3), 6)
		"moustache":
			for sd in [-1.0, 1.0]:
				_ink(PackedVector2Array([Vector2(0, 0), Vector2(sd * 60, -40), Vector2(sd * 150, -30), Vector2(sd * 190, -70), Vector2(sd * 170, 10), Vector2(sd * 70, 40)]), Color("#3a2414"))
			_disc(Vector2(0, -6), 18, Color("#3a2414"))
		"cereal":
			_ink(PackedVector2Array([Vector2(-110, -170), Vector2(110, -170), Vector2(110, 170), Vector2(-110, 170)]), col)
			_text("KO", Vector2(0, -40), 90, Color("#e0262f"), 10, true, 220)
			for i in 5: _disc(Vector2(-70 + i * 35, 90 + (i % 2) * 20), 16, Color("#e8a83a"), 4)
		"nose":
			_ink(PackedVector2Array([Vector2(-20, -150), Vector2(30, -150), Vector2(70, 60), Vector2(110, 110), Vector2(40, 140), Vector2(-60, 130), Vector2(-90, 90), Vector2(-40, 60)]), Color("#f0b090"))
			for sd in [-1.0, 1.0]: draw_circle(Vector2(sd * 40, 115), 16, INK, true, -1.0, true)
			_ink(PackedVector2Array([Vector2(-130, -30), Vector2(130, -30), Vector2(130, 10), Vector2(-130, 10)]), Color.WHITE, 5)
		"cheese":
			_ink(PackedVector2Array([Vector2(-150, 100), Vector2(150, 100), Vector2(150, -20), Vector2(-150, -120)]), col)
			for q in [Vector2(-60, 40), Vector2(40, 60), Vector2(90, 10)]: _disc(q, 18, col.darkened(0.3), 4)
			for i in 3: draw_arc(Vector2(-40 + i * 50, -150), 24, PI, TAU, 10, Color(0.55, 0.85, 0.3), 6)
		"pizza":
			_ink(PackedVector2Array([Vector2(0, 170), Vector2(-150, -120), Vector2(150, -120)]), Color("#ffd27a"))
			_ink(PackedVector2Array([Vector2(-160, -120), Vector2(160, -120), Vector2(150, -160), Vector2(-150, -160)]), Color("#c8742a"))
			for q in [Vector2(-50, -60), Vector2(50, -70), Vector2(0, 30)]: _disc(q, 24, Color("#e0262f"), 4)
		"tooth":
			_ink(PackedVector2Array([Vector2(-100, -120), Vector2(100, -120), Vector2(110, 0), Vector2(70, 160), Vector2(30, 160), Vector2(0, 60), Vector2(-30, 160), Vector2(-70, 160), Vector2(-110, 0)]), Color.WHITE)
			for i in 4:
				var a := t * 3.0 + i * PI / 2.0
				var sp := Vector2.from_angle(a) * 160
				draw_line(sp - Vector2(16, 0), sp + Vector2(16, 0), Color("#ffe14a"), 6)
				draw_line(sp - Vector2(0, 16), sp + Vector2(0, 16), Color("#ffe14a"), 6)
	draw_set_transform_matrix(_tv)
