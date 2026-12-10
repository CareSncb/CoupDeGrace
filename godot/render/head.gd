class_name Head
extends RefCounted
## Head, face and hair of a boxer, cartoon style. The face reads a "face" dictionary from the pose:
##   eyes: open | narrow | wide | closed | squeeze | happy | dizzy | x
##   lid (0..1 upper lid droop), brow (-1..1, +1 = angry inner brows down), browIn (0..1 worried inner raise),
##   mouth: flat | smirk | grin | grit | shout | open | ouch | pant | wobble | frown | smile
##   look (-1..1 gaze), pupil (size factor), sweat (0..1), blush (0..1), damage (0..1 bruising), stars (bool)

const INK := Color(0.1, 0.05, 0.09)


## Where the head sits in the body's frame (position, tilt, size, squish on impacts).
static func xform(pose: Dictionary, look: Dictionary) -> Transform2D:
	var hs: float = float(look.get("headScale", 1.2)) * 1.02
	var sq: float = clampf(float(pose.get("squish", 0.0)), -0.3, 0.3)
	var pos := Vector2(float(pose.get("headX", 0.0)), -300.0 + float(pose.get("headY", 0.0)) + float(pose.get("crouch", 0.0)) * 0.5)
	return Transform2D(float(pose.get("headRot", 0.0)), Vector2(hs * (1 + sq), hs * (1 - sq * 0.6)), 0.0, pos)


## Draws the head in its own frame (origin at the face centre); the caller places it with xform().
static func draw(ci: CanvasItem, pose: Dictionary, look: Dictionary, skin: Dictionary, hair: Dictionary, back: bool) -> void:
	var face: Dictionary = pose.get("face", {})
	var st: String = look.get("hairStyle", "short")
	if not back: _hair_back(ci, st, hair, pose)
	# ears
	for sd in [-1.0, 1.0]:
		var ear := Vec.ellipse(Vector2(sd * 43, 2), Vector2(7, 13), sd * 0.2)
		Vec.cel(ci, ear, skin, 4, 0.6, 0.4)
		if not back: Vec.stroke(ci, Vec.path(Vector2(sd * 44, -4)).quad(Vector2(sd * 49, 6), Vector2(sd * 44, 14)).done(), skin.deep, 2.5)
	var shape := _head_shape(String(look.get("jaw", "square")))
	Vec.cel(ci, shape, skin, 5.5, 0.75)
	var flash: float = float(pose.get("flash", 0.0))
	if flash > 0: Vec.fill(ci, shape, Color(1, 0.3, 0.25, flash * 0.5))
	if back:
		_hair_back_view(ci, st, hair, shape)
		return
	_face(ci, face, look, skin, pose)
	_hair_front(ci, st, hair)
	_accessories(ci, look, skin, hair, face)
	if face.get("stars", false): _stars(ci, float(pose.get("time", 0.0)))


static func _head_shape(jaw: String) -> PackedVector2Array:
	match jaw:
		"round":
			return Vec.path(Vector2(-41, -12)).cubic(Vector2(-43, -64), Vector2(43, -64), Vector2(41, -12)).line(Vector2(40, 18)).quad(Vector2(34, 44), Vector2(10, 58)).quad(Vector2(0, 62), Vector2(-10, 58)).quad(Vector2(-34, 44), Vector2(-40, 18)).line(Vector2(-41, -12)).done()
		"long":
			return Vec.path(Vector2(-37, -14)).cubic(Vector2(-39, -66), Vector2(39, -66), Vector2(37, -14)).line(Vector2(36, 24)).line(Vector2(24, 52)).line(Vector2(6, 70)).line(Vector2(-6, 70)).line(Vector2(-24, 52)).line(Vector2(-36, 24)).line(Vector2(-37, -14)).done()
	# square jaw, shōnen style: straight cheeks, a hard jaw corner, a short pointed chin
	return Vec.path(Vector2(-42, -12)).cubic(Vector2(-44, -62), Vector2(44, -62), Vector2(42, -12)).line(Vector2(41, 20)).line(Vector2(34, 42)).line(Vector2(14, 58)).line(Vector2(0, 62)).line(Vector2(-14, 58)).line(Vector2(-34, 42)).line(Vector2(-41, 20)).line(Vector2(-42, -12)).done()


