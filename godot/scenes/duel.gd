extends Node2D
## Duel entre amis: an online fight between two friends, from a room code.
##
## Lobby: create a room (a 4-character code to give the friend) or join one (type the code).
## Both machines then run the same Duel (core/duel.gd) in lockstep through NetLink (net/net_link.gd):
## each sees their own boxer from behind and the friend from the front, with the CPU opponents'
## gestures (render/duel_anim.gd). After the fight: rematch or leave.
##
## Same controls as a fight (keyboard, pad, on-screen joystick). The relay address comes from
## data/net.json, or --relay=ws://host:port on the command line.
## Tests and captures (after --): --practice (the friend is a local bot, no network),
## --bot (our own inputs from the bot too), --host=CODE / --join=CODE (skip the lobby),
## --quitAtEnd (prints "DUEL_END winner method hash" and quits), --still=png --at=N.

const STEP := 1.0 / 60.0
const OPP_POS := Vector2(960, 690)
const OPP_SCALE := 1.22
const PL_POS := Vector2(960, 1150)
const PL_SCALE := 1.28
const INK := Color(0.05, 0.02, 0.06)
const KITS := [{"shorts": "#0f8f7a", "gloves": "#16b59a", "name": "VERT"}, {"shorts": "#a8222c", "gloves": "#e23b3b", "name": "ROUGE"}]
const Fight = preload("res://scenes/fight.gd")

var mode := "lobby"        # lobby, join, waiting, fight
var lobby_sel := 0
var typed := ""
var notice := ""           # a message shown in the lobby (friend left, room full...)
var link: NetLink
var practice := false
var bot := false
var quit_at_end := false
var relay := "ws://127.0.0.1:8787"
var my_super := 1
var their_super := -1
var their_look: Dictionary = {}   # the friend's champion (from hello), checked by _safe_look
var their_name := "TON AMI"
var my_name := "TOI"
var want_rematch := [false, false]

var duel: Duel
var me := 0
var sim := 0               # next frame to simulate
var sent := -1             # last frame our input was sent for
var acc := 0.0
var time := 0.0
var over_t := 0.0
var pressed := {}
var held := {}
var memo := {"hitN": 0, "hitDir": 1.0, "hitHigh": true, "hitBig": false, "pHit": "head", "pHitDir": 1.0, "pHitN": 0}
var trauma := 0.0
var title := ""
var popups: Array = []
var args := {}

var cam: Camera2D
var ring: Ring
var referee: Referee
var foe_view: BoxerView
var my_view: BoxerView
var anim_f: BoxAnimator
var anim_m: BoxAnimator
var manga: MangaFx
var cutin: SuperCutin
var touch: TouchPad
var ui: Node2D
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="): args[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
		elif a.begins_with("--"): args[a.substr(2)] = true
	practice = args.has("practice")
	bot = args.has("bot")
	quit_at_end = args.has("quitAtEnd")
	var net: Dictionary = GameData.load_json("res://data/net.json")
	relay = String(args.get("relay", net.get("relay", relay)))
	my_super = GameData.equipped_super()
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	cam = Camera2D.new()
	cam.position = Vector2(960, 540)
	add_child(cam)
	ring = Ring.new()
	ring.set_circuit("argent", Color("#3a7bd5"))
	add_child(ring)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	ui = _Ui.new()
	ui.scene = self
	layer.add_child(ui)
	link = NetLink.new()
	add_child(link)
	link.started.connect(_on_started)
	link.message.connect(_on_message)
	link.ended.connect(_on_ended)
	Sound.music("title")
	if practice:
		_begin(0, 1)
	elif args.has("host"):
		_open(String(args.host))
	elif args.has("join"):
		_open(String(args.join))


# ---------------------------------------------------------------- lobby and link

func _open(room: String) -> void:
	notice = ""
	mode = "waiting"
	their_super = -1
	link.delay = int(GameData.tuning().duel.inputDelay)
	link.open(relay, room)


func _on_started() -> void:
	var sv := GameData.load_save()
	my_name = GameData.champ_name(sv)
	link.send({"t": "hello", "super": my_super, "look": GameData.player_look(sv), "name": GameData.champ_name(sv)})
	_maybe_begin()


