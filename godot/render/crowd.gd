class_name Crowd
extends Node2D
## The spectators behind the ring, tier after tier.
##
## Each person is drawn once: shirt and shoulders, neck, a head with ears, eyes and a shaded jaw,
## one of several haircuts (short, long, curly, bun, bald, cap, beanie), sometimes glasses or a
## beard; skin and hair tones are human, shirts are mostly muted with a few fans in the circuit's
## colours. Rows far away are smaller, darker and lost in the hall's haze; the ring lights catch
## the top of every head and shoulder.
##
## Hundreds of people are far too many draw calls to repeat every frame, so each group (and each
## row of seats) is drawn once into its own texture (a SubViewport rendered once) and shown as a
## sprite.
##
## For life, a row is split into small groups that bob on their own rhythm (more when the crowd
## is excited, until they jump), and a live layer per row animates raised fists, clapping hands,
## phones held up, camera flashes and glow sticks. Each live layer sits right after its own row,
## so the row in front still hides the arms behind it.

const SKINS := ["#f3d2b5", "#eac09a", "#ddaa80", "#c99063", "#ad7049", "#8d5838", "#6e4029", "#52301e"]
const HAIRS := ["#16110d", "#2b1d14", "#45301f", "#6a4a2e", "#8d6a40", "#b8925a", "#d9bf86", "#9a3b1e", "#a8a4a0", "#e6e1d8"]
const SHIRTS := ["#2f3b52", "#56606f", "#7a2e2e", "#2e5a3c", "#c8c0ad", "#1e1e24", "#857455", "#3d6b8a", "#a3592c", "#664a78", "#d9d5cc", "#a8323a", "#3a3a40", "#6f7f4f"]
const STYLES := ["short", "short", "short", "long", "curly", "bun", "bald", "cap", "beanie", "long"]
const GROUP_W := 250.0
const BAKE := 1.25  # texture resolution over screen size: stays crisp under the camera's zooms

var theme: Dictionary
var accent := Color.WHITE
var hype := 0.0
var time := 0.0
var _people: Array = []
var _groups := {}   # "row:g" -> Sprite2D of the baked group (bobbing)
var _bases := {}    # "row:g" -> resting position of that sprite
var _offs := {}     # "row:g" -> current bob offset
var _live: Array = []  # per row
var _rows := 0


func setup(th: Dictionary, acc: Color) -> void:
	theme = th
	accent = acc


func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	_rows = int(theme.rows)
	var haze := Color(theme.wall[1])
	var lit: float = float(theme.get("lit", 0.5))
	var fans: Array = [accent, Color(theme.ropes[1]), Color(theme.ropes[0])]
	for row in _rows:
		var depth := row + 5 - _rows          # 0 far .. 4 near, whatever the hall's size
		var y := 262.0 + depth * 60.0
		var s := 0.78 + depth * 0.13
		var slots: Array = []
		var x := -30.0 + r.randf() * 30.0
		while x < 1960.0:
			slots.append(x)
			x += 54.0 * s + r.randf() * 8.0
		_bake(_paint_seats.bind(slots, y, s, row), Rect2(-200, y - 4, 2320, 70 * s))
		for sx in slots:
			if r.randf() < float(theme.gap): continue
			# far rows sink into the haze; the whole crowd sits in the half-light of the house
			var fog := 0.12 + (4 - depth) * 0.11
			var dim := clampf(0.95 - lit * 1.15, 0.0, 0.7)
			var shade := func(c: Color) -> Color: return c.lerp(haze, fog).darkened(dim)
			var shirt := Color(SHIRTS[r.randi() % SHIRTS.size()])
			if r.randf() < 0.14: shirt = fans[r.randi() % fans.size()]
			var style: String = STYLES[r.randi() % STYLES.size()]
			var hair_i := r.randi() % HAIRS.size()
			if hair_i >= 8 and r.randf() < 0.6: hair_i = r.randi() % 6  # grey hair less often
			var p := {
				"x": sx + r.randf() * 6.0 - 3.0, "y": y + r.randf() * 6.0, "row": row, "s": s * (0.92 + r.randf() * 0.14),
				"g": int((sx + 40.0) / GROUP_W),
				"skin": shade.call(Color(SKINS[r.randi() % SKINS.size()])), "hair": shade.call(Color(HAIRS[hair_i])),
				"shirt": shade.call(shirt), "hat": shade.call(Color(SHIRTS[r.randi() % SHIRTS.size()]) if r.randf() < 0.6 else accent),
				"style": style, "glasses": r.randf() < 0.16, "beard": style != "long" and style != "bun" and r.randf() < 0.18,
				"tilt": (r.randf() - 0.5) * 0.12, "look": (r.randf() - 0.5) * 3.0,
				"ph": r.randf() * TAU, "rate": 0.8 + r.randf() * 0.5,
				# what this person does when the fight heats up (0..1: lower reacts sooner)
				"temper": r.randf(),
				"act": _pick_act(r),
				"hue": r.randf(),
				"rim": Color(theme.rim).lerp(Color.WHITE, 0.3), "fog": fog,
			}
			_people.append(p)
		var groups_here := {}
		for p in _people:
			if p.row == row: groups_here[p.g] = true
		var keys := groups_here.keys()
		keys.sort()
		for g in keys:
			var box := Rect2()
			var first := true
			for p in _people:
				if p.row != row or p.g != g: continue
				var b := Rect2(p.x - 40.0 * p.s, p.y - 66.0 * p.s, 80.0 * p.s, 142.0 * p.s)
				box = b if first else box.merge(b)
				first = false
			var key := "%d:%d" % [row, g]
			_groups[key] = _bake(_paint_group.bind(row, g), box)
			_bases[key] = (_groups[key] as Node2D).position
			_offs[key] = Vector2.ZERO
		var live := BoxerView.Part.new()
		live.paint = _paint_live.bind(row)
		add_child(live)
		_live.append(live)