static func _face(ci: CanvasItem, F: Dictionary, look: Dictionary, skin: Dictionary, pose: Dictionary) -> void:
	var eyes: String = F.get("eyes", "open")
	var brow: float = F.get("brow", 0.0)
	var brow_in: float = F.get("browIn", 0.0)
	var lid: float = F.get("lid", 0.25)
	var gaze: float = F.get("look", 0.0)
	var dmg: float = F.get("damage", 0.0)
	# cheek and chin shading
	var blush: float = F.get("blush", 0.0)
	if blush > 0:
		for sd in [-1.0, 1.0]: Vec.fill(ci, Vec.ellipse(Vector2(sd * 27, 18), Vector2(12, 7)), Color(1, 0.35, 0.35, 0.35 * blush))
	# bruising builds with damage: swollen brow and cheek
	if dmg > 0.15:
		var a := clampf((dmg - 0.15) / 0.85, 0.0, 1.0)
		Vec.fill(ci, Vec.ellipse(Vector2(24, -14), Vector2(15 * (0.6 + a * 0.5), 10)), Color(0.55, 0.2, 0.45, 0.45 * a))
		Vec.fill(ci, Vec.ellipse(Vector2(-26, 22), Vector2(12, 8 * (0.6 + a * 0.6))), Color(0.85, 0.25, 0.25, 0.4 * a))
	var acc: Array = look.get("acc", [])
	if acc.has("mask"):
		# domino mask: drawn before the eyes so they show through
		var mk := Vec.path(Vector2(-46, -14)).cubic(Vector2(-40, -36), Vector2(-14, -30), Vector2(0, -20)).cubic(Vector2(14, -30), Vector2(40, -36), Vector2(46, -14)) \
			.cubic(Vector2(44, 6), Vector2(20, 10), Vector2(4, 0)).quad(Vector2(0, -4), Vector2(-4, 0)).cubic(Vector2(-20, 10), Vector2(-44, 6), Vector2(-46, -14)).done()
		Vec.cel(ci, mk, Vec.pal(Color.html(look.get("shorts", "#111111")).lightened(0.08)), 4, 0.5)
	# shōnen cheekbones: a short hard stroke under each eye
	for sd in [-1.0, 1.0]:
		Vec.taper(ci, PackedVector2Array([Vector2(sd * 24, 12), Vector2(sd * 31, 8), Vector2(sd * 36, 2)]), 3.5, skin.deep, 0.3, 0.3)
	# the fringe throws a hard shadow on the forehead
	if String(look.get("hairStyle", "short")) not in ["bald", "buzz"]:
		var band := PackedVector2Array([Vector2(-50, -60), Vector2(50, -60), Vector2(50, -30)])
		for i in 9: band.append(Vector2(44 - i * 11, -30 + (8.0 if i % 2 == 0 else 0.0)))
		band.append(Vector2(-50, -30))
		for q in Geometry2D.intersect_polygons(_head_shape(String(look.get("jaw", "square"))), band):
			Vec.fill(ci, q, skin.shade)
	# eyes
	var eye_col := Color.html(look.get("eyes", "#2a1d14"))
	for sd in [-1.0, 1.0]:
		var ex := Vector2(sd * 20, -7)
		_eye(ci, ex, sd, eyes, lid, gaze, eye_col, skin, float(F.get("pupil", 1.0)), float(pose.get("time", 0.0)))
	if look.has("top") and not (eyes in ["x", "dizzy"]):
		# lashes at the outer corners
		for sd in [-1.0, 1.0]:
			var ec := Vector2(sd * 18, -8)
			Vec.stroke(ci, PackedVector2Array([ec + Vector2(sd * 12, -3), ec + Vector2(sd * 20, -10)]), INK, 3.5)
			Vec.stroke(ci, PackedVector2Array([ec + Vector2(sd * 9, -8), ec + Vector2(sd * 14, -16)]), INK, 3)
	# brows: thick wedges; brow > 0 pulls the inner ends down (anger), browIn raises them (worry, pain)
	var bc := Color.html(look.get("hair", "#222222"))
	var arched := 6.0 if look.get("brows", "") == "arched" else 0.0
	for sd in [-1.0, 1.0]:
		var inner_y := -26.0 + brow * 8.0 - brow_in * 9.0
		var outer_y := -32.0 - arched - brow * 4.0 + brow_in * 5.0
		var b := Vec.path(Vector2(sd * 5, inner_y + 3)).quad(Vector2(sd * 20, outer_y - 6), Vector2(sd * 40, outer_y + 4)).done()
		Vec.taper(ci, b, 11.0, Vec.INK, 0.1, 0.6)
		Vec.taper(ci, Vec.translated(b, Vector2(0, 1.5)), 6.0, bc.lightened(0.1), 0.1, 0.6)
	_nose(ci, String(look.get("nose", "")), skin)
	var mouth := String(F.get("mouth", "flat"))
	if look.has("top") and mouth in ["flat", "smirk", "smile", "frown"]:
		Vec.fill(ci, Vec.ellipse(Vector2(1, 39), Vector2(12, 6)), Color.html(look.get("lips", "#b5525a")))
	_mouth(ci, mouth, skin, float(pose.get("jaw", 0.0)), float(pose.get("time", 0.0)))
	if look.get("moustache", false): _moustache(ci, Color.html(look.get("hair", "#222")))
	var sweat: float = F.get("sweat", 0.0)
	if sweat > 0.05:
		var tt: float = pose.get("time", 0.0)
		for i in 2:
			var y := -40.0 + fmod(tt * 40.0 + i * 37.0, 60.0)
			var d := Vec.path(Vector2(40 - i * 84, y - 9)).quad(Vector2(46 - i * 84, y + 4), Vector2(40 - i * 84, y + 6)).quad(Vector2(34 - i * 84, y + 4), Vector2(40 - i * 84, y - 9)).done()
			Vec.fill(ci, d, Color(0.75, 0.92, 1.0, 0.85 * sweat))
			Vec.outline(ci, d, Color(0.2, 0.4, 0.6, 0.6 * sweat), 1.5)