func _on_message(msg: Dictionary) -> void:
	match String(msg.get("t", "")):
		"hello":
			their_super = int(msg.get("super", 1))
			their_look = _safe_look(msg.get("look", {}))
			their_name = String(msg.get("name", "TON AMI")).left(12).to_upper() if msg.get("name") is String else "TON AMI"
			_maybe_begin()
		"rematch":
			want_rematch[1 - me] = true
			_maybe_rematch()


## Keeps only what a look may hold (it comes from the other phone): known keys, valid colours,
## known accessories.
func _safe_look(l) -> Dictionary:
	if not (l is Dictionary): return {}
	var out := {}
	for k in ["skin", "skinShade", "hair", "eyes", "shorts", "trim", "gloves", "gloveTrim", "glovePatternColor"]:
		var v = l.get(k)
		if not (v is String and Color.html_is_valid(v)): return {}
		out[k] = v
	var st = l.get("hairStyle")
	out["hairStyle"] = st if st is String and st in ["short", "slick", "buzz", "bald", "afro", "bun", "ponytail", "long", "mohawk"] else "short"
	var pat = l.get("glovePattern")
	out["glovePattern"] = pat if pat is String and pat in ["", "stars", "leopard", "flames", "stripes", "dots", "bolt"] else ""
	var acc: Array = []
	for a in (l.get("acc", []) if l.get("acc") is Array else []):
		if a is String and a in ["freckles", "beard", "scar", "monocle", "goggles", "headband", "bandana", "flower", "toque", "helmet", "ears", "dinohood", "crown"]: acc.append(a)
	out["acc"] = acc
	out["moustache"] = l.get("moustache") == true
	out["gloveWire"] = l.get("gloveWire") == true
	out["jaw"] = "square"; out["nose"] = "button"
	return out


func _maybe_begin() -> void:
	if link.state == "ready" and their_super > 0 and mode != "fight":
		var s := [my_super, their_super] if link.index == 0 else [their_super, my_super]
		_begin(link.index, 0, s)


func _on_ended(reason: String) -> void:
	if quit_at_end:
		print("DUEL_END ", reason)
		get_tree().quit()
		return
	notice = {"left": "Ton ami a quitté le duel.", "full": "Ce salon est déjà complet.", "lost": "La connexion a été perdue.",
		"desync": "Les deux parties ne sont plus d’accord : duel arrêté.", "error": "Impossible de joindre le serveur de duel."}.get(reason, "Duel terminé.")
	_back_to_lobby()


func _back_to_lobby() -> void:
	mode = "lobby"
	duel = null
	for n in [foe_view, my_view, referee, manga, cutin, touch]:
		if n != null and is_instance_valid(n): n.queue_free()
	foe_view = null; my_view = null; referee = null; manga = null; cutin = null; touch = null
	Sound.music("title")


func _leave() -> void:
	link.close()
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/title.tscn")


# ---------------------------------------------------------------- the fight

## Starts a duel: we are boxer mine. supers: each boxer's super punch.
func _begin(mine: int, _unused := 0, supers: Array = []) -> void:
	me = mine
	if supers.is_empty(): supers = [my_super, my_super]
	duel = Duel.new(GameData.tuning(), supers)
	sim = 0
	sent = link.delay - 1 if not practice else -1
	acc = 0.0
	over_t = 0.0
	want_rematch = [false, false]
	pressed = {}; held = {}
	mode = "fight"
	if referee == null: _build_views()
	Sound.music(["fight", "fight_bronze", "fight_argent", "fight_or", "fight_platine", "fight_sauvage"].pick_random())


