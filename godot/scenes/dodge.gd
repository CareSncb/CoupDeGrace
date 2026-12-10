extends MiniBase
## ESQUIVE-TOMATES (mini-game, data/modes.json "dodge", rules in core/modes.gd): the crowd throws
## tomatoes at you. From the left: dodge right. From the right: dodge left. Straight at you: duck.
## A dodge lasts `window` seconds, so dodging too early is as bad as too late. Three hearts; each
## throw flies a little faster. The first `hint` throws show the way to go. Best: "dodgeBest".

const FROM := {"L": Vector2(330, 360), "R": Vector2(1590, 360), "C": Vector2(960, 300)}
const HEAD := Vector2(960, 640)
const WIND := 0.35   # the thrower raises the tomato before it flies

var hearts := 3
var n := 0                     # throws so far
var throw_: Dictionary = {}    # {from, t, flight, state: fly|past|hit}
var wait := 0.0                # seconds before the next throw
var dodge: Dictionary = {}     # {dir, t}
var splat_t := -1.0
var best_run := 0
var run := 0
var look: Dictionary = {}


func _ready() -> void:
	game_id = "dodge"
	super._ready()
	look = GameData.player_look(save)
	for a in OS.get_cmdline_user_args():  # captures: --demoDodge=play|end
		if a == "--demoDodge=play":
			_start(); n = 3; score = 3; hearts = 2
			throw_ = {"from": "R", "t": WIND + 0.7, "flight": 1.4, "state": "fly"}
		elif a == "--demoDodge=end":
			score = 27
			result = {"score": 27, "coins": 13, "best": true, "title": "TROIS TOMATES !", "run": 14}
			screen = "end"


func _D() -> Dictionary: return Modes.data().dodge


func _start() -> void:
	super._start()
	hearts = int(_D().hearts)
	n = 0; run = 0; best_run = 0
	throw_ = {}
	dodge = {}
	wait = 0.8


func _rules() -> Array:
	return ["Le public n’est pas content : il te lance des tomates !", "Tomate de gauche : esquive à DROITE. De droite : à GAUCHE.",
		"Tout droit sur toi : BAISSE-TOI ! Pas trop tôt, pas trop tard…", "3 tomates dans la figure et c’est fini !"]


func _keys() -> String: return "← → pour esquiver, ↓ pour te baisser  •  Sur l’écran : côtés et bas"


func _touch_dir(p: Vector2) -> String:
	if p.y > 760 and p.x > 640 and p.x < 1280: return "down"
	return "left" if p.x < 960 else "right"


func _end_lines() -> Array:
	return [["Plus longue série : %d" % int(result.get("run", 0)), PINK]]


func _play_input(dir: String) -> void:
	if dir == "tap": return
	if not dodge.is_empty() and float(dodge.t) < float(_D().window): return  # still dodging
	dodge = {"dir": dir, "t": 0.0}
	Sound.play("whoosh", -8.0, 1.1)


func _play(dt: float) -> void:
	if OS.get_cmdline_user_args().has("--demoDodge=play"): return
	if splat_t >= 0.0:
		splat_t += dt
		if splat_t > 1.0: splat_t = -1.0
	if not dodge.is_empty():
		dodge.t = float(dodge.t) + dt
		if float(dodge.t) > float(_D().window) + 0.1: dodge = {}
	if throw_.is_empty():
		wait -= dt
		if wait <= 0.0:
			var f: String = ["L", "R", "C"][randi() % 3]
			throw_ = {"from": f, "t": 0.0, "flight": Modes.dodge_flight(n), "state": "fly"}
		return
	throw_.t = float(throw_.t) + dt
	var u := _u()
	if String(throw_.state) == "fly" and u >= 1.0: _resolve()
	elif String(throw_.state) != "fly" and float(throw_.t) > WIND + float(throw_.flight) * 1.5:
		throw_ = {}
		n += 1
		wait = float(_D().gap)
		if hearts <= 0: _finish("TROIS TOMATES !", {"run": best_run})


## 0..1 along the flight (past 1 when dodged and flying on).
func _u() -> float:
	return maxf(0.0, (float(throw_.t) - WIND) / float(throw_.flight))


func _resolve() -> void:
	var need := Modes.dodge_need(String(throw_.from))
	var ok := not dodge.is_empty() and String(dodge.dir) == need and float(dodge.t) <= float(_D().window)
	if ok:
		throw_.state = "past"
		score += 1
		run += 1
		best_run = maxi(best_run, run)
		Sound.play("whoosh", -4.0, 0.8)
		var words := ["OUF !", "RATÉ, LE PUBLIC !", "PILE POIL !", "TROP FORT !", "OLÉ !"]
		pop(String(words[n % words.size()]) if run < 5 else "SÉRIE ×%d !" % run, Vector2(960, 330), GOLD if run >= 5 else Color.WHITE)
	else:
		throw_.state = "hit"
		hearts -= 1
		run = 0
		splat_t = 0.0
		Sound.play("gag_sauce", -2.0)
		pop("SPLOTCH !", Vector2(960, 330), RED)


## Where the player stands, pushed by the dodge (0..1 in, held, then back).
func _offset() -> Vector2:
	if dodge.is_empty(): return Vector2.ZERO
	var t := float(dodge.t)
	var w := float(_D().window)
	var k := minf(1.0, t / 0.08) * (1.0 if t < w - 0.05 else maxf(0.0, (w + 0.1 - t) / 0.15))
	match String(dodge.dir):
		"left": return Vector2(-300, 30) * k
		"right": return Vector2(300, 30) * k
		"down": return Vector2(0, 190) * k
	return Vector2.ZERO


