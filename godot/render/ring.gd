class_name Ring
extends Node2D
## The arena behind the opponent: crowd, lights, back ropes with corner posts, the mat.
## Seen from the player's corner: the far ropes run behind the opponent.
## Each circuit has its own hall (THEMES): from a municipal gym to a neon arena.
## Everything static is drawn once; the spectators are a Crowd (render/crowd.gd); only the
## lasers and the lights-out veil are redrawn every frame here.

const THEMES := {
	"bronze": {  # municipal hall: brick walls, bare bulbs, hand-painted posters, a thin crowd
		"wall": ["#1e120d", "#3d2519"], "beam": "#ffd9a0", "beamA": 0.06, "rows": 3, "gap": 0.28, "lit": 0.55, "seat": "#5a3a24",
		"mat": ["#c8b89c", "#e2d6bf"], "apron": "#4a2c1c",
		"ropes": ["#f4f1e8", "#c23a32", "#2c4f9a"], "post": "#6d5a48", "rim": "#ffc98a", "flash": 0.02, "deco": "brick"},
	"argent": {  # a proper arena: cool light, hanging banners, a big crowd
		"wall": ["#0c1322", "#1e2c48"], "beam": "#d8ecff", "beamA": 0.08, "rows": 4, "gap": 0.08, "lit": 0.6, "seat": "#22324f",
		"mat": ["#c3c7cf", "#e0e4ea"], "apron": "#1d2a44",
		"ropes": ["#f4f6fa", "#3a7bd5", "#f4f6fa"], "post": "#9aa6b8", "rim": "#9fe0ff", "flash": 0.05, "deco": "banners"},
	"or": {  # the stadium: gold everywhere, a packed and loud crowd, camera flashes
		"wall": ["#160e05", "#3a280c"], "beam": "#ffe7a3", "beamA": 0.1, "rows": 5, "gap": 0.0, "lit": 0.68, "seat": "#6a1d1d",
		"mat": ["#d6c79e", "#efe4c2"], "apron": "#3a2a0a",
		"ropes": ["#fff3c4", "#e2a72e", "#fff3c4"], "post": "#c9a14a", "rim": "#ffe08a", "flash": 0.12, "deco": "gold"},
	"platine": {  # the future: dark hall, neon strips, sweeping lasers, glow sticks
		"wall": ["#06030e", "#1c0d33"], "beam": "#b8f0ff", "beamA": 0.05, "rows": 5, "gap": 0.0, "lit": 0.3, "seat": "#1a1430",
		"mat": ["#2a2440", "#423a5e"], "apron": "#120a22",
		"ropes": ["#b8f0ff", "#ff4fd8", "#b8f0ff"], "post": "#3a3450", "rim": "#7df9ff", "flash": 0.03, "deco": "neon"},
}

var theme: Dictionary = THEMES.bronze
var accent := Color("#e9c548")   # circuit colour: turnbuckles, apron, logo
var hype := 0.0                  # crowd excitement 0..1 (big hits, knockdowns)
var dark := 0.0                  # lights out 0..1
var time := 0.0
var rope_age := 1.0
var rope_layer: BoxerView.Part
var beam := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

var contact_mask := 0
var active_ropes := 0
const BACK := 1
const LEFT := 2
const RIGHT := 4

func rebound(mask := BACK) -> void:
	active_ropes = mask
	rope_age = 0.0

# Screen space only. The far ropes sit behind the fighters at normal depth.
func _contact(body: Dictionary) -> int:
	var x := float(body.sx) + float(body.x)
	var y := float(body.sy) + float(body.y)
	var mask := BACK if y <= 555.0 and y >= 385.0 and absf(x - 960.0) < 690.0 else 0
	var radius := 120.0 * float(body.scale)
	if y > 350.0 and y < 900.0:
		if x - radius <= 270.0: mask |= LEFT
		if x + radius >= 1650.0: mask |= RIGHT
	return mask

