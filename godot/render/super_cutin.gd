class_name SuperCutin
extends Node2D
## The Coup de grâce cut-in, a manga special-move panel: white flash, the screen goes to ink with
## burning speed lines, a slanted band slides in with Nino's face in close-up over a wall of fire,
## the move's name slams down, a flaming glove, then the band tears away and the blow lands.
## The fight logic waits while it plays (fight.gd checks `active`).

const DURATION := 1.3
const INK := Color(0.05, 0.02, 0.06)

var t := 0.0
var active := false
var title := "COUP DE GRÂCE !"
var element := "feu"  # the band burns, freezes or crackles
var _look := {}
var _skin := {}
var _hair := {}
var _font: FontVariation
var _band: BoxerView.Part
var _face: BoxerView.Part
var _front: BoxerView.Part


func _ready() -> void:
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 1.2
	_font.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.25, 1), Vector2.ZERO)
	_look = Portrait.look_of("nino")
	_skin = Vec.pal(Color.html(_look.skin))
	_skin.shade = Color.html(_look.get("skinShade", _look.skin)).lerp(_skin.shade, 0.35)
	_hair = Vec.pal(Color.html(_look.get("hair", "#222222")))
	_band = BoxerView.Part.new()
	_band.paint = _paint_band
	_band.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(_band)
	_face = BoxerView.Part.new()
	_face.paint = _paint_face
	_band.add_child(_face)
	_front = BoxerView.Part.new()
	_front.paint = _paint_front
	add_child(_front)
	visible = false


func start() -> void:
	t = 0.0
	active = true
	visible = true


func _process(dt: float) -> void:
	if not active: return
	t += dt
	if t >= DURATION:
		active = false
		visible = false
		return
	queue_redraw()
	_band.queue_redraw()
	_face.queue_redraw()
	_front.queue_redraw()


## Band slide: 0 = off to the left, 1 = in place, 2 = gone to the right.
func _slide() -> float:
	if t < 0.08: return 0.0
	if t < 0.26: return 1.0 - pow(1.0 - (t - 0.08) / 0.18, 3.0)
	if t < 1.08: return 1.0
	return 1.0 + pow((t - 1.08) / 0.2, 2.0)


func _band_poly() -> PackedVector2Array:
	var s := _slide()
	var dx := (s - 1.0) * 2400.0
	return PackedVector2Array([Vector2(-200 + dx, 330), Vector2(2120 + dx, 230), Vector2(2120 + dx, 760), Vector2(-200 + dx, 860)])


func _draw() -> void:
	var fade := 1.0 - clampf((t - 1.15) / 0.15, 0.0, 1.0)
	# ink screen with burning speed lines rushing to the right
	draw_rect(Rect2(0, 0, 1920, 1080), Color(INK, 0.88 * fade))
	var c := Vector2(1350, 500)
	for i in 64:
		var a := i * TAU / 64.0 + sin(i * 7.3) * 0.05 + t * 0.15
		var d := Vector2.from_angle(a)
		var nrm := Vector2(-d.y, d.x)
		var w := 7.0 + 6.0 * sin(i * 3.1 + t * 30.0)
		var r0 := 260.0 + 80.0 * sin(i * 5.7 + t * 20.0)
		var col := Flame.ORANGE if i % 3 == 0 else (Flame.RED if i % 3 == 1 else Flame.YELLOW)
		draw_colored_polygon(PackedVector2Array([c + d * r0, c + d * 2000 + nrm * w, c + d * 2000 - nrm * w]), Color(col, 0.35 * fade))
	if t < 0.12:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(1, 1, 1, 1.0 - t / 0.12))


## The band: a wall of fire seen through a slanted panel; it clips the face.
func _paint_band(ci: CanvasItem) -> void:
	var band := _band_poly()
	var dx := band[0].x + 200.0
	match element:
		"glace":
			ci.draw_polygon(band, PackedColorArray([Color("#e8fbff"), Color("#7fd6ff"), Color("#1a5fa0"), Color("#9fe4ff")]))
			for k in 9:
				ElementFx.ice_glove(ci, Vector2(dx + k * 240.0 + 60.0, 860.0 - k * 11.0), 90.0, t * 1.5, 1.0, 1.0, k % 2 == 0)
		"foudre":
			ci.draw_polygon(band, PackedColorArray([Color("#fffbd0"), Color("#ffe14a"), Color("#6a4a00"), Color("#ffd21a")]))
			for k in 6:
				var x0 := dx + k * 340.0
				ElementFx.draw_bolt(ci, ElementFx.bolt(Vector2(x0, 260), Vector2(x0 + 120, 960), 60.0, t * 3.0, k * 5.0, 7), 9.0, 1.0)
		_:
			ci.draw_polygon(band, PackedColorArray([Color("#ffcf3a"), Color("#ff6a1a"), Color("#b0140c"), Color("#ff8a1c")]))
			for k in 9:
				Flame.draw(ci, Vector2(dx + k * 240.0 + 60.0, 900.0 - k * 11.0), 120.0, t * 1.5, 1.0, k * 1.9)
	# halftone dots in the upper part
	for y in range(250, 520, 26):
		for x in range(0, 1920, 26):
			var rr := 5.0 * (1.0 - (y - 250) / 270.0)
			if rr > 0.6: ci.draw_circle(Vector2(x + dx + (y / 26 % 2) * 13, y), rr, Color(1, 1, 1, 0.18))