## Draws paint once into a texture covering rect (screen space) and returns the sprite showing it.
func _bake(paint: Callable, rect: Rect2) -> Sprite2D:
	rect = Rect2(rect.position.floor(), rect.size.ceil())
	var vp := SubViewport.new()
	vp.size = Vector2i(ceili(rect.size.x * BAKE), ceili(rect.size.y * BAKE))
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := BoxerView.Part.new()
	painter.paint = paint
	painter.transform = Transform2D(0.0, Vector2(BAKE, BAKE), 0.0, -rect.position * BAKE)
	vp.add_child(painter)
	add_child(vp)
	var spr := Sprite2D.new()
	spr.centered = false
	spr.texture = vp.get_texture()
	spr.position = rect.position
	spr.scale = Vector2.ONE / BAKE
	add_child(spr)
	return spr


func _pick_act(r: RandomNumberGenerator) -> String:
	var k := r.randf()
	if theme.deco == "neon" and k < 0.16: return "stick"
	if k < float(theme.flash) + 0.04: return "phone"
	if k < 0.45: return "fist"
	if k < 0.7: return "clap"
	return "watch"


func _process(dt: float) -> void:
	time += dt
	var speed := 2.6 + hype * 5.0
	for key in _groups:
		var part: Node2D = _groups[key]
		var bits: PackedStringArray = (key as String).split(":")
		var row := int(bits[0])
		var g := int(bits[1])
		var ph := g * 2.39 + row * 1.3
		var sway := sin(time * speed * (0.9 + 0.13 * (g % 3)) + ph)
		var jump := maxf(0.0, hype - 0.55) * 2.2 * absf(sin(time * 7.0 + ph))
		var off := Vector2(sin(time * 0.7 + ph) * 1.5, sway * (1.2 + hype * 4.0) - jump * 14.0)
		_offs[key] = off
		part.position = _bases[key] + off
	for live in _live: live.queue_redraw()


func _bob(p: Dictionary) -> Vector2:
	return _offs.get("%d:%d" % [p.row, p.g], Vector2.ZERO)


# ---------------------------------------------------------------- static drawing