func contacts(front: Dictionary, back: Dictionary) -> void:
	var mask := _contact(front) | _contact(back)
	var entered := mask & ~contact_mask
	if entered != 0: rebound(entered)
	contact_mask = mask

func _wave(k: int) -> float:
	if (active_ropes & BACK) == 0: return 0.0
	return 46.0 * sin(rope_age * 28.0 - k * 0.3) * pow(1.0 - rope_age, 3.0)
var crowd: Crowd
var _dyn: BoxerView.Part
var _veil: BoxerView.Part


## Chooses the hall. Call before adding the node to the tree.
func set_circuit(id: String, color: Color) -> void:
	theme = THEMES.get(id, THEMES.bronze)
	accent = color


func rim_color() -> Color:
	return Color(theme.rim)


func _ready() -> void:
	_layer(_paint_back)
	crowd = Crowd.new()
	crowd.setup(theme, accent)
	add_child(crowd)
	_dyn = _layer(_paint_dyn)
	_layer(_paint_ring)
	rope_layer = _layer(_paint_ropes)
	_veil = _layer(_paint_veil)


func _layer(f: Callable) -> BoxerView.Part:
	var p := BoxerView.Part.new()
	p.paint = f
	add_child(p)
	return p


func _process(dt: float) -> void:
	time += dt
	hype = maxf(0.0, hype - dt * 0.35)
	crowd.hype = hype
	_dyn.queue_redraw()
	if rope_age < 1.0:
		rope_age = minf(1.0, rope_age + dt)
		rope_layer.queue_redraw()
	_veil.visible = dark > 0.0
	_veil.modulate.a = dark


# ---------------------------------------------------------------- static layers