func _build_views() -> void:
	referee = Referee.new()
	add_child(referee)
	var hero: Dictionary = GameData.load_json("res://data/player.json")
	var kf: Dictionary = KITS[1 - me]
	var km: Dictionary = KITS[me]
	var fl := hero.duplicate(true)
	fl["shorts"] = kf.shorts; fl["gloves"] = kf.gloves
	fl["jaw"] = "round"; fl["nose"] = "button"
	if not their_look.is_empty(): fl = their_look  # your friend's champion
	foe_view = BoxerView.new()
	foe_view.view = "front"
	foe_view.rim = ring.rim_color()
	foe_view.set_look(fl)
	add_child(foe_view)
	var ml := GameData.player_look(GameData.load_save())
	ml["shoulders"] = 1.1; ml["arms"] = 1.05
	my_view = BoxerView.new()
	my_view.view = "back"
	my_view.rim = ring.rim_color()
	my_view.set_look(ml)
	add_child(my_view)
	anim_f = BoxAnimator.new("front")
	anim_m = BoxAnimator.new("back")
	var layer := ui.get_parent()
	manga = MangaFx.new()
	layer.add_child(manga)
	layer.move_child(manga, 0)
	touch = TouchPad.new()
	touch.sink = _axis
	layer.add_child(touch)
	if args.has("touch"): touch.active = true
	cutin = SuperCutin.new()
	layer.add_child(cutin)


func _bot_input(p: Player, o: Player, f: int, k: int) -> Dictionary:
	# reads the friend's wind-up and dodges it, punches into openings, sometimes guards
	var T := duel.t
	if duel.phase == "count": return {"punchL": true} if f % 4 == 0 else {}
	var inp := {}
	if o.state == "punch" and o.f == int(T.punch.startup) - 7 - (f % 3): inp = {"left": true} if (f / 7) % 2 == 0 else ({"duck": true} if o.punch.high else {"right": true})
	elif o.state in ["recoil", "hit"] or (o.state == "idle" and f % (29 + k) == 0): inp = {"punchL": (f / 3) % 2 == 0, "punchR": (f / 3) % 2 == 1, "up": f % 2 == 0}
	if p.charges() >= 1 and o.state == "recoil": inp = {"super": true}
	return inp


func _axis(act: String, down: bool) -> void:
	if down and not held.get(act, false): pressed[act] = true
	held[act] = down


func _collect() -> Dictionary:
	var inp := {"down": held.get("down", false), "up": held.get("up", false)}
	for a in pressed: inp[a] = true
	pressed = {}
	return inp


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	time += delta
	if mode == "fight" and duel != null:
		_run(delta)
		_views(delta)
	_camera(delta)
	for p in popups: p.t += delta
	popups = popups.filter(func(p): return p.t < 1.2)
	ui.queue_redraw()
	_capture()


func _run(delta: float) -> void:
	if cutin.active:
		acc = 0.0
		return
	if duel.phase == "over":
		over_t += delta
		if quit_at_end and over_t > 0.5:
			print("DUEL_END %d %s %d" % [duel.result.winner, duel.result.method, duel.hash_state()])
			get_tree().quit()
		return
	acc += delta * (6.0 if args.has("fast") else 1.0)
	var guard := 0
	while acc >= STEP and guard < (64 if args.has("fast") else 8):
		var ins: Array
		if practice:
			var a := _bot_input(duel.p[0], duel.p[1], sim, 0) if bot else _collect()
			ins = [a, _bot_input(duel.p[1], duel.p[0], sim, 5)]
		else:
			if sent < sim + link.delay:
				sent = sim + link.delay
				link.push_local(sent, _bot_input(duel.p[me], duel.p[1 - me], sent, me * 5) if bot else _collect())
			if not link.ready_for(sim):
				link.stalled += delta
				acc = minf(acc, STEP)
				return
			link.stalled = 0.0
			ins = link.inputs_for(sim)
		duel.step(ins[0], ins[1])
		if not practice and sim % 120 == 0: link.check(sim, duel.hash_state())
		sim += 1
		_events(duel.drain_events())
		acc -= STEP
		guard += 1
		if cutin.active or duel.phase == "over": acc = 0.0; break


