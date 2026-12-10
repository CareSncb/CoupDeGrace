extends MiniBase
## RELÈVE-TOI ! (mini-game, data/modes.json "getup", rules in core/modes.gd getup_level): you are
## on the floor and the chicken referee counts. Tap as fast as you can to fill the bar before ten;
## the bar drains by itself. Each round the chicken counts faster, a tap fills less and the bar
## drains faster. Score: 10 per round you got up from + the counts left. Best: "getupBest".

var round_ := 0
var bar := 0.0         # 0..100
var count := 0
var count_t := 0.0     # seconds into the current count
var up_t := -1.0       # the champion getting up between rounds
var level: Dictionary = {}
var taps := 0
var ref: Referee
var look: Dictionary = {}
var shake := 0.0


func _ready() -> void:
	game_id = "getup"
	super._ready()
	look = GameData.player_look(save)
	ref = Referee.new()
	ref.chicken = true
	ref.z_index = 1
	add_child(ref)
	for a in OS.get_cmdline_user_args():  # captures: --demoGetup=play|end
		if a == "--demoGetup=play":
			_start(); round_ = 2; bar = 58.0; count = 6; score = 27
			level = Modes.getup_level(round_)
			ref.count(6, false)
		elif a == "--demoGetup=end":
			score = 52
			result = {"score": 52, "coins": 40, "best": true, "title": "K.-O. AU 4e ROUND", "rounds": 3}
			screen = "end"


func _start() -> void:
	super._start()
	round_ = 0
	taps = 0
	_round()


func _round() -> void:
	level = Modes.getup_level(round_)
	bar = 0.0
	count = 0
	count_t = 0.0
	up_t = -1.0
	ref.enter()


func _rules() -> Array:
	return ["Tu es au tapis… et c’est le POULET qui compte !", "Tape le plus vite possible pour remplir la barre",
		"et te relever avant qu’il arrive à 10.", "Chaque fois, il compte plus vite !"]


func _keys() -> String: return "N’importe quelle touche ou l’écran : TAPE, TAPE, TAPE !"


func _touch_dir(_p: Vector2) -> String: return "tap"


func _end_lines() -> Array:
	return [["Relevé %d fois" % int(result.get("rounds", 0)), PINK]]


func _play_input(_dir: String) -> void:
	if up_t >= 0.0: return
	bar = minf(100.0, bar + float(level.perTap))
	taps += 1
	shake = 1.0
	Sound.play("punch_light" if taps % 2 else "whoosh", -12.0, 1.0 + bar * 0.004)
	if bar >= 100.0: _got_up()


func _got_up() -> void:
	up_t = 0.0
	var pts := 10 + (10 - count)
	score += pts
	ref.leave()
	Sound.play("crowd_cheer", -4.0)
	pop("DEBOUT ! +%d" % pts, Vector2(760, 420), GOLD)


func _play(dt: float) -> void:
	shake = maxf(0.0, shake - dt * 8.0)
	if OS.get_cmdline_user_args().has("--demoGetup=play"): return
	if up_t >= 0.0:
		up_t += dt
		if up_t > 1.6:
			round_ += 1
			if round_ >= int(Modes.data().getup.rounds): _finish("INCREVABLE !", {"rounds": round_})
			else: _round()
		return
	bar = maxf(0.0, bar - float(level.drain) * dt)
	count_t += dt
	if count_t >= float(level.count) and ref._x < Referee.IN_X + 60.0:
		count_t = 0.0
		count += 1
		ref.count(count, false)
		Sound.play("count", -4.0, 1.0 + count * 0.02)
		if count >= 10:
			Sound.play("bell3", -2.0)
			_finish("K.-O. AU %s ROUND" % ("1er" if round_ == 0 else "%de" % (round_ + 1)), {"rounds": round_})
			ref.leave()


func _draw_room() -> void:
	# the ring seen from the side, the crowd behind the ropes
	draw_rect(Rect2(0, 0, 1920, 1080), Color("#1c1426"))
	for row in 4:
		for k in 26:
			var x := k * 76.0 + (38.0 if row % 2 else 0.0) - 20.0
			var y := 260.0 + row * 70.0 + sin(time * 5.0 + k * 1.3 + row) * 5.0
			var col := Color.from_hsv(fmod(k * 0.137 + row * 0.31, 1.0), 0.45, 0.35 + row * 0.06)
			draw_circle(Vector2(x, y), 22, col, true, -1.0, true)
			draw_rect(Rect2(x - 30, y + 18, 60, 60), col.darkened(0.3))
	draw_rect(Rect2(0, 760, 1920, 320), Color("#d8cdb4"))
	draw_rect(Rect2(0, 760, 1920, 14), Color("#b8ad94"))
	for i in 3:
		var y := 520.0 + i * 70.0
		draw_line(Vector2(0, y), Vector2(1920, y), INK, 14)
		draw_line(Vector2(0, y), Vector2(1920, y), [Color("#e0262f"), Color.WHITE, Color("#1f4fc0")][i], 8)