func _paint_back(ci: CanvasItem) -> void:
	var top := Color(theme.wall[0])
	var bottom := Color(theme.wall[1])
	ci.draw_polygon(PackedVector2Array([Vector2(-200, -200), Vector2(2120, -200), Vector2(2120, 620), Vector2(-200, 620)]), PackedColorArray([top, top, bottom, bottom]))
	match theme.deco:
		"brick":
			# brick courses and two hand-painted fight posters
			for row in 14:
				var y := -10.0 + row * 22.0
				ci.draw_line(Vector2(-200, y), Vector2(2120, y), Color(0, 0, 0, 0.18), 2)
				var off := 0.0 if row % 2 == 0 else 30.0
				var x := -200.0 + off
				while x < 2120:
					ci.draw_line(Vector2(x, y), Vector2(x, y + 22), Color(0, 0, 0, 0.14), 2)
					x += 60.0
			for px in [330.0, 1590.0]:
				var poster := Rect2(px - 60, 140, 120, 160)
				ci.draw_rect(poster, Color("#e8d8b0"))
				ci.draw_rect(Rect2(poster.position + Vector2(10, 10), Vector2(100, 28)), Color("#c23a32"))
				ci.draw_circle(poster.get_center() + Vector2(0, 4), 28, Color("#3a2a20"))
				ci.draw_rect(Rect2(poster.position + Vector2(16, 120), Vector2(88, 9)), Color("#3a2a20"))
				ci.draw_rect(Rect2(poster.position + Vector2(26, 136), Vector2(68, 7)), Color("#3a2a20"))
				ci.draw_rect(poster, Color(0.1, 0.05, 0.05), false, 4)
		"banners":
			for i in 6:
				var x := 160.0 + i * 320.0
				var col := accent if i % 2 == 0 else Color("#3a7bd5")
				ci.draw_line(Vector2(x, -10), Vector2(x, 140), Color(0.5, 0.55, 0.65, 0.5), 3)
				var b := PackedVector2Array([Vector2(x - 40, 140), Vector2(x + 40, 140), Vector2(x + 40, 260), Vector2(x, 284), Vector2(x - 40, 260)])
				ci.draw_colored_polygon(b, col.darkened(0.25))
				ci.draw_colored_polygon(Vec.ellipse(Vector2(x, 200), Vector2(20, 20)), Color(1, 1, 1, 0.75))
				Vec.outline(ci, b, Color(0.05, 0.05, 0.1), 4)
		"gold":
			# tiers of stadium lights and gold drapes
			for i in 3:
				var y := 30.0 + i * 50.0
				var pts := PackedVector2Array()
				for k in 33: pts.append(Vector2(-200 + k * 75.0, y + sin(k * 0.9) * 6.0))
				ci.draw_polyline(pts, Color(accent, 0.35), 3, true)
			for i in 14:
				var x := 60.0 + i * 140.0
				ci.draw_circle(Vector2(x, 26), 16, Color(1, 0.9, 0.6, 0.18), true, -1.0, true)
				ci.draw_circle(Vector2(x, 26), 6, Color(1, 0.95, 0.8), true, -1.0, true)
		"neon":
			# hexagon wall panels and a giant ring of light
			for row in 4:
				for i in 18:
					var c := Vector2(i * 118.0 + (59.0 if row % 2 else 0.0), 30 + row * 64.0)
					var hx := PackedVector2Array()
					for k in 7: hx.append(c + Vector2(cos(k * TAU / 6.0), sin(k * TAU / 6.0)) * 34.0)
					ci.draw_polyline(hx, Color(0.6, 0.3, 1.0, 0.16), 2, true)
			ci.draw_arc(Vector2(960, 130), 260, PI * 0.05, PI * 0.95, 64, Color("#ff4fd8", 0.5), 6, true)
			ci.draw_arc(Vector2(960, 130), 260, PI * 0.05, PI * 0.95, 64, Color("#ff4fd8", 0.12), 22, true)
	# spotlight beams from the rafters
	var bc := Color(theme.beam)
	for i in 4:
		var x := 260.0 + i * 466.0
		var c := Color(bc, theme.beamA)
		var c0 := Color(bc, 0.0)
		ci.draw_polygon(PackedVector2Array([Vector2(x - 30, -10), Vector2(x + 30, -10), Vector2(960 + (x - 960) * 0.25 + 200, 760), Vector2(960 + (x - 960) * 0.25 - 200, 760)]), PackedColorArray([c, c, c0, c0]))
	if theme.deco != "gold":
		for i in 9:
			var x := 120.0 + i * 210.0
			if theme.deco == "brick":
				# bare bulbs on wires
				ci.draw_line(Vector2(x, -10), Vector2(x, 44), Color(0.1, 0.08, 0.06), 2)
			ci.draw_circle(Vector2(x, 60), 26, Color(bc, 0.12), true, -1.0, true)
			ci.draw_circle(Vector2(x, 60), 9, Color(bc.lightened(0.5), 0.9), true, -1.0, true)