func _views(dt: float) -> void:
	var anim_dt := 0.0 if duel.freeze > 0 or cutin.active else dt
	var mine := duel.p[me]
	var theirs := duel.p[1 - me]
	var tf := DuelAnim.front_target(theirs, duel.t, anim_f.time, duel.phase, memo)
	anim_f.update(anim_dt, tf)
	var po := anim_f.pose()
	po["sx"] = OPP_POS.x; po["sy"] = OPP_POS.y; po["scale"] = OPP_SCALE
	foe_view.pose = po
	foe_view.glow = tf.get("glow")
	foe_view.fire = move_toward(foe_view.fire, 1.0 if theirs.on_fire() else 0.0, dt * 4.0)
	var gauge := 0.0
	if duel.down != null and int(duel.down.who) == me: gauge = float(duel.down.gauge) / float(duel.down.need)
	var tp := BoxAnimator.player_target(mine, duel.t, anim_m.time, duel.phase, memo, gauge)
	if mine.state == "victory": tp = {"id": "victory", "pose": BoxAnimator.with(BoxAnimator.base_pose("back"), {"gLy": -460.0, "gRy": -460.0, "gLx": -90.0, "gRx": 90.0, "y": -absf(sin(anim_m.time * 6.0)) * 14.0}), "blend": 0.1, "mood": "focus"}
	anim_m.update(anim_dt, tp)
	var pp := anim_m.pose()
	pp["sx"] = PL_POS.x; pp["sy"] = PL_POS.y; pp["scale"] = PL_SCALE
	my_view.pose = pp
	my_view.fire = move_toward(my_view.fire, 1.0 if mine.on_fire() else 0.0, dt * 4.0)
	touch.ready_glow = mine.charges() > 0
	title = ""
	if duel.phase == "intro": title = "ROUND %d" % duel.round
	elif duel.phase == "roundBreak": title = "FIN DU ROUND %d" % duel.round
	elif duel.phase == "over": title = "VICTOIRE !" if int(duel.result.winner) == me else "DÉFAITE"


func _camera(delta: float) -> void:
	trauma = maxf(0.0, trauma - delta * 2.2)
	var sh := trauma * trauma
	cam.offset = Vector2(sin(time * 61.0), cos(time * 53.0)) * 22.0 * sh
	var drift := Vector2((anim_m.value("x") if anim_m != null else 0.0) * 0.06 + sin(time * 0.4) * 6.0, sin(time * 0.33) * 4.0)
	cam.position = cam.position.lerp(Vector2(960, 540) + drift, minf(1.0, delta * 6.0))


func _foe_head() -> Vector2:
	return OPP_POS + Vector2(anim_f.value("headX"), -300.0 + anim_f.value("headY") + anim_f.value("crouch") * 0.5) * OPP_SCALE


func _popup(text: String, col: Color, pos: Vector2, big := false) -> void:
	popups = popups.filter(func(q): return q.big != big)  # a new message replaces the last one of its size
	popups.append({"text": text, "col": col, "pos": pos, "big": big, "t": 0.0})


