class_name Hud
extends Control
## Fight HUD.
##   top: a live portrait of each boxer in a medallion (his face reacts: hurt, dazed, panting),
##        a bevelled health bar with a damage trail that holds then drains, a white hit flash and a
##        shake, a heal glow, a shine sweep and a heartbeat when low; name plates, knockdown pips,
##        the opponent's weak-spot stars, and the round clock in a medallion with a time arc.
##   bottom left: the Coup de grace arrow (fills with liquid gold; full, it catches fire), the key
##        (stamina removed: Super Punch-Out has none).
## Pop-up words and the cinematic letterbox sit on top of everything.

const SKEW := 22.0
const P_BAR := Rect2(174, 87, 590, 34)
const O_BAR := Rect2(1156, 87, 590, 34)
const P_MED := Vector2(105, 101)
const O_MED := Vector2(1815, 101)
const MED_R := 53.0

var m: Match
var opp_view: BoxerView
var pl_view: BoxerView
var player_name := "TOI"  # the champion's name on the plate
var accent := Color("#e9c548")     # circuit colour: frames and medallions
var popups: Array = []
var letterbox := 0.0       # 0..1, eased in the scene
var title := ""
var subtitle := ""
var time := 0.0
var bars := {}              # side -> damage trail, hold, flash, shake, heal glow
var gauge := {"last": 0.0, "gain": 0.0, "loss": 0.0}
var weak_flash := 0.0
var heal := -1.0           # share of the heal used while the opponent is counted (-1: none)
var tip := {}              # Papy Rocco's tip: {text, t}
var trophy_q: Array = []   # trophies unlocked, shown one after the other: {name, t}
var gauge_at := Vector2(46, 930)  # moved up when the touch buttons take the bottom corners
var lock_max := 1                  # the arm lock's length when it was put on (for its bar)
var _font: Font
var _bold: FontVariation
var _portraits := {}        # side -> Part (cached face, repainted when the expression changes)
var _over: BoxerView.Part
var _veil: BoxerView.Part


func _ready() -> void:
	_font = ModernUI.regular()
	_bold = FontVariation.new()
	_bold.base_font = ModernUI.display()
	_bold.variation_embolden = 0.15
	_bold.variation_transform = Transform2D.IDENTITY  # sporty italic
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	for side in ["p", "o"]:
		bars[side] = {"trail": 1.0, "last": 1.0, "hold": 0.0, "flash": 0.0, "shake": 0.0, "heal": 0.0, "healFrom": 1.0}
		var holder := Node2D.new()
		holder.position = P_MED if side == "p" else O_MED
		holder.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		holder.draw.connect(_paint_medallion_back.bind(holder, side))
		add_child(holder)
		var face := BoxerView.Part.new()
		face.paint = _paint_portrait.bind(side)
		face.position = Vector2.ZERO
		face.scale = Vector2.ONE
		holder.add_child(face)
		_portraits[side] = face
	_over = BoxerView.Part.new()
	_over.paint = _paint_over
	add_child(_over)
	_veil = BoxerView.Part.new()
	_veil.paint = _paint_veil
	add_child(_veil)


func popup(text: String, col: Color, pos: Vector2, big := false) -> void:
	# words already on screen move up, so simultaneous words never overlap
	for p in popups:
		if absf(p.pos.x - pos.x) < 400: p.pos.y -= 92 if big else 66
	popups.append({"text": text, "col": col, "pos": pos, "t": 0.0, "big": big})


func _process(dt: float) -> void:
	time += dt
	for p in popups: p.t += dt
	if not tip.is_empty():
		tip.t += dt
		if tip.t > 5.0: tip = {}
	if not trophy_q.is_empty():
		trophy_q[0].t += dt
		if trophy_q[0].t > 3.2: trophy_q.pop_front()
		elif trophy_q[0].t - dt <= 0.0: Sound.play("unlock", -2.0, 1.0, 0.0)
	popups = popups.filter(func(p): return p.t < 1.1)
	weak_flash = maxf(0.0, weak_flash - dt * 1.5)
	if m != null:
		_track("p", m.player.health / float(m.t.player.health), dt)
		_track("o", m.opp.health / float(m.opp.def.health), dt)
		var mt := m.player.meter
		if mt > gauge.last + 0.5: gauge.gain = 1.0
		if mt < gauge.last - 5.0: gauge.loss = 1.0
		gauge.last = mt
		gauge.gain = maxf(0.0, gauge.gain - dt * 3.0)
		gauge.loss = maxf(0.0, gauge.loss - dt * 2.0)
	for side in _portraits:
		var v: BoxerView = pl_view if side == "p" else opp_view
		var face: BoxerView.Part = _portraits[side]
		if v != null and not v.pose.is_empty(): face.want(v._face_key())
		var holder := face.get_parent() as Node2D
		holder.position = (P_MED if side == "p" else O_MED) + _shake_of(bars[side])
		holder.modulate.a = 1.0 - letterbox
		holder.queue_redraw()
	_over.modulate.a = 1.0 - letterbox
	_over.queue_redraw()
	_veil.queue_redraw()
	queue_redraw()