## Seat backs and the edge of the tier: seen between people, and in the empty seats.
func _paint_seats(ci: CanvasItem, slots: Array, y: float, s: float, row: int) -> void:
	var depth := row + 5 - _rows
	var seat := Color(theme.get("seat", "#3a2a22")).lerp(Color(theme.wall[1]), 0.12 + (4 - depth) * 0.11).darkened(0.25)
	for sx in slots:
		var r := Rect2(sx - 22 * s, y + 4 * s, 44 * s, 44 * s)
		ci.draw_rect(r, seat)
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 5 * s)), seat.lightened(0.18))
		ci.draw_rect(r, seat.darkened(0.45), false, 1.5)
	ci.draw_rect(Rect2(-200, y + 48 * s, 2320, 10 * s), Color(theme.wall[0]).darkened(0.2))
	ci.draw_line(Vector2(-200, y + 48 * s), Vector2(2120, y + 48 * s), Color(theme.rim, 0.12), 2)


func _paint_group(ci: CanvasItem, row: int, g: int) -> void:
	for p in _people:
		if p.row == row and p.g == g: _person(ci, p)


## One spectator, origin at the middle of the shoulders, facing the ring.
func _person(ci: CanvasItem, p: Dictionary) -> void:
	var s: float = p.s
	var o := Vector2(p.x, p.y)
	var ink := Color(0.04, 0.02, 0.05, 0.85)
	var lw := maxf(1.2, 1.8 * s)
	var skin: Color = p.skin
	var hair: Color = p.hair
	var shirt: Color = p.shirt
	var T := Transform2D(float(p.tilt), Vector2(s, s), 0.0, o)
	# shoulders and chest: lit from above, darker toward the seat
	var torso := T * Vec.path(Vector2(-31, 72)).line(Vector2(-31, 16)).quad(Vector2(-30, 1), Vector2(-14, -1)).line(Vector2(14, -1)).quad(Vector2(30, 1), Vector2(31, 16)).line(Vector2(31, 72)).done()
	var cols := PackedColorArray()
	for q in torso: cols.append(shirt.lightened(0.12).lerp(shirt.darkened(0.35), clampf((q.y - o.y) / (60.0 * s), 0.0, 1.0)))
	ci.draw_polygon(torso, cols)
	Vec.outline(ci, torso, ink, lw)
	ci.draw_polyline(T * PackedVector2Array([Vector2(-27, 6), Vector2(-14, 1), Vector2(14, 1), Vector2(27, 6)]), Color(p.rim, 0.35 * (1.0 - p.fog)), 2.0 * s, true)
	# collar and neck
	ci.draw_colored_polygon(T * PackedVector2Array([Vector2(-9, -12), Vector2(9, -12), Vector2(10, 2), Vector2(-10, 2)]), skin.darkened(0.25))
	ci.draw_colored_polygon(T * PackedVector2Array([Vector2(-11, -1), Vector2(0, 9), Vector2(11, -1)]), shirt.darkened(0.25))
	var hc := Vector2(0, -30)
	var style: String = p.style
	# hair behind the head
	if style == "long":
		var back := T * Vec.path(Vector2(-17, -34)).quad(Vector2(-22, -6), Vector2(-19, 8)).line(Vector2(19, 8)).quad(Vector2(22, -6), Vector2(17, -34)).done()
		ci.draw_colored_polygon(back, hair.darkened(0.15))
		Vec.outline(ci, back, ink, lw)
	elif style == "curly":
		var puff := T * Vec.ellipse(hc + Vector2(0, -6), Vector2(21, 20), 0.0, 18)
		ci.draw_colored_polygon(puff, hair)
		Vec.outline(ci, puff, ink, lw)
	elif style == "bun":
		var bun := T * Vec.ellipse(hc + Vector2(0, -21), Vector2(8, 7), 0.0, 10)
		ci.draw_colored_polygon(bun, hair)
		Vec.outline(ci, bun, ink, lw)
	# ears and head
	for sd in [-1.0, 1.0]:
		var ear := T * Vec.ellipse(hc + Vector2(sd * 15, 2), Vector2(4, 6), 0.0, 8)
		ci.draw_colored_polygon(ear, skin.darkened(0.12))
	var head := T * Vec.path(hc + Vector2(-15, -2)).cubic(hc + Vector2(-16, -24), hc + Vector2(16, -24), hc + Vector2(15, -2)).cubic(hc + Vector2(15, 12), hc + Vector2(8, 20), hc + Vector2(0, 21)).cubic(hc + Vector2(-8, 20), hc + Vector2(-15, 12), hc + Vector2(-15, -2)).done()
	ci.draw_colored_polygon(head, skin)
	# shading: the jaw and one side turn away from the ring lights
	ci.draw_colored_polygon(T * Vec.path(hc + Vector2(15, -2)).cubic(hc + Vector2(15, 12), hc + Vector2(8, 20), hc + Vector2(0, 21)).quad(hc + Vector2(9, 12), hc + Vector2(15, -2)).done(), skin.darkened(0.22))
	if p.beard:
		ci.draw_colored_polygon(T * Vec.path(hc + Vector2(-14, 4)).cubic(hc + Vector2(-12, 18), hc + Vector2(12, 18), hc + Vector2(14, 4)).quad(hc + Vector2(0, 12), hc + Vector2(-14, 4)).done(), hair.darkened(0.1))
	# face: brows, eyes, nose shadow, mouth
	var lk: float = p.look
	for sd in [-1.0, 1.0]:
		var e := hc + Vector2(sd * 5.5 + lk * 0.4, 0)
		ci.draw_line(T * (e + Vector2(-3.5, -4.5)), T * (e + Vector2(3.5, -5.0)), hair.darkened(0.3), maxf(1.0, 1.6 * s), true)
		ci.draw_circle(T * e, maxf(0.9, 1.7 * s), Color(0.06, 0.03, 0.04), true, -1.0, true)
	ci.draw_line(T * (hc + Vector2(1 + lk * 0.4, 1)), T * (hc + Vector2(2.5 + lk * 0.4, 7)), skin.darkened(0.3), maxf(1.0, 1.6 * s), true)
	ci.draw_line(T * (hc + Vector2(-3.5, 12)), T * (hc + Vector2(3.5, 12)), skin.darkened(0.45), maxf(1.0, 1.5 * s), true)
	if p.glasses:
		for sd in [-1.0, 1.0]: ci.draw_arc(T * (hc + Vector2(sd * 5.5, 0)), 3.4 * s, 0, TAU, 12, Color(0.05, 0.03, 0.05, 0.6), maxf(0.8, 0.9 * s), true)
	# hair on top, or headwear
	match style:
		"short", "long", "curly", "bun":
			var top := T * Vec.path(hc + Vector2(-16, -2)).cubic(hc + Vector2(-18, -27), hc + Vector2(18, -27), hc + Vector2(16, -2)).quad(hc + Vector2(10, -12), hc + Vector2(-2, -11)).quad(hc + Vector2(-12, -10), hc + Vector2(-16, -2)).done()
			ci.draw_colored_polygon(top, hair)
			Vec.outline(ci, top, ink, lw)
		"cap":
			var cap := T * Vec.path(hc + Vector2(-16, -5)).cubic(hc + Vector2(-16, -27), hc + Vector2(16, -27), hc + Vector2(16, -5)).line(hc + Vector2(-16, -5)).done()
			ci.draw_colored_polygon(cap, p.hat)
			var brim := T * Vec.ellipse(hc + Vector2(0, -5), Vector2(17, 4), 0.0, 12)
			ci.draw_colored_polygon(brim, (p.hat as Color).darkened(0.3))
			Vec.outline(ci, cap, ink, lw)
		"beanie":
			var bean := T * Vec.path(hc + Vector2(-16, -6)).cubic(hc + Vector2(-17, -30), hc + Vector2(17, -30), hc + Vector2(16, -6)).line(hc + Vector2(-16, -6)).done()
			ci.draw_colored_polygon(bean, p.hat)
			ci.draw_rect(Rect2(T * (hc + Vector2(-16, -10)), Vector2(32 * s, 5 * s)), (p.hat as Color).darkened(0.25))
			Vec.outline(ci, bean, ink, lw)
		"bald":
			ci.draw_arc(T * (hc + Vector2(-3, -12)), 7 * s, PI * 1.1, PI * 1.6, 8, Color(1, 1, 1, 0.3 * (1.0 - p.fog)), 2 * s, true)
	Vec.outline(ci, head, ink, lw)
	# the ring lights catch the crown of the head
	ci.draw_arc(T * hc, 17 * s, PI * 1.15, PI * 1.85, 14, Color(p.rim, 0.45 * (1.0 - p.fog)), 2.2 * s, true)


