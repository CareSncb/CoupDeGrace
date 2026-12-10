class_name MangaFx
extends Node2D
## Screen-space manga effects, drawn over the fight and under the HUD:
##   focus(pos)   concentration lines rushing toward a point, re-inked every two frames
##   impact(pos)  an "impact frame": for a few frames the screen turns to ink with a white burst
##   word(text)   a comic-book sound word that pops, shakes and fades (PAF, BAM, VLAN...)
## Positions are screen positions (the fight camera stays close to the screen frame).

const INK := Color(0.04, 0.02, 0.05)

var focus_pos := Vector2(960, 400)
var focus_t := 0.0      # seconds left
var focus_len := 0.0
var impact_t := 0.0
var impact_pos := Vector2(960, 400)
var words: Array = []
var _seed := 0
var _frame := 0
var _font: FontVariation


func _ready() -> void:
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 1.2
	_font.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.2, 1), Vector2.ZERO)


func focus(pos: Vector2, dur: float = 0.45) -> void:
	focus_pos = pos; focus_t = dur; focus_len = dur


func impact(pos: Vector2, dur: float = 0.08) -> void:
	impact_pos = pos; impact_t = dur


func word(text: String, pos: Vector2, size_px: int, col: Color, rot: float = -0.12, life: float = 0.55) -> void:
	words.append({"text": text, "pos": pos, "size": size_px, "col": col, "rot": rot, "t": 0.0, "life": life})
	if words.size() > 4: words.pop_front()


func _process(dt: float) -> void:
	focus_t = maxf(0.0, focus_t - dt)
	impact_t = maxf(0.0, impact_t - dt)
	for w in words: w.t += dt
	words = words.filter(func(w): return w.t < w.life)
	_frame += 1
	if _frame % 2 == 0: _seed += 1
	queue_redraw()


func _draw() -> void:
	if impact_t > 0.0:
		# impact frame: ink everywhere, a white starburst from the hit, black lines through it
		draw_rect(Rect2(0, 0, 1920, 1080), Color(INK, 0.88))
		var rng := RandomNumberGenerator.new()
		rng.seed = 77 + _seed
		var burst := PackedVector2Array()
		for k in 28:
			var a := k * TAU / 28.0
			var r := (rng.randf_range(260.0, 520.0) if k % 2 == 0 else rng.randf_range(80.0, 140.0))
			burst.append(impact_pos + Vector2.from_angle(a) * r)
		draw_colored_polygon(burst, Color.WHITE)
		for k in 22:
			var a := rng.randf() * TAU
			draw_line(impact_pos + Vector2.from_angle(a) * rng.randf_range(160.0, 300.0), impact_pos + Vector2.from_angle(a) * 1400.0, INK, rng.randf_range(4.0, 14.0))
	if focus_t > 0.0:
		var k := focus_t / maxf(focus_len, 0.01)
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 1234 + _seed
		var n := 90
		for i in n:
			var a := i * TAU / n + rng2.randf_range(-0.03, 0.03)
			var inner := rng2.randf_range(360.0, 620.0) * (1.25 - 0.25 * k)
			var w := rng2.randf_range(3.0, 11.0) * k
			var d := Vector2.from_angle(a)
			var nrm := Vector2(-d.y, d.x)
			var far := focus_pos + d * 1600.0
			draw_colored_polygon(PackedVector2Array([focus_pos + d * inner, far + nrm * w, far - nrm * w]), Color(INK, 0.75 * k))
	for wd in words:
		var u: float = wd.t / wd.life
		var pop := minf(1.0, u * 7.0)
		var s := (1.6 - 0.6 * pop) * (1.0 + 0.05 * sin(wd.t * 40.0))
		var a := 1.0 - maxf(0.0, (u - 0.7) / 0.3)
		var shake := Vector2(sin(wd.t * 90.0), cos(wd.t * 77.0)) * 4.0 * (1.0 - u)
		draw_set_transform(wd.pos + shake, wd.rot, Vector2(s, s))
		var size_px: int = wd.size
		var w := 1200.0
		var col: Color = wd.col
		draw_string_outline(_font, Vector2(-w / 2, size_px * 0.35), wd.text, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, 22, Color(INK, a))
		draw_string_outline(_font, Vector2(-w / 2, size_px * 0.35), wd.text, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, 8, Color(1, 1, 1, a))
		draw_string(_font, Vector2(-w / 2, size_px * 0.35), wd.text, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, Color(col, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