static func _eye(ci: CanvasItem, c: Vector2, sd: float, kind: String, lid: float, gaze: float, col: Color, skin: Dictionary, pupil: float, time: float) -> void:
	match kind:
		"closed":
			Vec.taper(ci, Vec.path(c + Vector2(-14, 0)).quad(c + Vector2(0, 7), c + Vector2(14, -1)).done(), 5.5)
			return
		"squeeze":
			Vec.taper(ci, PackedVector2Array([c + Vector2(-14 * sd, -8), c + Vector2(5 * sd, 0), c + Vector2(-14 * sd, 8)]), 5.5, Vec.INK, 0.3, 0.3)
			return
		"happy":
			Vec.taper(ci, Vec.path(c + Vector2(-14, 4)).quad(c + Vector2(0, -11), c + Vector2(14, 4)).done(), 6)
			return
		"x":
			Vec.taper(ci, PackedVector2Array([c + Vector2(-10, -10), c + Vector2(10, 10)]), 6)
			Vec.taper(ci, PackedVector2Array([c + Vector2(10, -10), c + Vector2(-10, 10)]), 6)
			return
	# shōnen eye: a sharp almond, flat upper lid slanting down toward the nose, big iris
	var h := 9.0
	if kind == "narrow": h = 6.5
	elif kind == "wide": h = 13.0
	h *= 1.15
	var inner := c + Vector2(-sd * 17, 3)
	var outer := c + Vector2(sd * 18, -4)
	var upper := Vec.path(inner).quad(c + Vector2(sd * 2, -h * 1.8), outer).done()
	var white := Vec.path(inner).quad(c + Vector2(sd * 2, -h * 1.8), outer).quad(c + Vector2(0, h * 1.15), inner).done()
	Vec.fill(ci, white, Color(1, 0.99, 0.96))
	if kind == "dizzy":
		var sp := PackedVector2Array()
		for k in 18:
			var a := k * 0.8 + time * 9.0 * sd
			sp.append(c + Vector2(cos(a), sin(a)) * k * 0.6)
		Vec.stroke(ci, sp, Vec.INK, 2.5)
	else:
		var ri := (9.5 if kind != "wide" else 5.5) * pupil
		var pc := c + Vector2(gaze * 4.0, 0.5)
		var iris := Vec.ellipse(pc, Vector2(ri * 0.88, ri))
		for q in Geometry2D.intersect_polygons(white, iris): Vec.fill(ci, q, col)
		# darker top of the iris under the lid's shadow
		for q in Geometry2D.intersect_polygons(white, Geometry2D.intersect_polygons(iris, Vec.translated(iris, Vector2(0, -ri * 0.9)))[0] if Geometry2D.intersect_polygons(iris, Vec.translated(iris, Vector2(0, -ri * 0.9))).size() else PackedVector2Array()):
			Vec.fill(ci, q, col.darkened(0.55))
		for q in Geometry2D.intersect_polygons(white, Vec.ellipse(pc, Vector2(ri * 0.42, ri * 0.5))): Vec.fill(ci, q, Vec.INK)
		ci.draw_circle(pc + Vector2(-ri * 0.35, -ri * 0.4), ri * 0.3, Color.WHITE, true, -1.0, true)
		ci.draw_circle(pc + Vector2(ri * 0.35, ri * 0.35), ri * 0.14, Color.WHITE, true, -1.0, true)
	if lid > 0.02:
		var ly := -h * 1.8 * (1.0 - minf(lid, 0.5) * 1.2)
		var lid_poly := Vec.path(c + Vector2(-18, 4)).line(c + Vector2(-18, -h * 2.2)).line(c + Vector2(18, -h * 2.2)).line(c + Vector2(18, 4)).quad(c + Vector2(0, ly), c + Vector2(-18, 4)).done()
		for q in Geometry2D.intersect_polygons(white, lid_poly): Vec.fill(ci, q, skin.shade)
	# heavy upper lash line with a flick at the outer corner, a fine lower line at the outer half
	var lash := upper.duplicate()
	if lid > 0.02:
		lash = Vec.path(inner).quad(c + Vector2(sd * 2, -h * 1.8 * (1.0 - minf(lid, 0.5) * 1.2) * 0.9), outer).done()
	lash.append(outer + Vector2(sd * 7, -5))
	Vec.taper(ci, lash, 6.5, Vec.INK, 0.35, 0.1)
	Vec.taper(ci, Vec.path(c + Vector2(sd * 2, h * 0.6)).quad(c + Vector2(sd * 10, h * 0.55), outer + Vector2(sd * 2, 1)).done(), 2.5, Vec.INK, 0.5, 0.2)