func _draw_idle() -> void:
	_champ(0.0, Vector2(-360, 40))


func _draw_play() -> void:
	var k := 0.0
	if up_t >= 0.0: k = minf(1.0, up_t / 0.5)
	else: k = bar / 100.0 * 0.25  # props himself up as the bar fills
	_champ(k)
	# the bar
	var r := Rect2(460, 170, 1000, 50)
	draw_rect(r.grow(6), INK)
	draw_rect(r, Color(0.12, 0.06, 0.14))
	var col := GREEN if bar > 66.0 else (GOLD if bar > 33.0 else RED)
	draw_rect(Rect2(r.position, Vector2(r.size.x * bar / 100.0, r.size.y)), col)
	_text("ROUND %d" % (round_ + 1), Vector2(240, 210), 46, PINK, 8, true, 400)
	_text("SCORE %d" % score, Vector2(1680, 210), 46, GOLD, 8, true, 400)
	if up_t < 0.0:
		var j := Vector2(sin(time * 50.0), cos(time * 43.0)) * 6.0 * shake
		_text("TAPE ! TAPE ! TAPE !", Vector2(760, 470) + j, 56 + int(6 * shake), GOLD, 10, true, 1000)


## The champion on the floor (0) getting up (1): rolls from lying to standing, gloves and all.
func _champ(k: float, at := Vector2.ZERO) -> void:
	var skin := Vec.pal(Color.html(String(look.skin)))
	var hair := Vec.pal(Color.html(String(look.get("hair", "#222222"))))
	var g: Dictionary = GameData.gear_pick("gloves", String(save.get("gloves", "classique")), save)
	var hip := Vector2(820, 830).lerp(Vector2(760, 720), k) + at
	var ang := lerpf(-PI / 2 + 0.12, 0.0, k)   # body angle: lying (head to the left) to upright
	var up := Vector2.from_angle(ang - PI / 2)
	var neck := hip + up * 230.0
	var side := up.orthogonal() * 120.0
	var shorts := Vec.pal(Color.html(String(look.get("shorts", "#0f8f7a"))))
	# legs
	for sd in [-1.0, 1.0]:
		var knee := hip + Vector2(sd * 60, 0).rotated(ang) + Vector2(140 + sd * 20, 10).lerp(Vector2(sd * 30, 120), k)
		var foot := knee + Vector2(130, 30).lerp(Vector2(sd * 10, 150), k)
		Vec.stroke(self, PackedVector2Array([hip, knee, foot]), INK, 62)
		Vec.stroke(self, PackedVector2Array([hip, knee, foot]), skin.base, 50)
		Vec.cel(self, Vec.ellipse(foot + Vector2(18, 0), Vector2(46, 26)), Vec.pal(Color("#1c1820")), 4, 0.5)
	var torso := PackedVector2Array([hip - side * 0.8, hip + side * 0.8, neck + side * 1.1, neck - side * 1.1])
	Vec.cel(self, torso, skin, 6, 0.7)
	Vec.cel(self, PackedVector2Array([hip - side * 0.9, hip + side * 0.9, hip + side * 0.95 + up * 70.0, hip - side * 0.95 + up * 70.0]), shorts, 5, 0.6)
	var mood := "dizzy" if k < 0.5 else "shout"
	draw_set_transform(neck + up * 105.0, ang, Vector2.ONE * 1.05)
	Head.draw(self, {"face": BoxAnimator.MOODS.get(mood, {}), "time": time}, look, skin, hair, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# arms: one glove pushing on the canvas, the other flapping as you tap
	for sd in [-1.0, 1.0]:
		var sh: Vector2 = neck + side * sd * 0.9
		var flap := shake * 30.0 if sd > 0 else 0.0
		var floor_hand := Vector2(neck.x + 40 + sd * 80, 860 + at.y - flap)  # pushing on the canvas
		var hand: Vector2 = floor_hand.lerp(sh + Vector2(sd * 90, -80), minf(1.0, k * 1.4))
		Vec.stroke(self, PackedVector2Array([sh, hand]), INK, 46)
		Vec.stroke(self, PackedVector2Array([sh, hand]), skin.base, 36)
		BoxerView.glove_icon(self, hand, 70, g)