func _paint_ring(ci: CanvasItem) -> void:
	# a dark band hides the crowd's lower edge behind the apron
	ci.draw_rect(Rect2(-200, 545, 2320, 90), Color(theme.wall[0]).darkened(0.3))
	# mat: a wide trapezoid in perspective
	var mat_far := Color(theme.mat[0])
	var mat_near := Color(theme.mat[1])
	# the side aprons below the mat edges (skirts in the circuit colour)
	for sd in [-1.0, 1.0]:
		var fx: float = 960.0 + sd * 710.0
		var nx: float = 960.0 + sd * 1460.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(fx, 640), Vector2(nx, 1280), Vector2(nx, 1360), Vector2(fx, 662)]), accent.darkened(0.45))
		ci.draw_line(Vector2(fx, 648), Vector2(nx, 1300), Color(1, 1, 1, 0.12), 3, true)
	ci.draw_polygon(PackedVector2Array([Vector2(250, 640), Vector2(1670, 640), Vector2(2420, 1280), Vector2(-500, 1280)]), PackedColorArray([mat_far, mat_far, mat_near, mat_near]))
	_mat_detail(ci)
	for i in 6:
		ci.draw_colored_polygon(Vec.ellipse(Vector2(960, 880), Vector2(620 - i * 80, 170 - i * 22)), Color(1, 1, 0.95, 0.04 if theme.deco != "neon" else 0.02))
	var logo := Vec.ellipse(Vector2(960, 860), Vector2(300, 80))
	ci.draw_colored_polygon(logo, Color(accent, 0.25))
	Vec.outline(ci, logo, Color(accent.darkened(0.3), 0.5), 5)
	Vec.outline(ci, Vec.ellipse(Vector2(960, 860), Vector2(270, 68)), Color(accent.darkened(0.3), 0.3), 2)
	# the hall's name painted on the canvas, squashed by the perspective
	var f := ThemeDB.fallback_font
	ci.draw_set_transform(Vector2(960, 860), 0.0, Vector2(1.0, 0.42))
	ci.draw_string(f, Vector2(-300, 26), "COUP DE GRÂCE", HORIZONTAL_ALIGNMENT_CENTER, 600, 74, Color(accent.darkened(0.45), 0.4))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if theme.deco == "neon":
		# glowing grid on the canvas
		for k in 9:
			var u := k / 8.0
			ci.draw_line(Vector2(lerpf(250, 1670, u), 640), Vector2(lerpf(-500, 2420, u), 1280), Color("#7df9ff", 0.12), 2, true)
		for k in 6:
			var y := 640.0 + pow(k / 5.0, 1.6) * 640.0
			ci.draw_line(Vector2(-300, y), Vector2(2220, y), Color("#7df9ff", 0.1), 2, true)
	# apron at the far side
	var apron := Color(theme.apron)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(230, 620), Vector2(1690, 620), Vector2(1670, 640), Vector2(250, 640)]), apron.lightened(0.1))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(180, 590), Vector2(1740, 590), Vector2(1690, 620), Vector2(230, 620)]), accent.darkened(0.35))
	# the apron skirt: stars between padded panels, a sheen along the top edge
	ci.draw_line(Vector2(180, 592), Vector2(1740, 592), Color(1, 1, 1, 0.18), 3, true)
	for k in 13:
		var x := 240.0 + k * 120.0
		ci.draw_line(Vector2(x + 60, 593), Vector2(x + 58, 619), Color(0, 0, 0, 0.25), 2, true)
		ci.draw_colored_polygon(Fx.star(Vector2(x, 605), 9, 4, 5, -PI / 2), Color(1, 1, 1, 0.5))
	if theme.deco == "neon":
		ci.draw_line(Vector2(180, 590), Vector2(1740, 590), Color("#ff4fd8"), 4, true)
		ci.draw_line(Vector2(180, 590), Vector2(1740, 590), Color("#ff4fd8", 0.25), 16, true)
	# corner posts with turnbuckle pads
	var ropes: Array = theme.ropes
	for x in [250.0, 1670.0]:
		var post := Vec.path(Vector2(x - 13, 640)).line(Vector2(x - 11, 330)).line(Vector2(x + 11, 330)).line(Vector2(x + 13, 640)).done()
		Vec.cel(ci, post, Vec.pal(Color(theme.post)), 4, 0.5)
		# metal bands, a rounded cap, the base plate
		for yb in [350.0, 590.0]: ci.draw_rect(Rect2(x - 13, yb, 26, 8), Color(theme.post).lightened(0.3))
		ci.draw_circle(Vector2(x, 328), 17, Color("#1a1024"))
		ci.draw_circle(Vector2(x, 328), 13, Color(theme.post).lightened(0.15))
		ci.draw_circle(Vector2(x - 4, 323), 4, Color(1, 1, 1, 0.5))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 30, 640), Vector2(x + 30, 640), Vector2(x + 22, 628), Vector2(x - 22, 628)]), Color(theme.post).darkened(0.3))
		# a tall corner cushion behind the turnbuckles
		var cush := Vec.path(Vector2(x - 20, 365)).line(Vector2(x + 20, 365)).line(Vector2(x + 20, 580)).line(Vector2(x - 20, 580)).done()
		Vec.cel(ci, cush, Vec.pal(accent.darkened(0.2)), 3, 0.4)
		for k in 3:
			var y := 400.0 + k * 75.0
			var pad := Vec.path(Vector2(x - 24, y - 24)).line(Vector2(x + 24, y - 24)).line(Vector2(x + 22, y + 24)).line(Vector2(x - 22, y + 24)).done()
			Vec.cel(ci, pad, Vec.pal(accent if k != 1 else Color(ropes[1])), 4, 0.5)
			# stitching and a shine on each pad
			ci.draw_line(Vector2(x - 17, y - 16), Vector2(x + 17, y - 16), Color(1, 1, 1, 0.35), 2, true)
			ci.draw_line(Vector2(x - 16, y + 16), Vector2(x + 16, y + 16), Color(0, 0, 0, 0.3), 2, true)
			ci.draw_line(Vector2(x - 15, y - 12), Vector2(x - 13, y + 10), Color(1, 1, 1, 0.3), 4, true)