## Damage trail: holds a moment where the health was, then drains to it; heals glow.
func _track(side: String, v: float, dt: float) -> void:
	var b: Dictionary = bars[side]
	if v < b.last - 0.0001:
		if b.hold <= 0.0: b.trail = maxf(b.trail, b.last)
		b.hold = 0.6
		b.flash = 1.0
		b.shake = minf(1.0, b.shake + (b.last - v) * 9.0)
	elif v > b.last + 0.0001:
		b.healFrom = minf(b.healFrom, b.last) if b.heal > 0.0 else b.last
		b.heal = 1.0
		b.trail = v
	b.last = v
	b.hold = maxf(0.0, b.hold - dt)
	if b.hold <= 0.0: b.trail = move_toward(b.trail, v, dt * (0.25 + (b.trail - v) * 2.5))
	b.trail = maxf(b.trail, v)
	b.flash = maxf(0.0, b.flash - dt * 6.0)
	b.shake = maxf(0.0, b.shake - dt * 3.0)
	b.heal = maxf(0.0, b.heal - dt * 0.8)


func _shake_of(b: Dictionary) -> Vector2:
	var s: float = b.shake * b.shake * 9.0
	return Vector2(sin(time * 71.0), cos(time * 57.0)) * s


# ---------------------------------------------------------------- text

func _text(s: String, pos: Vector2, size_px: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 8, bold := true, ci: CanvasItem = self) -> void:
	var w := 1200.0
	var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else (pos.x - w if align == HORIZONTAL_ALIGNMENT_RIGHT else pos.x)
	var f: Font = _bold if bold else _font
	if outline > 0: ci.draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, Color(0.06, 0.03, 0.09, col.a))
	ci.draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)


# ---------------------------------------------------------------- shapes

## A parallelogram leaning right (the HUD's sporty slant).
static func _slant(r: Rect2, skew: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(skew, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(skew, 0), Vector2(r.position.x, r.end.y)])


## A slanted strip from u0 to u1 (0..1) of a bar's inner rectangle, from the outer end when flipped.
static func _strip(r: Rect2, u0: float, u1: float, flip: bool, skew: float) -> PackedVector2Array:
	u0 = clampf(u0, 0.0, 1.0); u1 = clampf(u1, 0.0, 1.0)
	var a := r.end.x - r.size.x * u1 if flip else r.position.x + r.size.x * u0
	var b := r.end.x - r.size.x * u0 if flip else r.position.x + r.size.x * u1
	return PackedVector2Array([Vector2(a + skew, r.position.y), Vector2(b + skew, r.position.y), Vector2(b, r.end.y), Vector2(a, r.end.y)])


func _vgrad(poly: PackedVector2Array, top: Color, bottom: Color, ci: CanvasItem = self) -> void:
	if poly.size() < 3: return
	var y0 := poly[0].y
	var y1 := poly[0].y
	for p in poly:
		y0 = minf(y0, p.y); y1 = maxf(y1, p.y)
	var cols := PackedColorArray()
	for p in poly: cols.append(top.lerp(bottom, (p.y - y0) / maxf(1.0, y1 - y0)))
	ci.draw_polygon(poly, cols)


# ---------------------------------------------------------------- health