func _draw_room() -> void:
	# the arena: dark stands full of people, the ropes, the canvas
	draw_rect(Rect2(0, 0, 1920, 1080), Color("#1c1426"))
	for row in 5:
		for k in 26:
			var x := k * 76.0 + (38.0 if row % 2 else 0.0) - 20.0
			var y := 220.0 + row * 70.0 + sin(time * 4.0 + k * 1.7 + row) * 4.0
			var col := Color.from_hsv(fmod(k * 0.137 + row * 0.31, 1.0), 0.45, 0.35 + row * 0.06)
			draw_circle(Vector2(x, y), 22, col, true, -1.0, true)
			draw_rect(Rect2(x - 30, y + 18, 60, 60), col.darkened(0.3))
	draw_rect(Rect2(0, 600, 1920, 480), Color("#d8cdb4"))
	for i in 3:
		var y := 560.0 + i * 46.0
		draw_line(Vector2(0, y), Vector2(1920, y), INK, 14)
		draw_line(Vector2(0, y), Vector2(1920, y), [Color("#e0262f"), Color.WHITE, Color("#1f4fc0")][i], 8)


func _draw_idle() -> void:
	_champ(Vector2(-650, 60))


func _draw_play() -> void:
	# the thrower's hand going up, then the tomato
	if not throw_.is_empty():
		var s: Vector2 = FROM[String(throw_.from)]
		var u := _u()
		if float(throw_.t) < WIND:
			var lift := float(throw_.t) / WIND
			draw_circle(s + Vector2(0, 40 - lift * 50), 34, Color("#c98a62"), true, -1.0, true)
			_text("!", s + Vector2(0, -60), 80, RED, 10, true, 200)
		if n < int(_D().hint) and String(throw_.state) == "fly":
			var need := Modes.dodge_need(String(throw_.from))
			var arrow: String = {"left": "◀ À GAUCHE", "right": "À DROITE ▶", "down": "▼ BAISSE-TOI"}[need]
			_text(String(arrow), Vector2(960, 470), 54, GREEN, 9, true, 900)
	_champ(_offset())
	if not throw_.is_empty() and float(throw_.t) >= WIND and String(throw_.state) != "hit":
		var s: Vector2 = FROM[String(throw_.from)]
		var u := _u()
		var p := s.lerp(HEAD, u) + Vector2(0, -280.0 * sin(PI * minf(u, 1.0)))
		if u > 1.0: p = HEAD + (HEAD - s).normalized() * (u - 1.0) * 1400.0
		var r := 30.0 + 70.0 * u
		var c := Vec.pal(Color("#e0262f"))
		Vec.cel(self, Vec.ellipse(p, Vector2(r, r * 0.92), time * 6.0), c, 4, 0.8)
		for j in 3: draw_line(p + Vector2(0, -r * 0.8), p + Vector2(0, -r * 0.8) + Vector2.from_angle(-PI / 2 + (j - 1) * 0.6) * r * 0.5, Color("#3d9a3a"), maxf(3.0, r * 0.12))
		draw_circle(p + Vector2(-r * 0.3, -r * 0.3), r * 0.18, Color(1, 1, 1, 0.5), true, -1.0, true)
	# hearts and score
	for i in int(_D().hearts):
		var c := Vector2(110 + i * 90, 210)
		var full := i < hearts
		_heart(c, Color("#ff3b5c") if full else Color(0.3, 0.2, 0.3))
	_text("ESQUIVES : %d" % score, Vector2(1620, 210), 50, GOLD, 9, true, 600)
	if splat_t >= 0.0: _splat(1.0 - splat_t)


func _heart(c: Vector2, col: Color) -> void:
	var poly := PackedVector2Array()
	for i in 32:
		var t := i * TAU / 32.0
		poly.append(c + Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * 2.2)
	Vec.cel(self, poly, Vec.pal(col), 4, 0.6)


## The champion seen from behind, guard up, at the bottom of the screen.
func _champ(off: Vector2) -> void:
	var base := Vector2(960, 860) + off
	var skin := Vec.pal(Color.html(String(look.skin)))
	var torso := Vec.path(base + Vector2(-170, -60)).quad(base + Vector2(0, -110), base + Vector2(170, -60)).line(base + Vector2(130, 260)).line(base + Vector2(-130, 260)).done()
	Vec.cel(self, torso, skin, 6, 0.7)
	Vec.stroke(self, PackedVector2Array([base + Vector2(0, -60), base + Vector2(0, 240)]), Color(skin.deep, 0.6), 4)
	draw_set_transform(base + Vector2(0, -200), 0.0, Vector2.ONE * 1.45)
	Head.draw(self, {"face": {}, "time": time}, look, skin, Vec.pal(Color.html(String(look.get("hair", "#222222")))), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var g: Dictionary = GameData.gear_pick("gloves", String(save.get("gloves", "classique")), save)
	for sd in [-1.0, 1.0]:
		BoxerView.glove_icon(self, base + Vector2(sd * 220, -70 + sin(time * 3.0 + sd) * 6), 95, g)


func _splat(a: float) -> void:
	var poly := PackedVector2Array()
	for i in 20: poly.append(Vector2(960, 520) + Vector2.from_angle(i * TAU / 20.0) * (380.0 + 90.0 * sin(i * 2.1)))
	draw_colored_polygon(poly, Color("#d0242a", 0.85 * a))
	for i in 6: draw_line(Vector2(700 + i * 100, 720), Vector2(700 + i * 100, 840 + i * 30), Color("#d0242a", 0.85 * a), 26)
