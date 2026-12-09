class_name Referee
extends Node2D
## The referee: off stage during the fight, he steps in for knockdowns, counts with a chopping
## arm, and waves the fight off on a KO. Body and head are cached drawings; only the arms are
## redrawn each frame (and only while he is on stage).

const IN_X := 1470.0
const OUT_X := 2250.0
const Y := 700.0
const SCALE := 1.08

var mode := "out"     # out | count | stop
var time := 0.0
var since := 9.0      # seconds since the last count: drives the chopping arm
var talk := 0.0       # mouth open
var _x := OUT_X
var _vx := 0.0
var _body: BoxerView.Part
var _head: BoxerView.Part
var _arms: BoxerView.Part

var _skin := Vec.pal(Color("#e2b48f"))
var _shirt := Vec.pal(Color("#f4f2ec"))
var _black := Vec.pal(Color("#25222c"))
var _hair := Vec.pal(Color("#a9a7b0"))


func _ready() -> void:
	_body = _part(_paint_body)
	_head = _part(_paint_head)
	_arms = _part(_paint_arms)
	_head.position = Vector2(0, -292)
	position = Vector2(_x, Y)
	scale = Vector2.ONE * SCALE


func _part(f: Callable) -> BoxerView.Part:
	var p := BoxerView.Part.new()
	p.paint = f
	add_child(p)
	return p


func enter() -> void:
	mode = "count"


func leave() -> void:
	mode = "out"


func count() -> void:
	since = 0.0
	talk = 1.0


func stop_fight() -> void:
	mode = "stop"
	talk = 1.0


func _process(dt: float) -> void:
	time += dt
	since += dt
	talk = maxf(0.0, talk - dt * 2.5)
	# walks in and out with a springy step
	var goal := OUT_X if mode == "out" else IN_X
	_vx += (900.0 * (goal - _x) - 2.0 * 0.8 * 30.0 * _vx) * dt
	_x += _vx * dt
	visible = _x < 2150.0
	if not visible: return
	var walking := absf(_vx) > 60.0
	position = Vector2(_x, Y - (absf(sin(time * 12.0)) * 10.0 if walking else 0.0))
	rotation = clampf(-_vx * 0.00012, -0.1, 0.1) + (sin(time * 1.3) * 0.015 if not walking else 0.0)
	_body.want(0)
	_head.want(roundi(talk * 3.0))
	_head.rotation = sin(time * 1.1) * 0.04 + (-0.12 if mode != "out" else 0.0)
	_arms.queue_redraw()


func _paint_body(ci: CanvasItem) -> void:
	# long legs in black trousers, polished shoes
	for sd in [-1.0, 1.0]:
		Vec.cel(ci, Vec.limb(Vector2(sd * 30, -40), Vector2(sd * 38, 250), 32, 24, 4, 0.4), _black, 5, 0.6)
		var sh := Vec.path(Vector2(sd * 34 - 18, 240)).line(Vector2(sd * 34 + 18, 240)).quad(Vector2(sd * 34 + sd * 40, 250), Vector2(sd * 34 + sd * 38, 268)).line(Vector2(sd * 34 - 20, 268)).done()
		Vec.cel(ci, sh, _black, 4, 0.5)
		ci.draw_line(Vector2(sd * 34 - 6, 250), Vector2(sd * 34 + sd * 18, 248), Color(1, 1, 1, 0.5), 3, true)
	# narrow torso in a white shirt tucked in, belt
	var torso := Vec.path(Vector2(-80, -214)).quad(Vector2(0, -232), Vector2(80, -214)).quad(Vector2(88, -120), Vector2(62, -36)).line(Vector2(-62, -36)).quad(Vector2(-88, -120), Vector2(-80, -214)).done()
	Vec.cel(ci, torso, _shirt, 5, 0.6)
	ci.draw_line(Vector2(0, -206), Vector2(0, -40), _shirt.shade.darkened(0.15), 3, true)
	for k in 4: ci.draw_circle(Vector2(5, -180 + k * 38), 3.5, _shirt.shade.darkened(0.3), true, -1.0, true)
	Vec.cel(ci, Vec.path(Vector2(-64, -46)).line(Vector2(64, -46)).line(Vector2(64, -28)).line(Vector2(-64, -28)).done(), _black, 4, 0.3)
	ci.draw_rect(Rect2(-10, -44, 20, 14), Color("#c9a14a"))
	# neck, collar and bow tie
	Vec.cel(ci, Vec.limb(Vector2(0, -262), Vector2(0, -214), 16, 18), _skin, 4, 0.5)
	for sd in [-1.0, 1.0]:
		Vec.cel(ci, Vec.path(Vector2(0, -214)).line(Vector2(sd * 26, -226)).line(Vector2(sd * 20, -200)).done(), _shirt, 3.5, 0.3)
		Vec.cel(ci, Vec.path(Vector2(0, -214)).quad(Vector2(sd * 12, -228), Vector2(sd * 22, -222)).line(Vector2(sd * 22, -206)).quad(Vector2(sd * 12, -200), Vector2(0, -214)).done(), _black, 3, 0.3)