func _paint_ropes(ci: CanvasItem) -> void:
	var ropes: Array = theme.ropes
	_paint_sides(ci, ropes)
	# three ropes sagging slightly, with a sheen line
	for k in 3:
		var y := 400.0 + k * 75.0
		var sag := 10.0 + k * 2.0 + _wave(k)
		var pts := PackedVector2Array()
		for i in 25:
			var u := i / 24.0
			pts.append(Vector2(lerpf(270, 1650, u), y + sin(u * PI) * sag))
		var rc := Color(ropes[k])
		if theme.deco == "neon": ci.draw_polyline(pts, Color(rc, 0.25), 26, true)
		ci.draw_polyline(pts, Vec.INK, 20, true)
		ci.draw_polyline(pts, rc, 10, true)
		ci.draw_polyline(Transform2D(0.0, Vector2(0, -2.5)) * pts, Color(1, 1, 1, 0.5), 2.5, true)
	# straps tying the three ropes together, a towel hung over the top rope
	for u in [1.0 / 3.0, 2.0 / 3.0]:
		var x := lerpf(270, 1650, u)
		var top := 400.0 + sin(u * PI) * (10.0 + _wave(0))
		var bot := 550.0 + sin(u * PI) * (14.0 + _wave(2))
		ci.draw_line(Vector2(x, top - 6), Vector2(x, bot + 6), Color("#1a1024"), 11, true)
		ci.draw_line(Vector2(x, top - 6), Vector2(x, bot + 6), accent.lightened(0.15), 6, true)
	var tw := Vec.path(Vector2(1470, 398)).line(Vector2(1530, 402)).line(Vector2(1534, 470)).quad(Vector2(1518, 478), Vector2(1502, 470)).line(Vector2(1486, 462)).quad(Vector2(1474, 466), Vector2(1466, 460)).done()
	Vec.cel(ci, tw, Vec.pal(Color("#f4f2ec")), 3.5, 0.5)
	for k in 3: ci.draw_line(Vector2(1470 + k * 2, 440 + k * 6), Vector2(1532, 444 + k * 6), Color(accent, 0.7), 3, true)

func _paint_sides(ci: CanvasItem, ropes: Array) -> void:
	# the side ropes, running from the far posts toward the camera (out of frame)
	for sd in [-1.0, 1.0]:
		var px: float = 960.0 + sd * 690.0
		for k in 3:
			var h := 240.0 - k * 75.0  # height above the mat at the far post
			var a := Vector2(px, 640.0 - h)
			# at the screen edge the mat edge is at y 1024 and things are 1.63 times bigger
			var b: Vector2 = Vector2(960.0 + sd * 1170.0, 1024.0 - h * 1.63)
			var rc := Color(ropes[k])
			ci.draw_line(a + Vector2(0, 24), b + Vector2(0, 60), Color(0, 0, 0, 0.12), 10, true)
			var offset := 0.0
			if active_ropes & (LEFT if sd < 0 else RIGHT):
				offset = sd * 70.0 * sin(rope_age * 28.0 - k * 0.3) * pow(1.0 - rope_age, 3.0)
			var bend := (a + b) * 0.5 + Vector2(offset, 0)
			var pts := PackedVector2Array([a, bend, b])
			if theme.deco == "neon": ci.draw_polyline(pts, Color(rc, 0.25), 30, true)
			ci.draw_polyline(pts, Vec.INK, 20, true)
			ci.draw_polyline(pts, rc, 13, true)
			ci.draw_polyline(Transform2D(0.0, Vector2(0, -3)) * pts, Color(1, 1, 1, 0.45), 3, true)


