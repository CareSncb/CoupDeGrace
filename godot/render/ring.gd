class_name Ring
extends Node2D
## The arena behind the opponent: crowd, lights, back ropes with corner posts, the mat.
## Seen from the player's corner: the far ropes run behind the opponent.
## Each circuit has its own hall (THEMES): from a municipal gym to a neon arena.
## Everything static is drawn once; the crowd rows bob as whole nodes; only waving arms, camera
## flashes, lasers, glow sticks and the lights-out veil are redrawn every frame.

const THEMES := {
	"bronze": {  # municipal hall: brick walls, bare bulbs, hand-painted posters, a thin crowd
		"wall": ["#1e120d", "#3d2519"], "beam": "#ffd9a0", "beamA": 0.06, "rows": 3, "gap": 0.28,
		"crowdSat": [0.25, 0.45], "crowdVal": [0.3, 0.5], "mat": ["#c8b89c", "#e2d6bf"], "apron": "#4a2c1c",
		"ropes": ["#f4f1e8", "#c23a32", "#2c4f9a"], "post": "#6d5a48", "rim": "#ffc98a", "flash": 0.02, "deco": "brick"},
	"argent": {  # a proper arena: cool light, hanging banners, a big crowd
		"wall": ["#0c1322", "#1e2c48"], "beam": "#d8ecff", "beamA": 0.08, "rows": 4, "gap": 0.08,
		"crowdSat": [0.3, 0.6], "crowdVal": [0.3, 0.55], "mat": ["#c3c7cf", "#e0e4ea"], "apron": "#1d2a44",
		"ropes": ["#f4f6fa", "#3a7bd5", "#f4f6fa"], "post": "#9aa6b8", "rim": "#9fe0ff", "flash": 0.05, "deco": "banners"},
	"or": {  # the stadium: gold everywhere, a packed and loud crowd, camera flashes
		"wall": ["#160e05", "#3a280c"], "beam": "#ffe7a3", "beamA": 0.1, "rows": 5, "gap": 0.0,
		"crowdSat": [0.35, 0.65], "crowdVal": [0.3, 0.6], "mat": ["#d6c79e", "#efe4c2"], "apron": "#3a2a0a",
		"ropes": ["#fff3c4", "#e2a72e", "#fff3c4"], "post": "#c9a14a", "rim": "#ffe08a", "flash": 0.12, "deco": "gold"},
	"platine": {  # the future: dark hall, neon strips, sweeping lasers, glow sticks
		"wall": ["#06030e", "#1c0d33"], "beam": "#b8f0ff", "beamA": 0.05, "rows": 5, "gap": 0.0,
		"crowdSat": [0.2, 0.4], "crowdVal": [0.18, 0.3], "mat": ["#2a2440", "#423a5e"], "apron": "#120a22",
		"ropes": ["#b8f0ff", "#ff4fd8", "#b8f0ff"], "post": "#3a3450", "rim": "#7df9ff", "flash": 0.03, "deco": "neon"},
}

var theme: Dictionary = THEMES.bronze
var accent := Color("#e9c548")   # circuit colour: turnbuckles, apron, logo
var hype := 0.0                  # crowd excitement 0..1 (big hits, knockdowns)
var dark := 0.0                  # lights out 0..1
var time := 0.0
var _crowd: Array = []
var _rows: Array = []
var _dyn: BoxerView.Part
var _veil: BoxerView.Part


## Chooses the hall. Call before adding the node to the tree.
func set_circuit(id: String, color: Color) -> void:
	theme = THEMES.get(id, THEMES.bronze)
	accent = color


func rim_color() -> Color:
	return Color(theme.rim)


func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var rows: int = theme.rows
	for row in rows:
		var y := 250.0 + (row + 5 - rows) * 58.0
		var x := -40.0 + r.randf() * 50.0
		while x < 1960:
			if r.randf() >= float(theme.gap):
				var sat: Array = theme.crowdSat
				var val: Array = theme.crowdVal
				_crowd.append({"x": x, "y": y + r.randf() * 10.0, "row": row, "s": 0.8 + (row + 5 - rows) * 0.12 + r.randf() * 0.15,
					"c": Color.from_hsv(r.randf(), lerpf(sat[0], sat[1], r.randf()), lerpf(val[0], val[1], r.randf())).darkened(0.45 - row * 0.06),
					"ph": r.randf() * TAU, "arm": r.randf() < 0.22, "flash": r.randf() < float(theme.flash),
					"stick": theme.deco == "neon" and r.randf() < 0.14, "hue": r.randf()})
			x += 46.0 + r.randf() * 30.0
	_layer(_paint_back)
	for row in rows: _rows.append(_layer(_paint_row.bind(row)))
	_dyn = _layer(_paint_dyn)
	_layer(_paint_ring)
	_veil = _layer(_paint_veil)


func _layer(f: Callable) -> BoxerView.Part:
	var p := BoxerView.Part.new()
	p.paint = f
	add_child(p)
	return p


func _process(dt: float) -> void:
	time += dt
	hype = maxf(0.0, hype - dt * 0.35)
	for row in _rows.size():
		var n: Node2D = _rows[row]
		n.position.y = sin(time * (3.0 + hype * 6.0) + row * 1.7) * (1.5 + hype * 9.0)
	_dyn.queue_redraw()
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


func _paint_row(ci: CanvasItem, row: int) -> void:
	for p in _crowd:
		if p.row != row: continue
		var c: Color = p.c
		var base := Vector2(p.x, p.y)
		var s: float = p.s
		ci.draw_colored_polygon(Vec.ellipse(base + Vector2(0, 34 * s), Vector2(26 * s, 24 * s), 0.0, 14), c.darkened(0.15))
		ci.draw_circle(base, 15 * s, c, true, -1.0, true)
		ci.draw_circle(base + Vector2(-4 * s, -5 * s), 6 * s, c.lightened(0.12), true, -1.0, true)