static func _mouth(ci: CanvasItem, kind: String, skin: Dictionary, jaw: float, time: float) -> void:
	var m := Vector2(0, 38)
	var dark := Color(0.32, 0.05, 0.1)
	var tongue := Color(0.86, 0.33, 0.38)
	match kind:
		"smirk":
			Vec.taper(ci, Vec.path(m + Vector2(-14, 2)).quad(m + Vector2(4, 7), m + Vector2(17, -7)).done(), 5.5)
		"smile":
			Vec.taper(ci, Vec.path(m + Vector2(-16, -3)).quad(m + Vector2(0, 9), m + Vector2(16, -3)).done(), 5.5)
		"frown":
			Vec.taper(ci, Vec.path(m + Vector2(-14, 5)).quad(m + Vector2(0, -6), m + Vector2(14, 5)).done(), 5.5)
		"grin":
			var g := Vec.path(m + Vector2(-19, -6)).quad(m + Vector2(0, 16), m + Vector2(19, -6)).quad(m + Vector2(0, -2), m + Vector2(-19, -6)).done()
			Vec.fill(ci, g, Color.WHITE)
			Vec.outline(ci, g, INK, 3.5)
			Vec.stroke(ci, PackedVector2Array([m + Vector2(-15, -1), m + Vector2(15, -1)]), INK, 2)
		"grit":
			var r := Vec.path(m + Vector2(-17, -7)).line(m + Vector2(17, -7)).quad(m + Vector2(19, 0), m + Vector2(17, 7)).line(m + Vector2(-17, 7)).quad(m + Vector2(-19, 0), m + Vector2(-17, -7)).done()
			Vec.fill(ci, r, Color.WHITE)
			Vec.stroke(ci, PackedVector2Array([m + Vector2(-17, 0), m + Vector2(17, 0)]), INK, 2)
			for x in [-9.0, -3.0, 3.0, 9.0]: Vec.stroke(ci, PackedVector2Array([m + Vector2(x, -7), m + Vector2(x, 7)]), INK, 1.5)
			Vec.outline(ci, r, INK, 3.5)
		"shout", "open", "pant", "ouch":
			var w := 15.0
			var h := 11.0 + jaw * 8.0
			if kind == "shout": w = 20.0; h = 18.0 + jaw * 6.0
			if kind == "pant": h = 8.0 + sin(time * 9.0) * 3.0 + jaw * 6.0; w = 12.0
			var o := Vec.ellipse(m + Vector2(0, h * 0.25), Vector2(w, h))
			if kind == "ouch":
				o = Vec.path(m + Vector2(-18, -2)).quad(m + Vector2(-6, -12), m + Vector2(4, -4)).quad(m + Vector2(14, -10), m + Vector2(19, 3)).quad(m + Vector2(2, 15), m + Vector2(-18, -2)).done()
			Vec.fill(ci, o, dark)
			if kind == "shout" or kind == "ouch":
				var teeth := Geometry2D.intersect_polygons(o, Vec.ellipse(m + Vector2(0, -h * 0.9), Vector2(w * 1.2, h * 0.6)))
				for t in teeth: Vec.fill(ci, t, Color.WHITE)
			var tg := Geometry2D.intersect_polygons(o, Vec.ellipse(m + Vector2(0, h * 0.95), Vector2(w * 0.7, h * 0.5)))
			for t in tg: Vec.fill(ci, t, tongue)
			Vec.outline(ci, o, INK, 3.5)
		"wobble":
			var pts := PackedVector2Array()
			for i in 9: pts.append(m + Vector2(-16 + i * 4, sin(i * 1.4 + time * 8.0) * 3.0))
			Vec.stroke(ci, pts, INK, 3.5)
		_:
			Vec.taper(ci, PackedVector2Array([m + Vector2(-14, 1), m + Vector2(0, -1), m + Vector2(14, 1)]), 5.0)
			Vec.taper(ci, PackedVector2Array([m + Vector2(-6, 9), m + Vector2(6, 9)]), 2.5, skin.deep)


static func _moustache(ci: CanvasItem, col: Color) -> void:
	# handlebar moustache, curled tips
	for sd in [-1.0, 1.0]:
		var p := Vec.path(Vector2(0, 25)).cubic(Vector2(sd * 14, 16), Vector2(sd * 30, 22), Vector2(sd * 36, 12)) \
			.cubic(Vector2(sd * 41, 4), Vector2(sd * 49, 10), Vector2(sd * 42, 20)).cubic(Vector2(sd * 32, 32), Vector2(sd * 12, 31), Vector2(0, 30)).done()
		Vec.cel(ci, p, Vec.pal(col), 3, 0.5, 0.4)


static func _hair_back(ci: CanvasItem, st: String, hair: Dictionary, pose: Dictionary) -> void:
	match st:
		"long":
			# two heavy locks falling past the jaw on each side
			for sd in [-1.0, 1.0]:
				var lock := Vec.path(Vector2(sd * 30, -50)).cubic(Vector2(sd * 66, -40), Vector2(sd * 72, 40), Vector2(sd * 64, 100)) 					.line(Vector2(sd * 56, 82)).line(Vector2(sd * 50, 104)).line(Vector2(sd * 44, 84)).line(Vector2(sd * 36, 96)).cubic(Vector2(sd * 46, 40), Vector2(sd * 42, -10), Vector2(sd * 30, -50)).done()
				Vec.cel(ci, lock, hair, 5, 0.6)
				for k in 2:
					Vec.taper(ci, Vec.path(Vector2(sd * (46 + k * 10), -10)).quad(Vector2(sd * (56 + k * 6), 40), Vector2(sd * (50 + k * 8), 84)).done(), 2.5, Vec.INK, 0.4, 0.4)
		"ponytail":
			var sw := sin(float(pose.get("time", 0.0)) * 6.0) * 8.0 + float(pose.get("headX", 0.0)) * 0.5
			Vec.cel(ci, Vec.path(Vector2(30, -42)).cubic(Vector2(80 + sw, -52), Vector2(92 + sw, 30), Vector2(60 + sw, 74)).cubic(Vector2(66 + sw, 22), Vector2(56, -10), Vector2(24, -26)).done(), hair, 4.5, 0.6)
		"bun":
			Vec.cel(ci, Vec.ellipse(Vector2(0, -66), Vector2(24, 22)), hair, 4.5, 0.8)
		"afro":
			Vec.cel(ci, Vec.ellipse(Vector2(0, -26), Vector2(70, 68)), hair, 5, 0.8)