func _paint_face(ci: CanvasItem) -> void:
	var dx := _band_poly()[0].x + 200.0
	var shake := Vector2(sin(t * 90.0), cos(t * 77.0)) * (10.0 if t > 0.3 and t < 0.5 else 2.0)
	var face: Dictionary = (BoxAnimator.MOODS.get("shout", {}) as Dictionary).duplicate()
	face["brow"] = 1.0
	ci.draw_set_transform(Vector2(560 + dx, 600) + shake, -0.08, Vector2(5.4, 5.4))
	Head.draw(ci, {"face": face, "time": 0.3}, _look, _skin, _hair, false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# white-hot glints in the eyes
	for sd in [-1.0, 1.0]:
		var e := Vector2(560 + dx, 600) + shake + Vector2(sd * 20.0 * 5.4, -7.0 * 5.4).rotated(-0.08)
		var g := 0.6 + 0.4 * sin(t * 40.0 + sd)
		ci.draw_colored_polygon(Fx.star(e, 40.0 * g, 10.0, 4, t * 3.0), Color(1, 1, 0.9, 0.9))


## The ink rims of the band, the flaming glove and the name of the move.
func _paint_front(ci: CanvasItem) -> void:
	var band := _band_poly()
	Vec.taper(ci, PackedVector2Array([band[0], band[1]]), 22.0, INK, 0.0, 0.0)
	Vec.taper(ci, PackedVector2Array([band[3], band[2]]), 22.0, INK, 0.0, 0.0)
	if t < 0.08 or t > 1.12: return
	var dx := band[0].x + 200.0
	# the glove, swinging in on fire
	var gk := clampf((t - 0.2) / 0.2, 0.0, 1.0)
	var gp := Vector2(1500 + dx, 640) + Vector2(260, 120) * (1.0 - gk)
	Flame.draw(ci, gp, 110.0, t * 1.6, 1.0, 0.7, Vector2(-0.6, -0.8).normalized())
	var gl := Vec.pal(Color("#16b59a"))
	Vec.cel(ci, Vec.ellipse(gp, Vector2(112, 120), -0.3), gl, 9, 1.0)
	Vec.taper(ci, Vec.path(gp + Vector2(-70, -20)).quad(gp + Vector2(0, -50), gp + Vector2(70, -30)).done(), 7.0, gl.shade.darkened(0.3))
	ci.draw_circle(gp + Vector2(-40, -60), 14.0, Color(1, 1, 1, 0.85))
	Vec.cel(ci, Vec.ellipse(gp + Vector2(78, 18), Vector2(34, 56), -0.6), gl, 6, 0.7, 0.5)
	var cuff := PackedVector2Array([gp + Vector2(40, 90), gp + Vector2(110, 50), gp + Vector2(150, 110), gp + Vector2(80, 150)])
	Vec.cel(ci, cuff, Vec.pal(Color("#f4f1e8")), 6, 0.4, 0.4)
	# the name slams down: huge, then settles with a shake
	var k := clampf((t - 0.28) / 0.12, 0.0, 1.0)
	if k <= 0.0: return
	var sc := lerpf(3.2, 1.0, 1.0 - pow(1.0 - k, 3.0))
	var shake := Vector2(sin(t * 120.0), cos(t * 97.0)) * (14.0 if t < 0.55 else 0.0)
	var pos := Vector2(1240 + dx, 330) + shake
	ci.draw_set_transform(pos, -0.06, Vector2(sc, sc))
	var w := 1400.0
	ci.draw_string_outline(_font, Vector2(-w / 2 + 12, 46 + 12), title, HORIZONTAL_ALIGNMENT_CENTER, w, 118, 30, Color(Flame.RED, k))
	ci.draw_string_outline(_font, Vector2(-w / 2, 46), title, HORIZONTAL_ALIGNMENT_CENTER, w, 118, 30, Color(INK, k))
	ci.draw_string(_font, Vector2(-w / 2, 46), title, HORIZONTAL_ALIGNMENT_CENTER, w, 118, Color(1, 1, 1, k))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# brush underline
	var bl := clampf((t - 0.4) / 0.15, 0.0, 1.0)
	if bl > 0.0:
		Vec.taper(ci, PackedVector2Array([pos + Vector2(-560, 92), pos + Vector2(-560 + 1100 * bl, 80)]), 18.0, Color(Flame.YELLOW, 0.95), 0.05, 0.6)