func _paint_head(ci: CanvasItem) -> void:
	var head := Vec.path(Vector2(-34, -10)).cubic(Vector2(-36, -58), Vector2(36, -58), Vector2(34, -10)).cubic(Vector2(36, 30), Vector2(22, 52), Vector2(0, 54)).cubic(Vector2(-22, 52), Vector2(-36, 30), Vector2(-34, -10)).done()
	for sd in [-1.0, 1.0]: Vec.cel(ci, Vec.ellipse(Vector2(sd * 36, 2), Vector2(8, 13)), _skin, 3.5, 0.5)
	Vec.cel(ci, head, _skin, 5, 0.7)
	# grey hair only at the temples, shiny scalp
	for sd in [-1.0, 1.0]:
		Vec.cel(ci, Vec.path(Vector2(sd * 34, -6)).quad(Vector2(sd * 38, -30), Vector2(sd * 24, -42)).quad(Vector2(sd * 26, -22), Vector2(sd * 26, -4)).done(), _hair, 3, 0.5)
	ci.draw_line(Vector2(-14, -40), Vector2(6, -46), Color(1, 1, 1, 0.6), 5, true)
	# round glasses, calm eyes, thin brows
	for sd in [-1.0, 1.0]:
		var c := Vector2(sd * 14, -4)
		ci.draw_circle(c, 11, Color(0.85, 0.95, 1.0, 0.35), true, -1.0, true)
		ci.draw_circle(c + Vector2(0, 1), 3.5, Head.INK, true, -1.0, true)
		ci.draw_arc(c, 11, 0, TAU, 24, Head.INK, 3.5, true)
		ci.draw_line(c + Vector2(-9, -18), c + Vector2(9, -20 + sd * 1.5), Color("#6f6c76"), 3.5, true)
	ci.draw_line(Vector2(-3, -4), Vector2(3, -4), Head.INK, 3, true)
	Vec.cel(ci, Vec.path(Vector2(1, -2)).quad(Vector2(10, 14), Vector2(4, 18)).quad(Vector2(-4, 19), Vector2(-6, 14)).done(), _skin, 3, 0.4, 0.0)
	if _head.key != null and int(_head.key) > 0:
		var o := Vec.ellipse(Vector2(0, 33), Vector2(9, 4.0 + 3.0 * int(_head.key)))
		Vec.fill(ci, o, Color(0.32, 0.05, 0.1))
		Vec.outline(ci, o, Head.INK, 3)
	else:
		ci.draw_line(Vector2(-9, 33), Vector2(9, 32), Head.INK, 3.5, true)


## Arm angles per mode. The counting arm (screen left, toward the ring centre) rises, then
## chops down to point at the floor on each count.
func _paint_arms(ci: CanvasItem) -> void:
	for sd in [-1.0, 1.0]:
		var a1: float
		var a2: float
		if mode == "stop":
			var w := sin(time * 9.0)
			# waving the fight off: forearms scissoring open and shut in front of the waist
			a1 = PI / 2 - sd * (0.75 + 0.35 * w)
			a2 = sd * (1.9 + 0.5 * w)
		elif mode == "count" and sd < 0:
			# 0 = arm raised, 1 = chopped down: the chop lands on the count, the arm stays down a
			# moment, then rises again in anticipation of the next one (counts are a second apart)
			var k := 0.0
			if since < 0.16: k = BoxAnimator.curve("in", since / 0.16)
			elif since < 0.5: k = 1.0
			elif since < 0.9: k = 1.0 - BoxAnimator.curve("inout", (since - 0.5) / 0.4)
			a1 = lerpf(-PI / 2 - 0.5, PI * 0.72, k)
			a2 = lerpf(-0.4, 0.1, k)
		elif mode == "count":
			a1 = PI / 2 - 0.3  # other hand on the hip
			a2 = 2.0
		else:
			a1 = PI / 2 + sd * 0.12 + sin(time * 2.0) * 0.04
			a2 = -sd * 0.2
		var s := Vector2(sd * 76, -200)
		var e := s + Vector2(cos(a1), sin(a1)) * 82
		var h := e + Vector2(cos(a1 + a2), sin(a1 + a2)) * 76
		Vec.cel(ci, Vec.limb(e, h, 18, 15, 3), _skin, 4, 0.6)
		Vec.cel(ci, Vec.limb(s, e, 27, 22, 3), _shirt, 4.5, 0.6)
		# rolled-up sleeve
		Vec.cel(ci, Vec.limb(e - (e - s).normalized() * 6, e + (e - s).normalized() * 8, 23, 22), _shirt, 4, 0.3)
		Vec.cel(ci, Vec.ellipse(h, Vector2(15, 15)), _skin, 3.5, 0.5)
		if mode == "count" and sd < 0:
			# pointing finger
			var d := (h - e).normalized()
			ci.draw_line(h, h + d * 22, Head.INK, 11, true)
			ci.draw_line(h, h + d * 22, _skin.base, 6, true)