static func _hair_front(ci: CanvasItem, st: String, hair: Dictionary) -> void:
	match st:
		"slick":
			# slicked back, sharp centre part, glossy band
			var hp := Vec.path(Vector2(-44, -4)).cubic(Vector2(-52, -60), Vector2(-10, -74), Vector2(2, -60)).cubic(Vector2(10, -74), Vector2(52, -62), Vector2(44, -4)) \
				.cubic(Vector2(38, -32), Vector2(22, -42), Vector2(4, -40)).cubic(Vector2(-14, -42), Vector2(-36, -32), Vector2(-44, -4)).done()
			Vec.cel(ci, hp, hair, 4.5, 0.8)
			Vec.stroke(ci, Vec.path(Vector2(-30, -44)).quad(Vector2(-14, -60), Vector2(-2, -58)).done(), Color(1, 1, 1, 0.55), 4)
			Vec.stroke(ci, Vec.path(Vector2(14, -58)).quad(Vector2(28, -56), Vector2(36, -42)).done(), Color(1, 1, 1, 0.4), 3)
			Vec.stroke(ci, PackedVector2Array([Vector2(2, -62), Vector2(2, -44)]), hair.line, 2.5)
		"bald":
			Vec.stroke(ci, Vec.path(Vector2(-30, -40)).quad(Vector2(-16, -54), Vector2(4, -54)).done(), Color(1, 1, 1, 0.55), 5)
		"buzz":
			var b := Vec.path(Vector2(-42, -8)).cubic(Vector2(-46, -60), Vector2(46, -60), Vector2(42, -8)).cubic(Vector2(30, -30), Vector2(-30, -30), Vector2(-42, -8)).done()
			var hc: Color = hair.base
			hc.a = 0.8
			Vec.fill(ci, b, hc)
			Vec.outline(ci, b, hair.line, 2.5)
		"mohawk":
			var m := Vec.path(Vector2(-14, -42))
			for i in 5:
				var x := -14.0 + i * 7.0
				m.line(Vector2(x + 3, -100 + absf(i - 2) * 9)).line(Vector2(x + 7, -48))
			Vec.cel(ci, m.line(Vector2(14, -42)).done(), hair, 4, 0.6)
		"afro":
			Vec.cel(ci, Vec.path(Vector2(-52, -8)).cubic(Vector2(-62, -84), Vector2(62, -84), Vector2(52, -8)).cubic(Vector2(30, -38), Vector2(-30, -38), Vector2(-52, -8)).done(), hair, 4.5, 0.6)
		"bun", "ponytail", "long":
			Vec.cel(ci, Vec.path(Vector2(-44, 0)).cubic(Vector2(-50, -62), Vector2(50, -62), Vector2(44, 0)).cubic(Vector2(36, -28), Vector2(8, -36), Vector2(0, -32)).cubic(Vector2(-8, -36), Vector2(-36, -28), Vector2(-44, 0)).done(), hair, 4.5, 0.7)
		_:
			_spiky(ci, hair)


## Shōnen hair: spiky locks on top, a jagged fringe over the forehead, a glossy band.
static func _spiky(ci: CanvasItem, hair: Dictionary) -> void:
	var pts := PackedVector2Array()
	var c := Vector2(0, -14)
	# top silhouette: spikes from the left temple over to the right one
	for i in 13:
		var a := lerpf(PI * 1.02, PI * 1.98, i / 12.0)
		var r := 50.0 if i % 2 == 0 else 72.0 - absf(i - 6) * 1.5
		var lean := Vector2(-6.0 if i < 6 else 6.0, -4.0) if i % 2 == 1 else Vector2.ZERO
		pts.append(c + Vector2.from_angle(a) * Vector2(r, r * 0.95) + lean)
	pts.append(Vector2(48, -2))
	# fringe: jagged locks falling over the forehead, right to left
	var fringe := [Vector2(40, -16), Vector2(30, -34), Vector2(22, -12), Vector2(10, -32), Vector2(2, -8), Vector2(-8, -32), Vector2(-18, -14), Vector2(-28, -34), Vector2(-38, -18)]
	for q in fringe: pts.append(q)
	pts.append(Vector2(-48, -2))
	Vec.cel(ci, pts, hair, 4.5, 0.8)
	# glossy band ("angel ring") across the crown
	var hl: Color = hair.light.lightened(0.25)
	hl.a = 0.8
	for k in 4:
		var x := -30.0 + k * 16.0
		Vec.taper(ci, PackedVector2Array([Vector2(x, -52 + absf(k - 1.5) * 3), Vector2(x + 8, -48 + absf(k - 1.5) * 3)]), 4.5, hl, 0.4, 0.4)
	# strand lines inside the locks
	for q in [Vector2(-30, -30), Vector2(-6, -30), Vector2(18, -30)]:
		Vec.taper(ci, PackedVector2Array([q + Vector2(0, -26), q + Vector2(2, -12), q]), 2.5, Vec.INK, 0.3, 0.6)