func _events(evs: Array) -> void:
	for e in evs:
		var mine: bool = int(e.get("who", -1)) == me
		match String(e.type):
			"bell":
				Sound.play("bell", -2.0)
				if e.start: Sound.play("crowd_cheer", -8.0)
			"punch":
				Sound.play("whoosh", -10.0 if mine else -6.0)
			"super":
				cutin.title = String(e.get("name", "COUP DE GRÂCE")) + " !"
				cutin.start()
				Sound.play("super_cutin", -2.0)
			"dodge":
				Sound.play("whoosh_big", -6.0)
				if e.perfect: Sound.play("perfect", -6.0)
				if mine: _popup("ESQUIVE !" if not e.perfect else "PARFAIT !", Color("#9fe8ff"), Vector2(960, 820))
				else: manga.word("RATÉ !", OPP_POS + Vector2(0, -420), 70, Color("#bfe3ff"), -0.1, 0.5)
			"blocked":
				Sound.play("block", -4.0)
				var at := (PL_POS + Vector2(0, -560)) if mine else (OPP_POS + Vector2(0, -250))
				manga.word("TOC", at, 56, Color("#a8d8ff"), 0.1, 0.35)
			"guardCrush":
				Sound.play("glass_break", -4.0)
				trauma = 0.6
				if mine: _popup("GARDE BRISÉE !", Color("#ff6a3c"), Vector2(960, 760), true)
				else: manga.word("GARDE BRISÉE !", OPP_POS + Vector2(0, -460), 84, Color("#ff9a1a"), -0.08, 0.8)
			"hit":
				var dir := 1.0 if e.hand == "L" else -1.0
				var big: bool = e.counter or e.super
				Sound.play("super_hit" if e.super else ("punch_counter" if e.counter else ("punch_face" if e.high else "punch_body")), -2.0)
				trauma = maxf(trauma, 0.7 if big else 0.35)
				if mine:
					memo.pHitN += 1; memo.pHitDir = dir; memo.pHit = "head" if e.high else "body"
					manga.impact(Vector2(960, 640), 0.08)
				else:
					memo.hitN += 1; memo.hitDir = dir; memo.hitHigh = e.high; memo.hitBig = big
					var at := _foe_head() if e.high else OPP_POS + Vector2(0, -110 * OPP_SCALE)
					manga.impact(at, 0.08)
					if e.counter: manga.word("CONTRE !", at + Vector2(-dir * 160, -120), 96, Color("#ffd23a"), -dir * 0.15, 0.6)
					else: manga.word(["PAF !", "POC !", "BAM !"][duel.frame % 3], at + Vector2(-dir * 140, -90), 70, Color("#fff4c0"), -dir * 0.15, 0.4)
			"knockdown":
				Sound.play("knockdown", 0.0)
				Sound.play("crowd_roar", -4.0)
				referee.enter()
				trauma = 1.0
				_popup("À TERRE !" if not mine else "TU ES À TERRE !", Color("#ff6a3c"), Vector2(960, 420), true)
			"count":
				Sound.play("count", -2.0)
				referee.count(int(e.n), not mine and int(e.n) == 9)
			"recover":
				if not mine and int(e.total) % 5 == 0: _popup("+%d" % int(e.total), Color("#7dffb0"), Vector2(360, 230))
			"getup":
				referee.leave()
				Sound.play("crowd_cheer", -6.0)
			"roundEnd":
				Sound.play("crowd_cheer", -8.0)
			"matchEnd":
				var won: bool = int(e.winner) == me
				Sound.music("victory" if won else "defeat")
				if String(e.method).contains("KO"): referee.stop_fight()
				else: referee.leave()


# ---------------------------------------------------------------- input

func _input(e: InputEvent) -> void:
	if mode == "fight":
		_fight_input(e)
	else:
		_lobby_input(e)


func _fight_input(e: InputEvent) -> void:
	var esc: bool = (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START)
	if esc:
		_leave()
		return
	if duel != null and duel.phase == "over" and over_t > 1.5 and e.is_pressed() and not e.is_echo():
		# after the fight: A / Enter / a tap = rematch, B = leave
		var no: bool = (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B) or (e is InputEventKey and e.physical_keycode == KEY_BACKSPACE)
		if no: _leave(); return
		if e is InputEventKey or e is InputEventJoypadButton or e is InputEventScreenTouch or e is InputEventMouseButton:
			if practice: _begin(0); return
			if not want_rematch[me]:
				want_rematch[me] = true
				link.send({"t": "rematch"})
				_maybe_rematch()
		return
	var act = null
	var down := false
	if e is InputEventKey and not e.echo:
		act = Fight.KEYS.get(e.physical_keycode)
		down = e.pressed
	elif e is InputEventJoypadButton:
		act = Fight.PAD.get(e.button_index)
		down = e.pressed
	elif e is InputEventJoypadMotion:
		if e.axis == JOY_AXIS_LEFT_X:
			_axis("left", e.axis_value < -0.6); _axis("right", e.axis_value > 0.6)
		elif e.axis == JOY_AXIS_LEFT_Y:
			_axis("up", e.axis_value < -0.6); _axis("down", e.axis_value > 0.6)
	if act != null: _axis(act, down)


func _maybe_rematch() -> void:
	if want_rematch[0] and want_rematch[1]:
		link.local = {}; link.remote = {}; link.hashes = {}
		var s := [duel.p[0].super_level, duel.p[1].super_level]
		_begin(me, 0, s)


