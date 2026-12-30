class_name Referee
extends Node2D
## The referee: off stage during the fight, he steps in for knockdowns and leans over the fallen
## boxer. Each count: the arm chops down with a knee dip and a shout, then rises showing the count
## on his fingers (both hands from six), with the number in a speech bubble. He waves the fight
## off on a KO. At nine he kicks the sleeper to try to wake him up. Body and head are cached
## drawings; arms, hands and the kicking leg are redrawn each frame.

## The kick lands (emitted once per kick, for the impact effects).
signal kicked

const IN_X := 1390.0
const OUT_X := 2250.0
const STANDBY_X := 1660.0
const ART_CELL := 400.0
const Y := 700.0
const SCALE := 1.08

var mode := "out"     # out | count | stop
var time := 0.0
var since := 9.0      # seconds since the last count: drives the chopping arm
var talk := 0.0       # mouth open
var n := 0            # last count called
var kick_t := -1.0    # seconds into the wake-up kick (-1: none)
var chicken := false  # the "Arbitre poulet" crazy rule: a big chicken counts instead
var _font: Font
var _x := OUT_X
var _vx := 0.0
var _body: BoxerView.Part
var _head: BoxerView.Part
var _arms: BoxerView.Part
var _art: Sprite2D
var _art_frame := 0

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
	_font = ModernUI.display()
	_art = Sprite2D.new()
	if ResourceLoader.exists("res://assets/hd/referee.webp"):
		_art.texture = load("res://assets/hd/referee.webp")
		_art.region_enabled = true
		_art.region_filter_clip_enabled = true
		_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_art.region_rect = Rect2(0,0,ART_CELL,ART_CELL)
		_art.scale = Vector2.ONE * (570.0/ART_CELL)
		_art.position = Vector2(0,-50)
		_art.visible = false
	add_child(_art)


func _part(f: Callable) -> BoxerView.Part:
	var p := BoxerView.Part.new()
	p.paint = f
	add_child(p)
	return p


func enter() -> void:
	mode = "count"
	n = 0
	since = 9.0


func leave() -> void:
	mode = "out"


## A count; when kick, he kicks the fallen opponent to wake him up.
func count(k := 0, kick := true) -> void:
	since = 0.0
	talk = 1.0
	n = k if k > 0 else n + 1
	if kick: kick_t = 0.0


func stop_fight() -> void:
	mode = "stop"
	talk = 1.0
	kick_t = -1.0


## 0..1: the kicking leg from rest (0) through the wind-up (<0) to fully kicked (1).
func _kick() -> float:
	if kick_t < 0.0: return 0.0
	if kick_t < 0.25: return -BoxAnimator.curve("out", kick_t / 0.25)
	if kick_t < 0.35: return lerpf(-1.0, 1.0, BoxAnimator.curve("in", (kick_t - 0.25) / 0.1))
	if kick_t < 0.6: return 1.0
	return 1.0 - BoxAnimator.curve("inout", minf(1.0, (kick_t - 0.6) / 0.25))


func _process(dt: float) -> void:
	time += dt
	since += dt
	talk = maxf(0.0, talk - dt * 2.5)
	if kick_t >= 0.0:
		var was := kick_t
		kick_t += dt
		if was < 0.35 and kick_t >= 0.35: kicked.emit(); talk = 1.0
		if kick_t > 0.86: kick_t = -1.0
	# walks in and out with a springy step
	var goal := (OUT_X if chicken else STANDBY_X) if mode == "out" else IN_X
	_vx += (900.0 * (goal - _x) - 2.0 * 0.8 * 30.0 * _vx) * dt
	_x += _vx * dt
	visible = _x < 2150.0
	if not visible: return
	var walking := absf(_vx) > 60.0
	# counting: leans over the fallen boxer, dips at the knees on each chop
	var lean := 0.0
	var dip := 0.0
	if mode == "count" and not walking:
		lean = -0.13 - (0.06 * _chop() if n > 0 else 0.0)
		dip = 26.0 * _chop()
	position = Vector2(_x, Y + dip - (absf(sin(time * 12.0)) * 10.0 if walking else 0.0))
	if kick_t >= 0.0: lean += 0.12 * maxf(0.0, _kick()) - 0.05 * maxf(0.0, -_kick())
	rotation = clampf(-_vx * 0.00012, -0.1, 0.1) + lean + (sin(time * 1.3) * 0.015 if not walking else 0.0)
	_body.want(1 if kick_t >= 0.0 else 0)
	_head.want(roundi(talk * 3.0))
	_head.rotation = sin(time * 1.1) * 0.04 + (-0.12 if mode != "out" else 0.0) - 0.1 * _chop()
	_arms.queue_redraw()
	var has_art := _art != null and _art.texture != null and not chicken
	for p in [_body, _head, _arms]: p.visible = not chicken and not has_art
	if _art != null:
		_art.visible = has_art
		if has_art:
			_art_frame = pose_frame(mode,walking,since,n,kick_t)
			_art.region_rect = Rect2(_art_frame%4*ART_CELL,int(_art_frame/4)*ART_CELL,ART_CELL,ART_CELL)
			_art.flip_h = mode == "out" and walking and _vx > 0
			_art.scale = Vector2.ONE*(520.0/ART_CELL if mode == "out" else 600.0/ART_CELL)
			_art.position = Vector2(0,250.0-_art.scale.y*ART_CELL*0.5)
	queue_redraw()