static func _hair_back_view(ci: CanvasItem, st: String, hair: Dictionary, head: PackedVector2Array) -> void:
	if st == "short" or st == "spiky":
		# seen from behind, shōnen hair: spikes over the crown, jagged locks down to the nape
		var pts := PackedVector2Array()
		var c := Vector2(0, -12)
		for i in 15:
			var a := lerpf(PI * 0.98, PI * 2.02, i / 14.0)
			var r := 50.0 if i % 2 == 0 else 74.0 - absf(i - 7) * 2.0
			pts.append(c + Vector2.from_angle(a) * Vector2(r, r * 0.95) + (Vector2((i - 7) * 1.5, 0) if i % 2 == 1 else Vector2.ZERO))
		for q in [Vector2(52, 10), Vector2(40, 30), Vector2(34, 12), Vector2(20, 36), Vector2(10, 14), Vector2(0, 40), Vector2(-10, 14), Vector2(-20, 36), Vector2(-34, 12), Vector2(-40, 30), Vector2(-52, 10)]:
			pts.append(q)
		Vec.cel(ci, pts, hair, 5, 0.8)
		var hl: Color = hair.light.lightened(0.2)
		hl.a = 0.7
		for k in 4:
			Vec.taper(ci, PackedVector2Array([Vector2(-34 + k * 18, -44 + absf(k - 1.5) * 4), Vector2(-26 + k * 18, -40 + absf(k - 1.5) * 4)]), 4.5, hl, 0.4, 0.4)
		for q in [Vector2(-28, 20), Vector2(-8, 24), Vector2(14, 22), Vector2(30, 16)]:
			Vec.taper(ci, PackedVector2Array([q + Vector2(0, -40), q + Vector2(1, -20), q]), 2.5, Vec.INK, 0.3, 0.6)
		return
	# seen from behind: hair covers the upper back of the skull
	var cap := Vec.path(Vector2(-60, -80)).line(Vector2(60, -80)).line(Vector2(60, 26)).quad(Vector2(0, 14), Vector2(-60, 26)).done()
	for p in Geometry2D.intersect_polygons(head, cap):
		Vec.cel(ci, p, hair, 0.0, 0.7)
	Vec.outline(ci, head, Color(0.1, 0.05, 0.09), 5.5)