func _health_bar(side: String, base: Rect2, v: float, hi: Color, lo: Color, flip: bool) -> void:
	var b: Dictionary = bars[side]
	var r := Rect2(base.position + _shake_of(b)*0.45,base.size)
	ModernUI.panel(self,r,Color("#08131e"),Color("#415364"),8)
	var inner := r.grow(-5)
	var width := inner.size.x * clampf(v,0,1)
	var trail := inner.size.x * clampf(float(b.trail),0,1)
	if trail > width:
		draw_rect(Rect2(inner.end.x-trail if flip else inner.position.x,inner.position.y,trail,inner.size.y),Color("#f4b39b"))
	if width > 0.0:
		var col := hi if v > 0.27 else Color("#ff534d")
		var rfill := Rect2(inner.end.x-width if flip else inner.position.x,inner.position.y,width,inner.size.y)
		ModernUI.bg(self,col.lightened(0.12),lo if v > 0.27 else Color("#b72235"),rfill)
		if b.flash > 0.0: draw_rect(rfill,Color(1,1,1,float(b.flash)*0.55))
	for i in range(1,10):
		var at := inner.position.x+inner.size.x*i/10.0
		draw_line(Vector2(at,inner.position.y+2),Vector2(at,inner.end.y-2),Color(0,0,0,0.18),2.0,true)



func _name_plate(label: String, x: float, right: bool) -> void:
	var r := Rect2(1156 if right else 174,39,590,44)
	var value := m.opp.health/float(m.opp.def.health) if right else m.player.health/float(m.t.player.health)
	var tag := "%d%%" % roundi(clampf(value,0,1)*100)
	var cr := ModernUI.RED if right else ModernUI.BLUE
	var name_r := Rect2(r.position.x+98 if right else r.position.x, r.position.y, r.size.x-98,r.size.y)
	ModernUI.text(self,label.to_upper(),name_r,37,Color.WHITE,HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT)
	ModernUI.text(self,tag,Rect2(r.position.x if right else r.end.x-94,r.position.y,94,r.size.y),30,cr,HORIZONTAL_ALIGNMENT_LEFT if right else HORIZONTAL_ALIGNMENT_RIGHT)



func _kd_pips(n: int, x: float, right: bool) -> void:
	var label := "CHUTES"
	ModernUI.text(self,label,Rect2(x-120 if not right else x+62,130,110,30),21,ModernUI.MUTED,HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT,false)
	for i in 3:
		var c := Vector2(x+(-i if right else i)*27.0,145)
		draw_circle(c,9.0,Color("#ff6654") if i < n else Color("#425360"),true,-1.0,true)
		draw_arc(c,9.0,0,TAU,24,Color("#a8b7c3"),1.5,true)



func _weak_stars(n: int, of: int, right: float) -> void:
	var plate := _slant(Rect2(right - 300, 194, 300, 40), 12)
	_vgrad(plate, Color(0.12, 0.07, 0.16, 0.85), Color(0.05, 0.02, 0.08, 0.85))
	_text("POINT FAIBLE", Vector2(right - 280, 221), 17, Color("#ffd84a"), HORIZONTAL_ALIGNMENT_LEFT, 0)
	for i in of:
		var c := Vector2(right - 92 + i * 32, 215)
		var on := i < n
		var pulse := 1.0 + (0.25 * sin(time * 10.0) if on and i == n - 1 else 0.0) + weak_flash * 0.4
		var st := Fx.star(c, 13 * pulse, 5.5 * pulse, 5, -PI / 2)
		if on:
			draw_colored_polygon(Fx.star(c, 20 * pulse, 8 * pulse, 5, -PI / 2), Color(1, 0.85, 0.2, 0.25))
			_vgrad(st, Color("#fff6b0"), Color("#ffb000"))
		else:
			draw_colored_polygon(st, Color(0.1, 0.05, 0.12, 0.85))
		Vec.outline(self, st, Color(0.06, 0.03, 0.09) if on else Color(1, 1, 1, 0.35), 2.5)


# ---------------------------------------------------------------- portraits

func _paint_medallion_back(holder: Node2D, side: String) -> void:
	var b: Dictionary = bars[side]
	var col := ModernUI.BLUE if side == "p" else ModernUI.RED
	holder.draw_circle(Vector2.ZERO,MED_R,Color("#152b37"),true,-1.0,true)
	holder.draw_circle(Vector2.ZERO,MED_R-5,col.darkened(0.65),true,-1.0,true)
	if b.flash > 0.0: holder.draw_circle(Vector2.ZERO,MED_R,Color(1,0.2,0.15,float(b.flash)*0.45),true,-1.0,true)



