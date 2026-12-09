class_name Hud
extends Control
## Fight HUD: both health bars, round and clock, the Coup de grace gauge, pop-up words and the
## cinematic letterbox bars of round intros.

var m: Match
var popups: Array = []
var letterbox := 0.0       # 0..1, eased in the scene
var title := ""
var subtitle := ""
var shown_hp := {"p": 1.0, "o": 1.0}  # trailing damage bars
var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)


func popup(text: String, col: Color, pos: Vector2, big := false) -> void:
	# words already on screen move up, so simultaneous words never overlap
	for p in popups:
		if absf(p.pos.x - pos.x) < 400: p.pos.y -= 92 if big else 66
	popups.append({"text": text, "col": col, "pos": pos, "t": 0.0, "big": big})


func _process(dt: float) -> void:
	for p in popups: p.t += dt
	popups = popups.filter(func(p): return p.t < 1.1)
	if m != null:
		var hp := m.player.health / float(m.t.player.health)
		var ho := m.opp.health / float(m.opp.def.health)
		shown_hp.p = maxf(hp, shown_hp.p - dt * 0.4)
		shown_hp.o = maxf(ho, shown_hp.o - dt * 0.4)
	queue_redraw()


func _text(s: String, pos: Vector2, size_px: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 8) -> void:
	var w := 1200.0
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else (pos.x - w if align == HORIZONTAL_ALIGNMENT_RIGHT else pos.x)
	draw_string_outline(_font, Vector2(x, pos.y), s, align, w, size_px, outline, Color(0.08, 0.04, 0.1))
	draw_string(_font, Vector2(x, pos.y), s, align, w, size_px, col)


func _bar(r: Rect2, v: float, trail: float, col: Color, flip: bool) -> void:
	var skew := 18.0
	var frame := PackedVector2Array([r.position + Vector2(skew, 0), r.position + Vector2(r.size.x, 0), r.end - Vector2(skew, 0), r.position + Vector2(0, r.size.y)])
	draw_colored_polygon(frame, Color(0.08, 0.04, 0.12, 0.85))
	var inner := r.grow(-6)
	for pair in [[trail, Color(1, 0.95, 0.9)], [v, col]]:
		var w: float = inner.size.x * clampf(pair[0], 0.0, 1.0)
		var x0 := inner.end.x - w if flip else inner.position.x
		var poly := PackedVector2Array([Vector2(x0 + skew * 0.7, inner.position.y), Vector2(x0 + w, inner.position.y), Vector2(x0 + w - skew * 0.7, inner.end.y), Vector2(x0, inner.end.y)])
		if w > 2: draw_colored_polygon(poly, pair[1])
	# glossy band
	draw_rect(Rect2(inner.position + Vector2(8, 3), Vector2(inner.size.x - 16, 5)), Color(1, 1, 1, 0.3))
	Vec.outline(self, frame, Color(0.95, 0.9, 1.0), 3)


func _draw() -> void:
	if m == null: return
	var hp := m.player.health / float(m.t.player.health)
	var ho := m.opp.health / float(m.opp.def.health)
	var low := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
	_bar(Rect2(60, 44, 700, 46), hp, shown_hp.p, Color("#2fd6a8") if hp > 0.3 else Color("#ff5a4a").lerp(Color.WHITE, low * 0.3), false)
	_bar(Rect2(1160, 44, 700, 46), ho, shown_hp.o, Color("#ffb02e") if ho > 0.3 else Color("#ff5a4a").lerp(Color.WHITE, low * 0.3), true)
	_text("TOI", Vector2(64, 128), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	var nick: String = m.opp.def.get("nickname", m.opp.def.name)
	_text(nick.to_upper(), Vector2(1856, 128), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	# round and clock in a medallion
	var c := Vector2(960, 74)
	c = Vector2(960, 62)
	draw_circle(c, 54, Color(0.08, 0.04, 0.12, 0.9), true, -1.0, true)
	draw_arc(c, 54, 0, TAU, 48, Color("#e9c548"), 4, true)
	var secs := int(ceil(m.time_left / 60.0))
	_text("%d:%02d" % [secs / 60, secs % 60], c + Vector2(0, 6), 34, Color.WHITE)
	_text("R%d" % m.round, c + Vector2(0, 38), 20, Color("#e9c548"), HORIZONTAL_ALIGNMENT_CENTER, 5)
	# Coup de grace gauge: three segments
	var per: float = m.t.meter.perCharge
	for i in 3:
		var r := Rect2(60 + i * 118, 980, 108, 30)
		draw_rect(r, Color(0.08, 0.04, 0.12, 0.85))
		var fill := clampf((m.player.meter - i * per) / per, 0.0, 1.0)
		if fill > 0: draw_rect(Rect2(r.position + Vector2(4, 4), Vector2((r.size.x - 8) * fill, r.size.y - 8)), Color("#ffd23a") if fill >= 1.0 else Color("#b08a2a"))
		draw_rect(r, Color(0.95, 0.9, 1.0), false, 3)
	_text("COUP DE GRÂCE", Vector2(62, 968), 22, Color("#ffd23a"), HORIZONTAL_ALIGNMENT_LEFT, 5)
	# stamina
	var st := m.player.stamina / float(m.t.stamina.max)
	draw_rect(Rect2(60, 1022, 346, 10), Color(0.08, 0.04, 0.12, 0.85))
	draw_rect(Rect2(60, 1022, 346 * st, 10), Color("#7fd4ff") if m.player.winded == 0 else Color("#ff7a5a"))
	# pop-up words: overshoot in, drift up, fade
	for p in popups:
		var u: float = p.t / 1.1
		var k := Fx.pop_curve(u * 1.6)
		var a := 1.0 if u < 0.7 else 1.0 - (u - 0.7) / 0.3
		var sz := int((86 if p.big else 54) * k)
		if sz > 4: _text(p.text, p.pos + Vector2(0, -u * 60), sz, Color(p.col, a), HORIZONTAL_ALIGNMENT_CENTER, 10)
	# letterbox and round title
	if letterbox > 0.01:
		var h := 130.0 * letterbox
		draw_rect(Rect2(0, 0, 1920, h), Color.BLACK)
		draw_rect(Rect2(0, 1080 - h, 1920, h), Color.BLACK)
		if title != "":
			_text(title, Vector2(960, 1080 - h + 82), 64, Color(1, 1, 1, letterbox), HORIZONTAL_ALIGNMENT_CENTER, 10)
		if subtitle != "":
			_text(subtitle, Vector2(960, h - 40), 34, Color(0.92, 0.8, 0.4, letterbox), HORIZONTAL_ALIGNMENT_CENTER, 6)