static func _accessories(ci: CanvasItem, look: Dictionary, skin: Dictionary, hair: Dictionary, face: Dictionary) -> void:
	var acc: Array = look.get("acc", [])
	if acc.has("beard"):
		Vec.cel(ci, Vec.path(Vector2(-40, 4)).cubic(Vector2(-42, 52), Vector2(-16, 66), Vector2(0, 66)).cubic(Vector2(16, 66), Vector2(42, 52), Vector2(40, 4)).cubic(Vector2(30, 32), Vector2(18, 28), Vector2(0, 28)).cubic(Vector2(-18, 28), Vector2(-30, 32), Vector2(-40, 4)).done(), hair, 4, 0.6)
	if acc.has("headband"):
		var trim := Vec.pal(Color.html(look.get("trim", "#ffffff")))
		Vec.cel(ci, Vec.path(Vector2(-45, -32)).quad(Vector2(0, -46), Vector2(45, -32)).line(Vector2(44, -19)).quad(Vector2(0, -33), Vector2(-44, -19)).done(), trim, 3.5, 0.5)
	if acc.has("earrings"):
		for sd in [-1.0, 1.0]: Vec.cel(ci, Vec.ellipse(Vector2(sd * 46, 22), Vector2(5, 5)), Vec.pal(Color("#f2c14e")), 2, 0.5)
	var gold := Vec.pal(Color("#e3b23c"))
	if acc.has("scar"):
		Vec.stroke(ci, PackedVector2Array([Vector2(22, -30), Vector2(30, -8), Vector2(34, 8)]), Color("#7a2a22"), 3.5)
		for k in 3: Vec.stroke(ci, PackedVector2Array([Vector2(21 + k * 4, -20 + k * 11), Vector2(31 + k * 4, -23 + k * 11)]), Color("#7a2a22"), 2.5)
	if acc.has("freckles"):
		for sd in [-1.0, 1.0]:
			for q in [Vector2(20, 10), Vector2(28, 14), Vector2(24, 20), Vector2(33, 8), Vector2(16, 17)]:
				ci.draw_circle(Vector2(q.x * sd, q.y), 2.2, skin.deep, true, -1.0, true)
	if acc.has("monocle"):
		var mc := Vector2(18, -8)
		ci.draw_circle(mc, 15, Color(0.8, 0.95, 1.0, 0.25), true, -1.0, true)
		ci.draw_arc(mc, 15, 0, TAU, 28, INK, 6, true)
		ci.draw_arc(mc, 15, 0, TAU, 28, gold.base, 3, true)
		Vec.stroke(ci, Vec.path(mc + Vector2(12, 10)).quad(Vector2(50, 30), Vector2(40, 70)).done(), gold.base, 2)
	if acc.has("goggles"):
		Vec.cel(ci, Vec.path(Vector2(-47, -40)).quad(Vector2(0, -54), Vector2(47, -40)).line(Vector2(46, -30)).quad(Vector2(0, -44), Vector2(-46, -30)).done(), Vec.pal(Color("#2a2a3a")), 3, 0.4)
		for sd in [-1.0, 1.0]:
			var gcn := Vector2(sd * 17, -44)
			Vec.cel(ci, Vec.ellipse(gcn, Vector2(15, 12)), Vec.pal(Color("#8a8f99")), 3.5, 0.5)
			Vec.fill(ci, Vec.ellipse(gcn, Vector2(10, 8)), Color.html(look.get("hair", "#39e6ff")).lerp(Color.WHITE, 0.2))
			ci.draw_circle(gcn + Vector2(-3, -3), 3, Color.WHITE, true, -1.0, true)
	if acc.has("flower"):
		var fc := Vector2(-38, -42)
		for k in 5:
			var a := k * TAU / 5.0
			Vec.cel(ci, Vec.ellipse(fc + Vector2(cos(a), sin(a)) * 9, Vector2(8, 6), a), Vec.pal(Color("#ff4f7a")), 2.5, 0.4, 0.0)
		ci.draw_circle(fc, 5, Color("#ffd23a"), true, -1.0, true)
	if acc.has("feather"):
		var fp := Vec.path(Vector2(34, -36)).cubic(Vector2(56, -60), Vector2(64, -96), Vector2(52, -128)).cubic(Vector2(40, -100), Vector2(30, -70), Vector2(34, -36)).done()
		Vec.cel(ci, fp, Vec.pal(Color("#c9473b")), 3.5, 0.6)
		Vec.stroke(ci, Vec.path(Vector2(35, -38)).quad(Vector2(50, -80), Vector2(52, -124)).done(), Color(1, 1, 1, 0.6), 2)
	if acc.has("toque"):
		var white := Vec.pal(Color("#f7f3ea"))
		var puff := Vec.ellipse(Vector2(0, -98), Vector2(50, 34))
		for q in [Vector2(-34, -80), Vector2(34, -80), Vector2(0, -122)]:
			puff = Geometry2D.merge_polygons(puff, Vec.ellipse(q, Vector2(28, 26)))[0]
		Vec.cel(ci, puff, white, 4.5, 0.8)
		Vec.cel(ci, Vec.path(Vector2(-40, -72)).line(Vector2(40, -72)).line(Vector2(42, -48)).quad(Vector2(0, -56), Vector2(-42, -48)).done(), white, 4.5, 0.5)
	if acc.has("bandana"):
		var red := Vec.pal(Color("#d8232f"))
		Vec.cel(ci, Vec.path(Vector2(-46, -26)).quad(Vector2(0, -62), Vector2(46, -26)).line(Vector2(45, -14)).quad(Vector2(0, -40), Vector2(-45, -14)).done(), red, 3.5, 0.5)
		Vec.cel(ci, Vec.path(Vector2(40, -22)).line(Vector2(66, -6)).line(Vector2(58, 8)).line(Vector2(38, -10)).done(), red, 3, 0.4)
		for q in [Vector2(-24, -36), Vector2(0, -42), Vector2(24, -36)]: ci.draw_circle(q, 3, Color.WHITE, true, -1.0, true)
	if acc.has("helmet"):
		# a roller-derby helmet with a star
		var hp := Vec.pal(Color("#f4f1e8"))
		Vec.cel(ci, Vec.path(Vector2(-50, -14)).cubic(Vector2(-52, -82), Vector2(52, -82), Vector2(50, -14)).quad(Vector2(0, -34), Vector2(-50, -14)).done(), hp, 4.5, 0.8)
		ci.draw_colored_polygon(Fx.star(Vector2(0, -50), 15, 6, 5, 0.0), Color.html(look.get("trim", "#ff4f9a")))
		Vec.stroke(ci, Vec.path(Vector2(-46, -12)).quad(Vector2(-42, 30), Vector2(-20, 54)).done(), Color(0.2, 0.2, 0.25), 3)
		Vec.stroke(ci, Vec.path(Vector2(46, -12)).quad(Vector2(42, 30), Vector2(20, 54)).done(), Color(0.2, 0.2, 0.25), 3)
	if acc.has("ears"):
		# a headband with two big kangaroo ears
		var fur := Vec.pal(Color.html(look.get("hair", "#c4672e")))
		for sd in [-1.0, 1.0]:
			var ear := Vec.path(Vector2(sd * 22, -50)).quad(Vector2(sd * 46, -110), Vector2(sd * 34, -136)).quad(Vector2(sd * 14, -104), Vector2(sd * 8, -54)).done()
			Vec.cel(ci, ear, fur, 4, 0.6)
			Vec.fill(ci, Vec.path(Vector2(sd * 22, -62)).quad(Vector2(sd * 36, -104), Vector2(sd * 30, -124)).quad(Vector2(sd * 18, -98), Vector2(sd * 15, -64)).done(), Color("#f6b8a8"))
		Vec.cel(ci, Vec.path(Vector2(-44, -38)).quad(Vector2(0, -60), Vector2(44, -38)).line(Vector2(43, -30)).quad(Vector2(0, -52), Vector2(-43, -30)).done(), Vec.pal(Color("#2a2a2a")), 3, 0.4)
	if acc.has("dinohood"):
		# a dinosaur costume hood: the snout over the forehead, teeth, eyes and back spikes
		var green := Vec.pal(Color("#3d9a3a"))
		for k in 5:
			var x := -40.0 + k * 20.0
			Vec.cel(ci, PackedVector2Array([Vector2(x - 12, -58 + absf(x) * 0.2), Vector2(x, -96 + absf(x) * 0.5), Vector2(x + 12, -58 + absf(x) * 0.2)]), Vec.pal(Color("#ffd23a")), 3, 0.4)
		var hood := Vec.path(Vector2(-54, 20)).cubic(Vector2(-60, -70), Vector2(60, -70), Vector2(54, 20)).line(Vector2(46, 22)).cubic(Vector2(46, -40), Vector2(-46, -40), Vector2(-46, 22)).done()
		Vec.cel(ci, hood, green, 4.5, 0.8)
		var snout := Vec.path(Vector2(-40, -30)).cubic(Vector2(-44, -64), Vector2(44, -64), Vector2(40, -30)).quad(Vector2(0, -22), Vector2(-40, -30)).done()
		Vec.cel(ci, snout, green, 4, 0.6)
		for k in 6:
			var x := -30.0 + k * 12.0
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, -28), Vector2(x, -18), Vector2(x + 5, -28)]), Color.WHITE)
		for sd in [-1.0, 1.0]:
			ci.draw_circle(Vector2(sd * 20, -52), 8, Color.WHITE, true, -1.0, true)
			ci.draw_circle(Vector2(sd * 20, -51), 4, INK, true, -1.0, true)
	if acc.has("crown"):
		var cr := Vec.path(Vector2(-34, -58)).line(Vector2(-38, -96)).line(Vector2(-20, -76)).line(Vector2(0, -104)).line(Vector2(20, -76)).line(Vector2(38, -96)).line(Vector2(34, -58)).quad(Vector2(0, -64), Vector2(-34, -58)).done()
		Vec.cel(ci, cr, gold, 4, 0.7)
		for q in [Vector2(-38, -96), Vector2(0, -104), Vector2(38, -96)]: ci.draw_circle(q, 5, Color("#ffe9a8"), true, -1.0, true)
		Vec.cel(ci, Vec.ellipse(Vector2(0, -72), Vector2(7, 6)), Vec.pal(Color("#c21f4a")), 2.5, 0.4)