func _paint_portrait(ci: CanvasItem, side: String) -> void:
	var v: BoxerView = pl_view if side == "p" else opp_view
	if v == null or v.pose.is_empty() or v.look.is_empty(): return
	if side == "o" and v.bitmap_texture != null:
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var n := 8 if v.bitmap_state == "hit" else (11 if v.bitmap_state in ["stunned","down","ko"] else 0)
		ci.draw_texture_rect_region(v.bitmap_texture,Rect2(-MED_R,-MED_R,MED_R*2,MED_R*2),Rect2(n%4*144+26,int(n/4)*144+4,92,92))
		return
	var face_pose := {"face":v.pose.get("face",{}),"time":v.pose.get("time",0.0),"flash":v.pose.get("flash",0.0),"jaw":v.pose.get("jaw",0.0)}
	ci.draw_set_transform(Vector2(0,8),0.0,Vector2.ONE*0.92)
	Head.draw(ci,face_pose,v.look,v._skin,v._hair,false)
	ci.draw_set_transform(Vector2.ZERO)



func _paint_over(ci: CanvasItem) -> void:
	if m == null: return
	for side in ["p","o"]:
		var c: Vector2 = (P_MED if side=="p" else O_MED)+_shake_of(bars[side])
		var col := ModernUI.BLUE if side=="p" else ModernUI.RED
		ci.draw_arc(c,MED_R+2,0,TAU,64,col,4.0,true)
		ci.draw_arc(c,MED_R+7,0,TAU,64,Color("#0c1722"),3.0,true)