## The canvas: stitched seams, scuffs from the shoes, rosin dust, the ropes' shadows.
func _mat_detail(ci: CanvasItem) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1234
	var at := func(u: float, v: float) -> Vector2:
		return Vector2(960.0 + u * lerpf(710.0, 1460.0, v), 640.0 + v * 640.0)
	# padded lip along the far edge
	ci.draw_colored_polygon(PackedVector2Array([Vector2(250, 640), Vector2(1670, 640), Vector2(1682, 650), Vector2(238, 650)]), Color(1, 1, 1, 0.16))
	# canvas seams, running across the ring
	for k in 3:
		var v := pow((k + 1) / 4.0, 1.5)
		ci.draw_line(at.call(-1.0, v), at.call(1.0, v), Color(0, 0, 0, 0.06), 2.0 + v * 2.0, true)
		ci.draw_line(at.call(-1.0, v) + Vector2(0, 4), at.call(1.0, v) + Vector2(0, 4), Color(1, 1, 1, 0.07), 1.5 + v, true)
	# shadows of the back ropes on the canvas
	for k in 3:
		ci.draw_line(Vector2(260, 652 + k * 7), Vector2(1660, 652 + k * 7), Color(0, 0, 0, 0.07), 4, true)
	# rosin dust and wear specks, more of them toward the centre
	for i in 220:
		var v := pow(r.randf(), 1.2)
		var u := (r.randf() * 2.0 - 1.0) * (0.35 + 0.65 * r.randf())
		var c: Color = Color(1, 1, 1, 0.06) if i % 3 == 0 else Color(0, 0, 0, 0.05)
		ci.draw_circle(at.call(u, v), lerpf(1.5, 5.0, v), c)
	# shoe scuffs: short curved marks
	for i in 26:
		var v := 0.15 + 0.7 * r.randf()
		var p: Vector2 = at.call((r.randf() * 2.0 - 1.0) * 0.6, v)
		var a0 := r.randf() * TAU
		ci.draw_set_transform(p, 0.0, Vector2(1.0, 0.4))
		ci.draw_arc(Vector2.ZERO, lerpf(20, 50, v), a0, a0 + 1.1, 8, Color(0, 0, 0, 0.06), lerpf(3, 6, v), true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint_veil(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(-200, -200, 2320, 1480), Color(0, 0, 0.02, 0.85))


# ---------------------------------------------------------------- live layer

func _paint_dyn(ci: CanvasItem) -> void:
	for i in 2:
		var x := 280.0 + 1360.0 * i
		var aim := x + (1 - 2 * i) * (380.0 + 200.0 * sin(time * 1.6 + i))
		beam[0] = Vector2(x - 18, 30)
		beam[1] = Vector2(x + 18, 30)
		beam[2] = Vector2(aim + 190, 620)
		beam[3] = Vector2(aim - 190, 620)
		ci.draw_colored_polygon(beam, Color(Color(theme.beam), 0.08 + hype * 0.08))
	if theme.deco == "neon":
		# sweeping lasers from the ring of light
		for i in 4:
			var a := PI * 0.5 + sin(time * (0.6 + i * 0.17) + i * 1.9) * 0.9
			var o := Vector2(960 + (i - 1.5) * 140, 130)
			var e := o + Vector2(cos(a), sin(a)) * 1400
			var col := Color("#7df9ff") if i % 2 == 0 else Color("#ff4fd8")
			ci.draw_line(o, e, Color(col, 0.08 + hype * 0.1), 14, true)
			ci.draw_line(o, e, Color(col, 0.35 + hype * 0.3), 2.5, true)