## Lobby buttons (screen rects): create, join, back. In the join screen: the code keypad.
func lobby_buttons() -> Array:
	if mode == "lobby":
		return [{"label": "CRÉER UN SALON", "sub": "Tu reçois un code à donner à ton ami", "r": Rect2(610, 430, 700, 120)},
			{"label": "REJOINDRE UN SALON", "sub": "Tape le code que ton ami t’a donné", "r": Rect2(610, 580, 700, 120)},
			{"label": "RETOUR", "sub": "", "r": Rect2(760, 750, 400, 90)}]
	if mode == "waiting":
		return [{"label": "ANNULER", "sub": "", "r": Rect2(760, 820, 400, 90)}]
	# join: the keypad, then erase / ok / back
	var b: Array = []
	for i in NetLink.CODE_CHARS.length():
		b.append({"label": NetLink.CODE_CHARS[i], "key": NetLink.CODE_CHARS[i], "r": Rect2(520 + (i % 8) * 112, 420 + (i / 8) * 104, 96, 90)})
	b.append({"label": "EFFACER", "key": "del", "r": Rect2(520, 850, 280, 90)})
	b.append({"label": "REJOINDRE", "key": "ok", "r": Rect2(820, 850, 280, 90)})
	b.append({"label": "RETOUR", "key": "back", "r": Rect2(1120, 850, 280, 90)})
	return b


func _lobby_press(i: int) -> void:
	Sound.play("menu_select", -4.0)
	var b: Array = lobby_buttons()
	if i < 0 or i >= b.size(): return
	match mode:
		"lobby":
			match i:
				0: _open(NetLink.new_code())
				1: mode = "join"; typed = ""; notice = ""; lobby_sel = 0
				2: _leave()
		"waiting":
			link.close(); mode = "lobby"; lobby_sel = 0
		"join":
			var k := String(b[i].key)
			if k == "del": typed = typed.substr(0, maxi(0, typed.length() - 1))
			elif k == "back": mode = "lobby"; lobby_sel = 1
			elif k == "ok":
				if typed.length() == 4: _open(typed)
			elif typed.length() < 4: typed += k


func _lobby_input(e: InputEvent) -> void:
	var b: Array = lobby_buttons()
	if (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		for i in b.size():
			if (b[i].r as Rect2).has_point(e.position): lobby_sel = i; _lobby_press(i); return
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var kc: int = e.physical_keycode
		if mode == "join":
			var ch := String.chr(e.unicode).to_upper() if e.unicode > 0 else ""
			if ch != "" and NetLink.CODE_CHARS.contains(ch) and typed.length() < 4: typed += ch; Sound.play("menu_move", -6.0); return
			if kc == KEY_BACKSPACE: typed = typed.substr(0, maxi(0, typed.length() - 1)); return
			if kc == KEY_ENTER or kc == KEY_KP_ENTER:
				if typed.length() == 4: _open(typed)
				return
			if kc == KEY_ESCAPE: mode = "lobby"; lobby_sel = 1; return
			return
		match kc:
			KEY_UP: lobby_sel = posmod(lobby_sel - 1, b.size()); Sound.play("menu_move", -6.0)
			KEY_DOWN: lobby_sel = posmod(lobby_sel + 1, b.size()); Sound.play("menu_move", -6.0)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: _lobby_press(lobby_sel)
			KEY_ESCAPE, KEY_BACKSPACE:
				if mode == "waiting": link.close(); mode = "lobby"
				else: _leave()
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: lobby_sel = posmod(lobby_sel - 1, b.size())
			JOY_BUTTON_DPAD_DOWN: lobby_sel = posmod(lobby_sel + 1, b.size())
			JOY_BUTTON_DPAD_LEFT: lobby_sel = posmod(lobby_sel - 1, b.size())
			JOY_BUTTON_DPAD_RIGHT: lobby_sel = posmod(lobby_sel + 1, b.size())
			JOY_BUTTON_A, JOY_BUTTON_X: _lobby_press(lobby_sel)
			JOY_BUTTON_B:
				if mode == "join": mode = "lobby"
				elif mode == "waiting": link.close(); mode = "lobby"
				else: _leave()


# ---------------------------------------------------------------- capture

func _capture() -> void:
	if not args.has("still"): return
	if Engine.get_process_frames() == int(args.get("at", "120")):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(args.still))
		get_tree().quit()


# ---------------------------------------------------------------- the overlay