func _gauge() -> void:
	var p := m.player
	var charges := int(m.t.meter.charges)
	var per := float(m.t.meter.perCharge)
	var fill := clampf(p.meter/(per*charges),0,1)
	var lit := fill >= 0.999
	var origin := gauge_at
	var r := Rect2(origin,Vector2(420,93))
	var element_color: Color = {"glace":Color("#8de8ff"),"foudre":Color("#ffe164")}.get(String(p.element),ModernUI.GOLD)
	ModernUI.panel(self,r,Color("#101e2aef"),element_color if lit else Color("#506271"),17,2)
	ModernUI.text(self,"COUP DE GRÂCE",Rect2(origin+Vector2(18,9),Vector2(248,34)),29,element_color)
	var status := "PRÊT !" if p.charges() > 0 else "%d%%" % roundi(fill*100)
	ModernUI.text(self,status,Rect2(origin+Vector2(266,9),Vector2(136,34)),28,Color.WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
	var w := (384.0-(charges-1)*7.0)/maxi(1,charges)
	for i in charges:
		var br := Rect2(origin+Vector2(18+i*(w+7.0),53),Vector2(w,23))
		ModernUI.panel(self,br,Color("#314150"),Color.TRANSPARENT,5)
		var prog := clampf((p.meter-i*per)/per,0,1)
		if prog>0:
			ModernUI.panel(self,Rect2(br.position,Vector2(maxf(2,w*prog),br.size.y)),element_color.lerp(Color.WHITE,0.28 if lit else 0.0),Color.TRANSPARENT,5)
	if lit:
		var a := 0.24+0.20*sin(time*8.0)
		draw_rect(r.grow(3),Color(element_color,a),false,3)



func _key(kc: Vector2, lit: bool) -> void:
	var kr := Rect2(kc - Vector2(20, 18), Vector2(40, 36))
	draw_rect(kr.grow(2 + (2.0 * sin(time * 8.0) if lit else 0.0)), Color(1, 0.55, 0.2, 0.95) if lit else Color(1, 1, 1, 0.2))
	draw_rect(kr, Color(0.08, 0.04, 0.1))
	_text("V", kc + Vector2(0, 10), 26, Color("#ffd23a") if lit else Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_CENTER, 0, false)


# ---------------------------------------------------------------- main

func _draw() -> void:
	if m == null: return
	if letterbox < 0.98:
		ModernUI.panel(self,Rect2(30,26,770,158),Color("#101e2aeb"),Color("#50606e"),18,2)
		ModernUI.panel(self,Rect2(1120,26,770,158),Color("#101e2aeb"),Color("#50606e"),18,2)
		draw_rect(Rect2(48,28,143,4),ModernUI.BLUE)
		draw_rect(Rect2(1729,28,143,4),ModernUI.RED)
		var hp := m.player.health / float(m.t.player.health)
		var ho := m.opp.health / float(m.opp.def.health)
		_health_bar("p", P_BAR, hp, Color("#43e2c6"), Color("#13a78e"), false)
		_health_bar("o", O_BAR, ho, Color("#ff9d72"), Color("#e34442"), true)
		_name_plate("NINO" if GameData.story_fight and player_name == "TOI" else player_name, 214, false)
		var nick: String = m.opp.def.get("nickname", m.opp.def.name)
		_name_plate(nick.to_upper(), 1706, true)
		_kd_pips(int(m.round_kd.player), 682, false)
		_kd_pips(int(m.round_kd.opp), 1242, true)
		if m.opp.def.has("weakSpot"): _weak_stars(m.opp.weak_hits, int(m.t.weakSpot.knockdownAt), 1870)
		_clock()
		_gauge()
		_statuses()
	# pop-up words: overshoot in, drift up, fade
	for p in popups:
		var u: float = p.t / 1.1
		var k := Fx.pop_curve(u * 1.6)
		var a := 1.0 if u < 0.7 else 1.0 - (u - 0.7) / 0.3
		var sz := int((86 if p.big else 54) * k)
		if sz > 4: _text(p.text, p.pos + Vector2(0, -u * 60), sz, Color(p.col, a), HORIZONTAL_ALIGNMENT_CENTER, 10)
	if not trophy_q.is_empty(): _trophy_banner(trophy_q[0])
	if not tip.is_empty(): _tip_bubble()
	if heal >= 0.0: _heal_prompt()


## Status plates under the health bars: your locked arm (with what is left of the lock and how to
## free it), his frost and his rage.
func _attack_hint() -> String:
	var o := m.opp
	if m.phase == "fight" and o.state == "recover" and m.player.riposte > 0: return "RIPOSTE !"
	if m.phase != "fight" or o.move == null or o.state not in ["telegraph", "feint"]: return ""
	if o.state == "feint" and m.def.get("feintsSilent", false): return ""
	if o.move.get("blockable", false): return "GARDE"
	var left: bool = o.move.avoid.has("dodgeL")
	var right: bool = o.move.avoid.has("dodgeR")
	if not left and not right: return "BAISSE-TOI"
	if not m.diff.get("coach", false) and o.move.cue != "none": return "ESQUIVE"
	if left and right: return "GAUCHE OU DROITE"
	return "GAUCHE" if left else "DROITE"


func _statuses() -> void:
	var signal_text := _attack_hint()
	if not signal_text.is_empty():
		var tip_r := Rect2(1260,248,430,54)
		ModernUI.panel(self,tip_r,Color("#111d2bd9"),ModernUI.BLUE if signal_text=="RIPOSTE !" else Color("#5e7484"),12)
		ModernUI.text(self,signal_text,tip_r.grow(-8),30,ModernUI.BLUE if signal_text=="RIPOSTE !" else Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	var p := m.player
	if p.stamina < float(m.t.stamina.max):
		var ratio := p.stamina / float(m.t.stamina.max)
		draw_rect(Rect2(174, 157, 212, 10), Color.BLACK)
		draw_rect(Rect2(176, 159, 208 * ratio, 6), Color("#ffe28a"))
		_text("ESSOUFFLÉ" if p.winded else "ENDURANCE", Vector2(400, 168), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 4)
	if p.lock > 0:
		lock_max = maxi(lock_max, p.lock)
		# under the health bar, or under the gauge when the touch layout moved it up there
		var top := 201.0 if gauge_at.y > 500.0 else gauge_at.y + 108.0
		var r := Rect2(Vector2(P_BAR.position.x - 20.0, top), Vector2(430, 64))
		var pl := _slant(r, 16)
		var pulse := 0.5 + 0.5 * sin(time * 9.0)
		_vgrad(pl, Color(0.45, 0.05, 0.08, 0.92), Color(0.18, 0.02, 0.04, 0.92))
		Vec.outline(self, pl, Color(1, 0.35, 0.3, 0.6 + 0.4 * pulse), 3)
		# a little striped cuff icon
		var ic := r.position + Vector2(40, 32)
		for i in 4:
			draw_rect(Rect2(ic + Vector2(-22 + i * 11, -10), Vector2(11, 20)), Color.WHITE if i % 2 == 0 else Color(0.1, 0.1, 0.12))
		draw_rect(Rect2(ic + Vector2(-22, -10), Vector2(44, 20)), Color.BLACK, false, 2.0)
		_text("BRAS %s BLOQUÉ" % ("GAUCHE" if p.lock_hand == "L" else "DROIT"), r.position + Vector2(76, 28), 22, Color("#ffd0c8"), HORIZONTAL_ALIGNMENT_LEFT, 5)
		var keyname := "X" if p.lock_hand == "L" else "C"
		if GameData.touch_ui(): keyname = "G" if p.lock_hand == "L" else "D"
		_text("Secoue-le : tape %s !" % keyname, r.position + Vector2(76, 52), 15, Color(1, 1, 1, 0.6 + 0.4 * pulse), HORIZONTAL_ALIGNMENT_LEFT, 4)
		var k := float(p.lock) / float(lock_max)
		draw_rect(Rect2(r.position + Vector2(300, 40), Vector2(110, 10)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(r.position + Vector2(300, 40), Vector2(110 * k, 10)), Color("#ff5a4a"))
	else:
		lock_max = 1
	var o := m.opp
	var x := 1570.0
	if o.frost > 0:
		var r2 := Rect2(Vector2(x, 320.0), Vector2(300, 46))
		var pl2 := _slant(r2, 14)
		_vgrad(pl2, Color(0.75, 0.95, 1.0, 0.92), Color(0.2, 0.55, 0.8, 0.92))
		Vec.outline(self, pl2, Color(1, 1, 1, 0.8), 3)
		_text("GELÉ : RALENTI", r2.position + Vector2(150, 31), 20, Color("#0d3550"), HORIZONTAL_ALIGNMENT_CENTER, 0)
		x -= 320
	if o.raged:
		var r3 := Rect2(Vector2(x, 320.0), Vector2(220, 46))
		var pl3 := _slant(r3, 14)
		_vgrad(pl3, Color(1.0, 0.35, 0.2, 0.92), Color(0.5, 0.05, 0.05, 0.92))
		Vec.outline(self, pl3, Color(1, 0.8, 0.3, 0.5 + 0.5 * sin(time * 12.0)), 3)
		_text("EN RAGE !", r3.position + Vector2(110, 31), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 5)


## While the opponent is on the floor: tap to win back health, with what is left to win.
func _heal_prompt() -> void:
	var done := heal >= 1.0
	var c := Vector2(500, 372)
	var pulse := 1.0 + (0.0 if done else 0.08 * absf(sin(time * 9.0)))
	var r := Rect2(c - Vector2(250, 44) * pulse, Vector2(500, 88) * pulse)
	var poly := _slant(r, 18)
	_vgrad(poly, Color(0.05, 0.25, 0.14, 0.92), Color(0.02, 0.1, 0.06, 0.92))
	Vec.outline(self, poly, Color("#7dffb0"), 3)
	# heart
	var hc := r.position + Vector2(52, 44 * pulse)
	draw_circle(hc + Vector2(-9, -6), 12, Color("#ff4f6a"))
	draw_circle(hc + Vector2(9, -6), 12, Color("#ff4f6a"))
	draw_colored_polygon(PackedVector2Array([hc + Vector2(-20, -1), hc + Vector2(20, -1), hc + Vector2(0, 22)]), Color("#ff4f6a"))
	var label := "VIE RÉCUPÉRÉE AU MAX !" if done else ("TAPE VITE : RÉCUPÈRE !" if GameData.touch_ui() else "FRAPPE VITE : RÉCUPÈRE !")
	_text(label, r.position + Vector2(92, 40 * pulse), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 5)
	var bar := Rect2(r.position + Vector2(92, 54 * pulse), Vector2(360, 12))
	draw_rect(bar, Color(0, 0, 0, 0.5))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(heal, 0.0, 1.0), bar.size.y)), Color("#7dffb0"))