## Pose selection belongs to the referee's real state, not an idle looping animation.
static func pose_frame(state: String, walking: bool, elapsed: float, count_n: int, kick_time: float) -> int:
	if kick_time >= 0.0: return 5 if kick_time < 0.35 else (6 if kick_time < 0.67 else 0)
	if state == "stop": return 7
	if walking: return 1
	if state == "count":
		if count_n == 0: return 2
		if elapsed < 0.30: return 3
		return 4 if count_n > 5 else 2
	return 0


## 0..1: how far the counting arm is chopped down (lands on the count, then rises again).
func _chop() -> float:
	if since < 0.12: return BoxAnimator.curve("in", since / 0.12)
	if since < 0.32: return 1.0
	if since < 0.6: return 1.0 - BoxAnimator.curve("inout", (since - 0.32) / 0.28)
	return 0.0


## The count in a shouted bubble above his head, popping in on each number.
func _draw() -> void:
	if chicken: _draw_chicken()
	if mode != "count" or n <= 0 or since > 0.95: return
	var k := Fx.pop_curve(minf(1.0, since * 3.0))
	var a := 1.0 if since < 0.75 else 1.0 - (since - 0.75) / 0.2
	var c := Vector2(-210, -365)
	draw_set_transform(c, -0.08, Vector2.ONE * k)
	draw_colored_polygon(Fx.star(Vector2.ZERO, 92, 66, 12, 0.2), Color(Head.INK, a))
	draw_colored_polygon(Fx.star(Vector2.ZERO, 82, 58, 12, 0.2), Color(1, 1, 1, a))
	var txt := str(n)
	draw_string_outline(_font, Vector2(-80, 30), txt, HORIZONTAL_ALIGNMENT_CENTER, 160, 92, 10, Color(Head.INK, a))
	draw_string(_font, Vector2(-80, 30), txt, HORIZONTAL_ALIGNMENT_CENTER, 160, 92, Color("#e8242f", a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The chicken referee: it flaps a wing on each count and kicks with a scaly leg.
func _draw_chicken() -> void:
	var white := Vec.pal(Color("#f7f3ea"))
	var yellow := Vec.pal(Color("#f2b81c"))
	var red := Vec.pal(Color("#e0262f"))
	var kick := maxf(0.0, _kick()) if kick_t >= 0.0 else 0.0
	for sd in [-1.0, 1.0]:
		var foot := Vector2(sd * 40 - (kick * 160.0 if sd < 0 else 0.0), 250 - (kick * 120.0 if sd < 0 else 0.0))
		Vec.stroke(self, PackedVector2Array([Vector2(sd * 34, 20), foot]), Head.INK, 16)
		Vec.stroke(self, PackedVector2Array([Vector2(sd * 34, 20), foot]), yellow.base, 9)
		for k in 3: Vec.stroke(self, PackedVector2Array([foot, foot + Vector2.from_angle(PI * (0.85 + k * 0.15) + (0.0 if sd > 0 else 0.3)) * 34]), yellow.base, 7)
	# tail feathers, body, the counting wing
	for k in 3: Vec.cel(self, Vec.ellipse(Vector2(110, -150 + k * 34), Vector2(54, 18), -0.6 + k * 0.25), white, 4, 0.5)
	Vec.cel(self, Vec.ellipse(Vector2(0, -90), Vector2(128, 116)), white, 6, 0.8)
	var wing := -1.1 * _chop() + sin(time * 3.0) * 0.08
	Vec.cel(self, Vec.ellipse(Vector2(-60, -120) + Vector2.from_angle(PI + wing) * 40, Vector2(70, 34), wing), white, 4.5, 0.6)
	# head, comb, wattle, beak, eye
	var h := Vector2(-30, -250)
	Vec.cel(self, Vec.ellipse(h + Vector2(0, 50), Vector2(42, 70)), white, 5, 0.7)
	Vec.cel(self, Vec.ellipse(h, Vector2(56, 52)), white, 5, 0.8)
	for k in 3: Vec.cel(self, Vec.ellipse(h + Vector2(-24 + k * 22, -54 - (k % 2) * 8), Vector2(16, 20)), red, 3.5, 0.5)
	var open := talk * 14.0
	Vec.cel(self, PackedVector2Array([h + Vector2(-46, -6), h + Vector2(-96, 6 - open * 0.3), h + Vector2(-46, 14)]), yellow, 3.5, 0.4)
	Vec.cel(self, PackedVector2Array([h + Vector2(-46, 14), h + Vector2(-84, 18 + open), h + Vector2(-46, 24)]), yellow, 3, 0.4)
	Vec.cel(self, Vec.ellipse(h + Vector2(-50, 40), Vector2(12, 20)), red, 3, 0.4)
	draw_circle(h + Vector2(-22, -10), 11, Color.WHITE, true, -1.0, true)
	draw_circle(h + Vector2(-25, -9), 6, Head.INK, true, -1.0, true)
	# the bow tie, still a referee
	Vec.cel(self, PackedVector2Array([h + Vector2(-20, 104), h + Vector2(-50, 90), h + Vector2(-50, 122), h + Vector2(10, 104), h + Vector2(40, 90), h + Vector2(40, 122)]), Vec.pal(Color("#1c1820")), 3, 0.3)


func _paint_body(ci: CanvasItem) -> void:
	# long legs in black trousers, polished shoes
	# (key 1: the left leg is kicking, drawn with the arms instead)
	for sd in [-1.0, 1.0]:
		if sd < 0 and _body.key != null and int(_body.key) == 1: continue
		Vec.cel(ci, Vec.limb(Vector2(sd * 30, -40), Vector2(sd * 38, 250), 32, 24, 4, 0.4), _black, 5, 0.6)
		_shoe(ci, Vector2(sd * 34, 240), sd, 0.0)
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


## A polished black shoe whose heel sits at heel, toe pointing to side sd, tilted by rot.
func _shoe(ci: CanvasItem, heel: Vector2, sd: float, rot: float) -> void:
	var pts := [Vector2(-18, 0), Vector2(18, 0), Vector2(sd * 40, 10), Vector2(sd * 38, 28), Vector2(-20, 28)]
	var b := Vec.path(heel + (pts[0] as Vector2).rotated(rot)).line(heel + (pts[1] as Vector2).rotated(rot)).quad(heel + (pts[2] as Vector2).rotated(rot), heel + (pts[3] as Vector2).rotated(rot)).line(heel + (pts[4] as Vector2).rotated(rot)).done()
	Vec.cel(ci, b, _black, 4, 0.5)
	ci.draw_line(heel + Vector2(-6, 10).rotated(rot), heel + Vector2(sd * 18, 8).rotated(rot), Color(1, 1, 1, 0.5), 3, true)


## A hand at the wrist w, the forearm pointing along d. kind: relax, point, fist, flat, count
## (shown fingers up: index, middle, ring, little finger, then the thumb). sd: which hand.
func _hand(ci: CanvasItem, w: Vector2, d: Vector2, sd: float, kind: String, shown := 0) -> void:
	const K := 1.55  # hands drawn big, cartoon style, so the count reads from afar
	var nrm := d.orthogonal() * sd
	var c := w + d * 12.0 * K
	# finger lengths: index, middle, ring, little, thumb
	var L: Array
	match kind:
		"point": L = [30.0, 10.0, 10.0, 9.0, 11.0]
		"fist": L = [10.0, 10.0, 10.0, 9.0, 11.0]
		"flat": L = [25.0, 27.0, 25.0, 20.0, 18.0]
		"count":
			L = []
			for f in 5: L.append((26.0 if f < 4 else 19.0) if f < shown else (10.0 if f < 4 else 11.0))
		_: L = [19.0, 21.0, 19.0, 16.0, 15.0]
	var fingers: Array = []
	for f in 4:
		var base := c + (d * 9.0 + nrm * (-9.0 + f * 6.0)) * K
		var ang := d.angle() + sd * (-0.22 + f * 0.15) * (1.6 if kind == "flat" else 1.0)
		fingers.append([base, base + Vector2.from_angle(ang) * float(L[f]) * K, (7.0 - f * 0.6) * K])
	var tb := c + nrm * 12.0 * K
	fingers.append([tb, tb + Vector2.from_angle(d.angle() - sd * 0.95) * float(L[4]) * K, 7.5 * K])
	for fg in fingers:
		ci.draw_line(fg[0], fg[1], Head.INK, float(fg[2]) + 6.0, true)
		ci.draw_circle(fg[1], (float(fg[2]) + 6.0) * 0.5, Head.INK, true, -1.0, true)
	for fg in fingers:
		ci.draw_line(fg[0], fg[1], _skin.base, float(fg[2]), true)
		ci.draw_circle(fg[1], float(fg[2]) * 0.5, _skin.base, true, -1.0, true)
	# the palm on top of the finger roots, with a crease
	var palm := PackedVector2Array()
	for i in 14:
		var a := i * TAU / 14.0
		palm.append(c + (d * cos(a) * 14.0 + nrm * sin(a) * 13.0) * K)
	Vec.cel(ci, palm, _skin, 3.5, 0.5)
	if kind == "fist" or kind == "point":
		for f in 3: ci.draw_line(c + (d * 9.0 + nrm * (-8.0 + f * 6.0)) * K, c + (d * 4.0 + nrm * (-8.0 + f * 6.0)) * K, _skin.shade.darkened(0.2), 2.5, true)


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
	if kick_t >= 0.0:
		# the kicking leg (toward the ring centre): wound back with the knee bent, then snapped out
		var k := _kick()
		var hip := Vector2(-30, -40)
		var t1 := PI / 2 - 0.55 * maxf(0.0, -k) + 1.05 * maxf(0.0, k)
		var t2 := 1.1 * maxf(0.0, -k) - 0.15 * maxf(0.0, k)
		var knee := hip + Vector2.from_angle(t1) * 150.0
		var heel := knee + Vector2.from_angle(t1 + t2) * 142.0
		Vec.cel(ci, Vec.limb(knee, heel, 26, 24, 3), _black, 5, 0.6)
		Vec.cel(ci, Vec.limb(hip, knee, 33, 27, 3), _black, 5, 0.6)
		_shoe(ci, heel, -1.0, t1 + t2 - PI / 2)
	for sd in [-1.0, 1.0]:
		var a1: float
		var a2: float
		if kick_t >= 0.0:
			# arms out for balance
			a1 = PI / 2 + sd * 1.05 - sd * 0.2 * maxf(0.0, _kick())
			a2 = -sd * 0.35
		elif mode == "stop":
			var w := sin(time * 9.0)
			# waving the fight off: forearms scissoring open and shut in front of the waist
			a1 = PI / 2 - sd * (0.75 + 0.35 * w)
			a2 = sd * (1.9 + 0.5 * w)
		elif mode == "count" and sd < 0:
			# 0 = arm raised showing the fingers, 1 = chopped down pointing at the fallen boxer
			var k := _chop()
			a1 = lerpf(-PI / 2 - 0.35, PI * 0.75, k)
			a2 = lerpf(-0.15, 0.15, k)
		elif mode == "count" and n > 5:
			a1 = -PI / 2 + 0.35  # the second hand joins in from six
			a2 = 0.15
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
		var d := (h - e).normalized()
		var kind := "relax"
		var shown := 0
		if kick_t >= 0.0: kind = "flat"
		elif mode == "stop": kind = "flat"
		elif mode == "count" and sd < 0:
			# pointing at the floor on the chop, then the count on his fingers on the way up
			if _chop() > 0.5 or n == 0: kind = "point"
			else: kind = "count"; shown = mini(n, 5)
		elif mode == "count" and n > 5: kind = "count"; shown = n - 5
		elif mode == "count": kind = "fist"  # on the hip
		_hand(ci, h, d, sd, kind, shown)