# ---------------------------------------------------------------- live layer

## What moves: fists up, clapping, phones, flashes, glow sticks. Arms only show when the person
## is excited: everyone has a temper, and the hype decides who is on their feet.
func _paint_live(ci: CanvasItem, row: int) -> void:
	for p in _people:
		if p.row != row: continue
		var s: float = p.s
		var o: Vector2 = Vector2(p.x, p.y) + _bob(p)
		var excited: bool = p.temper < 0.12 + hype * 0.75
		var sleeve: Color = (p.shirt as Color).darkened(0.08)
		var ink := Color(0.04, 0.02, 0.05, 0.85)
		match String(p.act):
			"stick":
				var a := sin(time * 3.0 * p.rate + p.ph) * (0.5 + hype * 0.5)
				var hand := o + Vector2(18 * s, -18 * s)
				var tip := hand + Vector2(sin(a) * 34 * s, -cos(a) * 34 * s)
				var gc := Color.from_hsv(fmod(p.hue + time * 0.05, 1.0), 0.8, 1.0)
				_arm(ci, o + Vector2(24 * s, 8 * s), hand, sleeve, p.skin, s, ink)
				ci.draw_line(hand, tip, Color(gc, 0.18), 11 * s, false)
				ci.draw_line(hand, tip, Color(gc, 0.85), 4 * s, false)
			"phone":
				if excited or fmod(p.hue * 10.0, 1.0) < 0.5:
					var hand := o + Vector2(14 * s, -44 * s + sin(time * 1.3 + p.ph) * 2 * s)
					_arm(ci, o + Vector2(24 * s, 8 * s), hand, sleeve, p.skin, s, ink)
					var ph := Rect2(hand + Vector2(-6 * s, -18 * s), Vector2(12 * s, 20 * s))
					ci.draw_rect(ph.grow(1.5 * s), Color(0.05, 0.05, 0.07))
					var flash: bool = fmod(time * 0.6 + p.ph, 4.0) < 0.05 + hype * 0.2
					ci.draw_rect(ph, Color(0.75, 0.88, 1.0) if not flash else Color.WHITE)
					ci.draw_circle(ph.get_center(), 18 * s, Color(0.7, 0.85, 1.0, 0.12), true, -1.0, false)
					if flash:
						ci.draw_circle(ph.get_center(), 34 * s, Color(1, 1, 1, 0.3), true, -1.0, false)
						ci.draw_circle(ph.get_center(), 12 * s, Color(1, 1, 1, 0.95), true, -1.0, false)
			"fist":
				if excited:
					var up := 0.5 + 0.5 * sin(time * 7.0 * p.rate + p.ph)
					var side := 1.0 if fmod(p.hue * 7.0, 1.0) < 0.5 else -1.0
					var hand := o + Vector2(side * (20 + up * 4) * s, (-46 - up * 16 - hype * 8) * s)
					_arm(ci, o + Vector2(side * 24 * s, 8 * s), hand, sleeve, p.skin, s, ink)
					if hype > 0.7 and p.temper < 0.4:
						# both arms up for the big moments
						_arm(ci, o + Vector2(-side * 24 * s, 8 * s), o + Vector2(-side * (20 + up * 4) * s, (-44 - up * 14) * s), sleeve, p.skin, s, ink)
			"clap":
				if excited:
					var k := absf(sin(time * 9.0 * p.rate + p.ph))
					var mid := o + Vector2(0, (16 - hype * 22) * s)
					for sd in [-1.0, 1.0]:
						_arm(ci, o + Vector2(sd * 24 * s, 10 * s), mid + Vector2(sd * (3 + k * 10) * s, 0), sleeve, p.skin, s, ink)


func _arm(ci: CanvasItem, from: Vector2, hand: Vector2, sleeve: Color, skin: Color, s: float, ink: Color) -> void:
	var mid := from.lerp(hand, 0.55)
	ci.draw_line(from, mid, ink, 11 * s, false)
	ci.draw_line(mid, hand, ink, 9 * s, false)
	ci.draw_line(from, mid, sleeve, 8 * s, false)
	ci.draw_line(mid, hand, skin, 6 * s, false)
	ci.draw_circle(hand, 5.5 * s, ink, true, -1.0, false)
	ci.draw_circle(hand, 4.2 * s, skin, true, -1.0, false)