## Draws the lobby, and over the fight: health bars, clock, the super arrow, titles and prompts.
class _Ui extends Node2D:
	var scene

	func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 8, align := HORIZONTAL_ALIGNMENT_CENTER, bold := true) -> void:
		var f: Font = scene._bold if bold else scene._font
		var w := 1600.0
		var x := pos.x - w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else (pos.x - w if align == HORIZONTAL_ALIGNMENT_RIGHT else pos.x)
		if outline > 0: draw_string_outline(f, Vector2(x, pos.y), s, align, w, size_px, outline, scene.INK)
		draw_string(f, Vector2(x, pos.y), s, align, w, size_px, col)

	func _button(r: Rect2, label: String, sub: String, on: bool) -> void:
		var poly := PackedVector2Array([r.position + Vector2(16, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(16, 0), Vector2(r.position.x, r.end.y)])
		draw_colored_polygon(poly, Color("#ffd23a") if on else Color(0.08, 0.06, 0.12, 0.92))
		Vec.outline(self, poly, Color("#ffd23a") if not on else scene.INK, 3)
		var col: Color = scene.INK if on else Color.WHITE
		if sub == "":
			_text(label, r.get_center() + Vector2(0, 14), 36 if r.size.y > 95 else 30, col, 0)
		else:
			_text(label, r.get_center() + Vector2(0, 4), 44, col, 0)
			_text(sub, r.get_center() + Vector2(0, 42), 24, Color(col, 0.75), 0, HORIZONTAL_ALIGNMENT_CENTER, false)

	func _draw() -> void:
		if scene.mode != "fight":
			_lobby()
			return
		if scene.duel != null: _hud()
		for p in scene.popups:
			var a := 1.0 - clampf((p.t - 0.8) / 0.4, 0.0, 1.0)
			_text(p.text, p.pos + Vector2(0, -p.t * 40.0), 72 if p.big else 44, Color(p.col, a), 10)

	func _lobby() -> void:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.02, 0.01, 0.05, 0.72))
		_text("DUEL ENTRE AMIS", Vector2(960, 230), 92, Color("#ffd23a"), 14)
		var b: Array = scene.lobby_buttons()
		match scene.mode:
			"lobby":
				_text("Affronte un ami en ligne, chacun sur son téléphone", Vector2(960, 320), 32, Color(1, 1, 1, 0.8), 0, HORIZONTAL_ALIGNMENT_CENTER, false)
				for i in b.size(): _button(b[i].r, b[i].label, b[i].sub, i == scene.lobby_sel)
			"waiting":
				var connecting: bool = scene.link.state == "connecting"
				_text("Donne ce code à ton ami :", Vector2(960, 380), 40, Color.WHITE, 0, HORIZONTAL_ALIGNMENT_CENTER, false)
				_text(scene.link.code, Vector2(960, 560), 180, Color("#ffd23a"), 16)
				var dots := ".".repeat(1 + int(scene.time * 2.0) % 3)
				_text(("Connexion au serveur" if connecting else "En attente de ton ami") + dots, Vector2(960, 690), 36, Color(1, 1, 1, 0.75), 0, HORIZONTAL_ALIGNMENT_CENTER, false)
				for i in b.size(): _button(b[i].r, b[i].label, "", i == scene.lobby_sel)
			"join":
				_text("Code du salon :", Vector2(960, 330), 40, Color.WHITE, 0, HORIZONTAL_ALIGNMENT_CENTER, false)
				for k in 4:
					var c := Vector2(840 + k * 80, 380)
					draw_rect(Rect2(c - Vector2(32, 0), Vector2(64, 4)), Color(1, 1, 1, 0.6))
					if k < scene.typed.length(): _text(scene.typed[k], c + Vector2(0, -8), 64, Color("#ffd23a"), 8)
				for i in b.size(): _button(b[i].r, b[i].label, "", i == scene.lobby_sel)
		if scene.notice != "":
			_text(scene.notice, Vector2(960, 1010), 32, Color("#ff9a7a"), 6, HORIZONTAL_ALIGNMENT_CENTER, false)

	func _bar(x: float, right: bool, v: float, col: Color, label: String) -> void:
		var w := 640.0
		var r := Rect2(x - (w if right else 0.0), 40, w, 34)
		draw_rect(r.grow(4), scene.INK)
		draw_rect(r, Color(0.15, 0.1, 0.2))
		var fw := w * clampf(v, 0.0, 1.0)
		draw_rect(Rect2(r.end.x - fw if right else r.position.x, r.position.y, fw, r.size.y), col)
		draw_rect(Rect2(r.position, Vector2(w, 8)), Color(1, 1, 1, 0.18))
		_text(label, Vector2(r.end.x if right else r.position.x, 114), 32, Color.WHITE, 6, HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT)

	func _hud() -> void:
		var d: Duel = scene.duel
		var T: Dictionary = d.t
		var me: int = scene.me
		var H := float(T.player.health)
		var kits: Array = scene.KITS
		_bar(60, false, d.p[me].health / H, Color((kits[me] as Dictionary).gloves), scene.my_name)
		_bar(1860, true, d.p[1 - me].health / H, Color((kits[1 - me] as Dictionary).gloves), scene.their_name)
		# knockdowns this round
		for i in 2:
			var who := me if i == 0 else 1 - me
			for k in int(d.round_kd[who]):
				draw_circle(Vector2((80 + k * 30) if i == 0 else (1840 - k * 30), 150), 10, Color("#ff6a3c"))
		# clock
		var s := maxi(0, int(ceil(d.time_left / 60.0)))
		draw_circle(Vector2(960, 70), 62, scene.INK)
		draw_circle(Vector2(960, 70), 54, Color(0.12, 0.08, 0.18))
		_text("%d:%02d" % [s / 60, s % 60], Vector2(960, 80), 36, Color.WHITE, 0)
		_text("ROUND %d" % d.round, Vector2(960, 112), 18, Color(1, 1, 1, 0.7), 0)
		# our super arrow
		var mine: Player = d.p[me]
		var full: float = float(T.meter.perCharge) * float(T.meter.charges)
		var g := Rect2(60, 980, 520, 24)
		draw_rect(g.grow(4), scene.INK)
		draw_rect(Rect2(g.position, Vector2(g.size.x * clampf(mine.meter / full, 0.0, 1.0), g.size.y)), Color("#ffb02e") if mine.on_fire() else Color("#ffd23a"))
		var lv: Dictionary = T.super.levels[mine.super_level - 1]
		_text(String(lv.name), Vector2(60, 966), 26, Color("#ffd23a") if mine.on_fire() else Color(1, 1, 1, 0.7), 6, HORIZONTAL_ALIGNMENT_LEFT)
		if scene.link != null and scene.link.stalled > 0.4:
			_text("Connexion lente…", Vector2(960, 200), 36, Color("#ff9a7a"), 6)
		if d.phase == "count" and d.down != null:
			var down_me: bool = int(d.down.who) == me
			if not d.down.tko:
				var tap := "TAPE VITE" if GameData.touch_ui() else "FRAPPE VITE"
				_text((tap + " : RELÈVE-TOI !") if down_me else (tap + " : RÉCUPÈRE !"), Vector2(960, 300), 52, Color("#7dffb0"), 10)
				if down_me:
					var gr := Rect2(660, 330, 600, 20)
					draw_rect(gr.grow(3), scene.INK)
					draw_rect(Rect2(gr.position, Vector2(gr.size.x * clampf(float(d.down.gauge) / float(d.down.need), 0.0, 1.0), gr.size.y)), Color("#7dffb0"))
		if scene.title != "":
			draw_rect(Rect2(0, 440, 1920, 200), Color(0, 0, 0, 0.45))
			_text(scene.title, Vector2(960, 580), 120, Color("#ffd23a"), 14)
		if d.phase == "over" and scene.over_t > 1.5:
			var msg := "A / touche l’écran : REVANCHE   —   B : QUITTER"
			if GameData.touch_ui(): msg = "Touche l’écran pour la revanche"
			if scene.want_rematch[me] and not scene.practice: msg = "En attente de ton ami pour la revanche…"
			elif scene.want_rematch[1 - me]: msg = "Ton ami veut une revanche ! " + msg
			_text(msg, Vector2(960, 700), 36, Color.WHITE, 6)
			if d.result.method == "Décision":
				_text("Décision aux points : %d à %d" % [d.score[me], d.score[1 - me]], Vector2(960, 660), 32, Color(1, 1, 1, 0.8), 6)