## Shows a tip from Papy Rocco under the opponent's bar for a few seconds.
func hint(text: String) -> void:
	tip = {"text": text, "t": 0.0}


func _tip_bubble() -> void:
	var t: float = tip.t
	var a := clampf(t / 0.25, 0.0, 1.0) * clampf((5.0 - t) / 0.4, 0.0, 1.0)
	var w := minf(1100.0, _font.get_string_size(String(tip.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 70.0)
	var r := Rect2(960 - w / 2, 600 + (1.0 - a) * 30.0, w, 92)
	var poly := _slant(r, 18)
	draw_colored_polygon(poly, Color(0.98, 0.95, 0.86, 0.95 * a))
	Vec.outline(self, poly, Color(0.05, 0.03, 0.08, a), 4)
	_text("PAPY ROCCO", r.position + Vector2(34, 32), 20, Color(0.75, 0.2, 0.1, a), HORIZONTAL_ALIGNMENT_LEFT, 0)
	_text(String(tip.text), r.position + Vector2(34, 70), 26, Color(0.1, 0.06, 0.12, a), HORIZONTAL_ALIGNMENT_LEFT, 0, false)


func trophy(t: Dictionary) -> void:
	trophy_q.append({"name": String(t.name), "desc": String(t.desc), "t": -0.3 * trophy_q.size()})


## A gold banner sliding down under the clock: TROPHÉE DÉBLOQUÉ, the name, what it was for.
func _trophy_banner(q: Dictionary) -> void:
	var t: float = q.t
	if t < 0.0: return
	var k := clampf(t / 0.3, 0.0, 1.0) * clampf((3.2 - t) / 0.3, 0.0, 1.0)
	var y := lerpf(-140.0, 190.0, Fx.pop_curve(clampf(t / 0.35, 0.0, 1.0))) if t < 2.9 else lerpf(-140.0, 190.0, k)
	var r := Rect2(560, y, 800, 118)
	var poly := _slant(r, 26)
	_vgrad(poly, Color(0.16, 0.1, 0.02, 0.95), Color(0.05, 0.03, 0.0, 0.95))
	Vec.outline(self, poly, Color("#ffd23a"), 4)
	draw_colored_polygon(Fx.star(r.position + Vector2(78, 59), 38, 16, 5, time), Color("#ffd23a"))
	draw_colored_polygon(Fx.star(r.position + Vector2(78, 59), 20, 9, 5, time), Color("#fff3b0"))
	_text("TROPHÉE DÉBLOQUÉ !", r.position + Vector2(140, 36), 22, Color("#ffd23a"), HORIZONTAL_ALIGNMENT_LEFT, 5)
	_text(q.name, r.position + Vector2(140, 76), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 7)
	_text(q.desc, r.position + Vector2(140, 104), 17, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_LEFT, 0, false)


func _clock() -> void:
	var r := Rect2(822,26,276,160)
	ModernUI.panel(self,r,Color("#0d1824f2"),Color("#667887"),18)
	var secs := maxi(0,ceili(m.time_left/60.0))
	var last := m.time_left<600 and m.phase=="fight"
	ModernUI.text(self,"ROUND %d" % m.round,Rect2(839,37,242,32),25,ModernUI.MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	ModernUI.text(self,"%d:%02d" % [secs/60,secs%60],Rect2(838,70,244,72),66,ModernUI.RED if last else Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	var fill := clampf(m.time_left/(float(m.t.match.roundSeconds)*60.0),0,1)
	var br := Rect2(846,157,228,9)
	ModernUI.panel(self,br,Color("#374855"),Color.TRANSPARENT,4)
	if fill>0.0: ModernUI.panel(self,Rect2(br.position,Vector2(br.size.x*fill,br.size.y)),ModernUI.RED if last else ModernUI.GOLD,Color.TRANSPARENT,4)



func _paint_veil(ci: CanvasItem) -> void:
	if letterbox <= 0.01: return
	var h := 130.0 * letterbox
	ci.draw_rect(Rect2(0, 0, 1920, h), Color.BLACK)
	ci.draw_rect(Rect2(0, 1080 - h, 1920, h), Color.BLACK)
	if title != "":
		_text(title, Vector2(960, 1080 - h + 82), 64, Color(1, 1, 1, letterbox), HORIZONTAL_ALIGNMENT_CENTER, 10, true, ci)
	if subtitle != "":
		_text(subtitle, Vector2(960, h - 40), 34, Color(0.92, 0.8, 0.4, letterbox), HORIZONTAL_ALIGNMENT_CENTER, 6, true, ci)