static func _stars(ci: CanvasItem, time: float) -> void:
	for i in 4:
		var a := time * 3.0 + i * TAU / 4.0
		var c := Vector2(cos(a) * 58, -66 + sin(a) * 12)
		var s := Vec.Path.new()
		for k in 10:
			var r := 11.0 if k % 2 == 0 else 4.5
			var aa := k * PI / 5.0 - PI / 2
			if k == 0: s.move(c + Vector2(cos(aa), sin(aa)) * r)
			else: s.line(c + Vector2(cos(aa), sin(aa)) * r)
		var star := s.done()
		Vec.fill(ci, star, Color(1.0, 0.9, 0.3))
		Vec.outline(ci, star, INK, 2.5)


## Nose shapes: a strong cue to tell faces apart.
static func _nose(ci: CanvasItem, kind: String, skin: Dictionary) -> void:
	# manga noses are mostly shadow: a wedge on the shadow side and a brush line under the tip
	var w := 1.0
	var tip := Vector2(6, 17)
	match kind:
		"button": w = 0.7; tip = Vector2(4, 13)
		"hook": w = 1.1; tip = Vector2(12, 18)
		"broad": w = 1.5
		"sharp": w = 0.8; tip = Vector2(8, 18)
	var wedge := Vec.path(Vector2(2, -8)).quad(Vector2(tip.x + 4 * w, 4), tip + Vector2(2 * w, 2)).line(tip + Vector2(-4 * w, 3)).quad(Vector2(4, 4), Vector2(2, -8)).done()
	Vec.fill(ci, wedge, skin.shade)
	if kind == "hook":
		Vec.taper(ci, Vec.path(Vector2(2, -10)).quad(Vector2(16, 2), tip).done(), 3.5)
	Vec.taper(ci, Vec.path(tip + Vector2(-10 * w, 3)).quad(tip + Vector2(-2, 6), tip + Vector2(5 * w, 1)).done(), 3.5 + w, Vec.INK, 0.3, 0.3)
	ci.draw_circle(tip + Vector2(-7 * w, 1), 2.0 * w, skin.deep, true, -1.0, true)