func _paint_ring(ci: CanvasItem) -> void:
	# a dark band hides the crowd's lower edge behind the apron
	ci.draw_rect(Rect2(-200, 545, 2320, 90), Color(theme.wall[0]).darkened(0.3))
	# mat: a wide trapezoid in perspective
	var mat_far := Color(theme.mat[0])
	var mat_near := Color(theme.mat[1])
	ci.draw_polygon(PackedVector2Array([Vector2(250, 640), Vector2(1670, 640), Vector2(2420, 1280), Vector2(-500, 1280)]), PackedColorArray([mat_far, mat_far, mat_near, mat_near]))
	for i in 6:
		ci.draw_colored_polygon(Vec.ellipse(Vector2(960, 880), Vector2(620 - i * 80, 170 - i * 22)), Color(1, 1, 0.95, 0.04 if theme.deco != "neon" else 0.02))
	var logo := Vec.ellipse(Vector2(960, 860), Vector2(300, 80))
	ci.draw_colored_polygon(logo, Color(accent, 0.25))
	Vec.outline(ci, logo, Color(accent.darkened(0.3), 0.5), 5)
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
	if theme.deco == "neon":
		ci.draw_line(Vector2(180, 590), Vector2(1740, 590), Color("#ff4fd8"), 4, true)
		ci.draw_line(Vector2(180, 590), Vector2(1740, 590), Color("#ff4fd8", 0.25), 16, true)
	# corner posts with turnbuckle pads
	var ropes: Array = theme.ropes
	for x in [250.0, 1670.0]:
		var post := Vec.path(Vector2(x - 13, 640)).line(Vector2(x - 11, 330)).line(Vector2(x + 11, 330)).line(Vector2(x + 13, 640)).done()
		Vec.cel(ci, post, Vec.pal(Color(theme.post)), 4, 0.5)
		for k in 3:
			var y := 400.0 + k * 75.0
			var pad := Vec.path(Vector2(x - 24, y - 24)).line(Vector2(x + 24, y - 24)).line(Vector2(x + 22, y + 24)).line(Vector2(x - 22, y + 24)).done()
			Vec.cel(ci, pad, Vec.pal(accent if k != 1 else Color(ropes[1])), 4, 0.5)
	# three ropes sagging slightly, with a sheen line
	for k in 3:
		var y := 400.0 + k * 75.0
		var sag := 10.0 + k * 2.0
		var pts := PackedVector2Array()
		for i in 25:
			var u := i / 24.0
			pts.append(Vector2(lerpf(270, 1650, u), y + sin(u * PI) * sag))
		var rc := Color(ropes[k])
		if theme.deco == "neon": ci.draw_polyline(pts, Color(rc, 0.25), 26, true)
		ci.draw_polyline(pts, Color("#1a1024"), 16, true)
		ci.draw_polyline(pts, rc, 10, true)
		ci.draw_polyline(Transform2D(0.0, Vector2(0, -2.5)) * pts, Color(1, 1, 1, 0.5), 2.5, true)


func _paint_veil(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(-200, -200, 2320, 1480), Color(0, 0, 0.02, 0.85))


# ---------------------------------------------------------------- live layer

func _paint_dyn(ci: CanvasItem) -> void:
	for p in _crowd:
		var bob: float = (_rows[p.row] as Node2D).position.y
		var base := Vector2(p.x, p.y + bob)
		var s: float = p.s
		if p.stick:
			# glow stick waved from side to side
			var a := sin(time * 3.0 + p.ph) * (0.5 + hype * 0.5)
			var tip := base + Vector2(sin(a) * 40 * s, -40 * s - cos(a) * 20 * s)
			var gc := Color.from_hsv(fmod(p.hue + time * 0.05, 1.0), 0.8, 1.0)
			ci.draw_line(base + Vector2(10 * s, 10 * s), tip, Color(gc, 0.15), 12 * s, true)
			ci.draw_line(base + Vector2(10 * s, 10 * s), tip, Color(gc, 0.7), 4 * s, true)
		elif p.arm or (hype > 0.5 and int(p.x) % 3 == 0):
			var up := 0.5 + 0.5 * sin(time * 8.0 + p.ph)
			var hand := base + Vector2(22 * s, -30 * s - up * 16 * s * (0.4 + hype))
			ci.draw_line(base + Vector2(14 * s, 22 * s), hand, (p.c as Color).darkened(0.1), 9 * s, true)
			ci.draw_circle(hand, 6 * s, p.c, true, -1.0, true)
		if p.flash and fmod(time * 0.7 + p.ph, 3.0) < 0.06 + hype * 0.25:
			ci.draw_circle(base + Vector2(0, 8), 30, Color(1, 1, 1, 0.25), true, -1.0, true)
			ci.draw_circle(base + Vector2(0, 8), 14, Color(1, 1, 1, 0.9), true, -1.0, true)
	if theme.deco == "neon":
		# sweeping lasers from the ring of light
		for i in 4:
			var a := PI * 0.5 + sin(time * (0.6 + i * 0.17) + i * 1.9) * 0.9
			var o := Vector2(960 + (i - 1.5) * 140, 130)
			var e := o + Vector2(cos(a), sin(a)) * 1400
			var col := Color("#7df9ff") if i % 2 == 0 else Color("#ff4fd8")
			ci.draw_line(o, e, Color(col, 0.08 + hype * 0.1), 14, true)
			ci.draw_line(o, e, Color(col, 0.35 + hype * 0.3), 2.5, true)
