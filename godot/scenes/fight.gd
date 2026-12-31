extends Node2D
## A real fight: the combat core runs at a fixed 60 Hz, the animation system and the effects read
## its state and events. Command line (after --): --opp=<id> chooses the opponent, --demo lets the
## scripted bot play the player.
##
## Keyboard: arrows left/right dodge, down guard, up held aims at the face, Space duck,
## X left punch, C right punch, V Coup de grace. Gamepad: d-pad or stick, L1/R1 dodge, Y or L2 duck,
## X/A punches, B or R2 Coup de grace. Phones: on-screen buttons (render/touch_pad.gd).
## Escape / Start / the phone's back button / the II button under the clock pause the fight (resume
## or main menu). Once the fight is over, any press goes on (opponent select, or the story).

const STEP := 1.0 / 60.0
const OPP_POS := Vector2(960, 535)
const OPP_SCALE := 0.88
const PL_POS := Vector2(960, 1170)
const PL_SCALE := 1.02

var m: Match
var demo := false
var opp_id := "metronome"
var acc := 0.0
var frame_i := 0
var dilate := 1.0         # render slow motion (perfect counters)
var dilate_t := 0.0
var trauma := 0.0         # camera shake amount, decays
var zoom_kick := 0.0
var memo := {"hitN": 0, "hitDir": 1.0, "hitHigh": true, "pHit": "head", "pHitDir": 1.0, "pHitN": 0, "last": null}
var pressed := {}
var held := {}

var cam: Camera2D
var ring: Ring
var referee: Referee
var opp_view: BoxerView
var pl_view: BoxerView
var fx: Fx
var gags: Gags
var manga: MangaFx
var props: Props          # thrown objects in flight
var word_i := 0
var hud: Hud
var anim_o: BoxAnimator
var anim_p: BoxAnimator
var flash_rect: ColorRect
# capture for visual checks (--still=path --at=frame, or --sheet=path --from=frame --every=n)
var cap := {}
var sheet: Image
var sheet_n := 0
var render_frame := 0
var seen := {}  # event types and states met so far (capture triggers)
var touch: TouchPad
var over_t := 0.0  # seconds since the fight ended
var cutin: SuperCutin
var pause_menu: PauseMenu
var paused := false
var fstats := Trophies.new_fight_stats()  # for the trophies
var coins_won := -1
var rule_fx: Array = []      # fx ids of the crazy rules in play (data/modes.json)
var rule_names: Array = []
var rules_under: RulesFx
var rules_over: RulesFx                           # coins the fight paid, shown once it is over
var last_hit_super := false
var last_throw_call := -1000  # a volley is announced once
var special_hits := {}     # special move id -> times it hit the player (two: Rocco gives a tip)
var spin_pos := Vector2.ZERO  # where the spinning opponent is (Coup de grâce knockdown), or zero
var spin_landed := false
var finish_under: FinishFx   # the KO finish's effects, behind and in front of the opponent
var finish_over: FinishFx
var finish_u := -1.0          # how far through the finish (for its sounds and words)
var lock_prev := 0            # the arm lock last frame (shakes and the release)
var lock_shaken := false
var shock_t := 0.0            # lightning jolt still showing (seconds)
var soap_t := 0.0             # the soap: a skid still showing (seconds)
var opp_slip_t := 0.0         # the soap: he is on his backside (seconds)
var ads: Ads               # fake ads between rounds
var crowd_throw: CrowdThrow  # bouquets and tomatoes


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--demo": demo = true
		elif a.begins_with("--opp="): opp_id = a.substr(6)
		elif a.begins_with("--") and a.contains("="): cap[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	if GameData.next_opp != "" and not Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--opp=")):
		opp_id = GameData.next_opp
	if cap.has("seed"): seed(int(cap.seed))
	var def := GameData.opponent(opp_id)
	var save0 := GameData.load_save()
	if save0.get("mirror", false) or cap.has("mirror"): def = Modes.mirror_def(def)  # MODE MIROIR: he is left-handed
	var look: Dictionary = def.look.duplicate(true)
	look["jaw"] = Styles.of(opp_id).get("jaw", "square")
	look["nose"] = Styles.of(opp_id).get("nose", "")
	# the locker: the item's mods go into copies of the tuning (captures: --item=id --gloves=id)
	var save := GameData.load_save()
	var item := GameData.gear_pick("items", String(save.item), save)
	var glove := GameData.gear_pick("gloves", String(save.gloves), save)
	if cap.has("gloves"): glove = _gear_by_id("gloves", String(cap.gloves))
	if cap.has("item"): item = _gear_by_id("items", String(cap.item))
	var dd := GameData.difficulty(String(cap.get("difficulty", save.get("difficulty", "normal"))))
	var td: Array = GameData.apply_item(GameData.tuning(), dd, item)
	if dd.has("mods"): td = Modes.apply_mods(td[0], td[1], dd.mods)  # the level's own changes (dodge windows, arrow)
	# crazy rules and tour cards change copies of the tuning too (captures: --rules=savon,poulet)
	if cap.has("rules"): GameData.rules = String(cap.rules).split(",")
	for r in GameData.rules:
		var rd := Modes.rule(String(r))
		if rd.is_empty(): continue
		td = Modes.apply_mods(td[0], td[1], rd.get("mods", {}))
		rule_fx.append(String(rd.fx))
		rule_names.append(String(rd.name))
	for em in GameData.extra_mods: td = Modes.apply_mods(td[0], td[1], em)
	var seed0 := GameData.fight_seed if GameData.fight_seed >= 0 else Time.get_ticks_usec() % 100000
	m = Match.new(td[0], def, td[1], int(cap.get("seed", seed0)) + 1,
		_cap_super(), String(cap.get("element", GameData.chosen_element(save))))
	cam = Camera2D.new()
	cam.position = Vector2(960, 540)
	add_child(cam)
	ring = Ring.new()
	var circ := {"id": "bronze", "color": "#d08a4c"}
	for c in GameData.circuits():
		if (c.opponents as Array).has(opp_id): circ = c
	ring.set_circuit(String(circ.id), Color(circ.color))
	add_child(ring)
	rules_under = RulesFx.new()
	rules_under.fx = rule_fx
	add_child(rules_under)
	if rule_fx.has("bighead"): look["headScale"] = float(look.get("headScale", 1.2)) * 1.7
	referee = Referee.new()
	add_child(referee)
	referee.kicked.connect(_on_referee_kick)
	opp_view = BoxerView.new()
	opp_view.view = "front"
	opp_view.rim = ring.rim_color()
	opp_view.set_look(look)
	if not rule_fx.has("bighead") and not rule_fx.has("biggloves"): opp_view.enable_bitmap(opp_id)
	finish_under = FinishFx.new()
	finish_under.layer = "under"
	finish_under.ropes = ring.theme.ropes
	add_child(finish_under)
	add_child(opp_view)
	finish_over = FinishFx.new()
	finish_over.cloth = Color(look.get("top", look.shorts))
	add_child(finish_over)
	pl_view = BoxerView.new()
	pl_view.view = "back"
	pl_view.rim = ring.rim_color()
	var pl_look := GameData.player_look(save, glove, item)
	if rule_fx.has("bighead"): pl_look["headScale"] = 1.7
	if rule_fx.has("biggloves"): pl_look["gloveScale"] = 1.7
	pl_view.set_look(pl_look)
	if ArcadeSprite.default_champion(save, glove, item, rule_fx): pl_view.enable_bitmap("player")
	pl_view.element = m.player.element
	add_child(pl_view)
	fx = Fx.new()
	add_child(fx)
	gags = Gags.new()
	add_child(gags)
	anim_o = BoxAnimator.new("front")
	anim_p = BoxAnimator.new("back")
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	flash_rect = ColorRect.new()
	flash_rect.size = Vector2(1920, 1080)
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(flash_rect)
	props = Props.new()
	add_child(props)
	manga = MangaFx.new()
	layer.add_child(manga)
	hud = Hud.new()
	hud.m = m
	hud.opp_view = opp_view
	hud.pl_view = pl_view
	hud.accent = Color(circ.color)
	layer.add_child(hud)
	rules_over = RulesFx.new()
	rules_over.over = true
	rules_over.fx = rule_fx
	rules_over.names = rule_names
	layer.add_child(rules_over)
	layer.move_child(rules_over, hud.get_index())
	referee.chicken = rule_fx.has("chicken") or opp_id == "arbitre"  # the Referee boxes: the chicken counts
	if m.t.has("meterStart"): m.player.meter = float(m.t.meterStart) * float(m.t.meter.perCharge) * float(m.t.meter.charges)
	if not rule_names.is_empty() and not demo:
		manga.word("RÈGLE FOLLE : " + " + ".join(PackedStringArray(rule_names)).to_upper(), Vector2(960, 330), 54, Color("#ff9af0"), -0.04, 2.6)
	hud.subtitle = "%s « %s »" % [def.name, def.get("nickname", "")]
	if GameData.start_hp >= 0.0: m.player.health = float(m.t.player.health) * GameData.start_hp  # SURVIE: health carried over
	if def.get("mirrored", false) and not demo:
		manga.word("MODE MIROIR : IL EST GAUCHER !", Vector2(960, 400 if rule_names.is_empty() else 420), 50, Color("#9fe8ff"), 0.04, 2.6)
	if cap.has("meter"): m.player.meter = float(cap.meter)  # captures: start with the arrow filled
	if cap.has("oppHp"): m.opp.health = float(cap.oppHp)  # captures: one blow from the floor
	if cap.has("gag"):
		m.force_gag = String(cap.gag); m.gag_at = 90
	touch = TouchPad.new()
	touch.sink = _axis
	layer.add_child(touch)
	if "--touch" in OS.get_cmdline_user_args(): touch.active = true  # to check the layout in captures
	for a in OS.get_cmdline_user_args(): if a.begins_with("--stick="): touch.demo_stick(a.substr(8))
	crowd_throw = CrowdThrow.new()
	layer.add_child(crowd_throw)
	ads = Ads.new()
	layer.add_child(ads)
	if cap.has("ad"): ads.show_ad(Modes.data().ads[int(cap.ad)], 30.0)  # captures: --ad=2
	if cap.get("crowd", "") == "bouquets": crowd_throw.bouquets(int(Modes.data().crowd.bouquets))
	if cap.get("crowd", "") == "tomatoes": crowd_throw.tomatoes(int(Modes.data().crowd.tomatoes))
	cutin = SuperCutin.new()
	layer.add_child(cutin)
	pause_menu = PauseMenu.new()
	pause_menu.chosen = _pause_choice
	pause_menu.show_button = not demo and cap.is_empty()
	layer.add_child(pause_menu)
	_update_views(0.0)
	if cap.is_empty() and not demo:  # the champion's war cry
		manga.word(String(GameData.champ_option("cry", String(GameData.champ_of(save).cry)).name), Vector2(960, 880), 64, Color("#ff6a3a"), -0.06, 1.6)
	hud.player_name = GameData.champ_name(save)
	if cap.is_empty():
		Sound.music(Sound.fight_theme(def))
		Sound.crowd(0.3)


# ---------------------------------------------------------------- input

const KEYS := {KEY_LEFT: "left", KEY_RIGHT: "right", KEY_DOWN: "down", KEY_UP: "up", KEY_SPACE: "duck", KEY_X: "punchL", KEY_C: "punchR", KEY_V: "super"}
const PAD := {JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right", JOY_BUTTON_LEFT_SHOULDER: "left", JOY_BUTTON_RIGHT_SHOULDER: "right",
	JOY_BUTTON_DPAD_DOWN: "down", JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_Y: "duck", JOY_BUTTON_X: "punchL", JOY_BUTTON_A: "punchR", JOY_BUTTON_B: "super"}


func _input(e: InputEvent) -> void:
	var leave: bool = (e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START)
	if m.phase == "over" and over_t > 2.0 and not demo and e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventJoypadButton or e is InputEventScreenTouch or e is InputEventMouseButton):
		leave = true
	var pause_key: bool = (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE, KEY_P]) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START)
	if m.phase != "over" and cap.is_empty() and not demo:
		if pause_key:
			_set_paused(not paused); get_viewport().set_input_as_handled(); return
		if (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
			if pause_menu.tap(e.position): get_viewport().set_input_as_handled(); return
		if paused:
			if e is InputEventKey and e.pressed and not e.echo:
				match e.physical_keycode:
					KEY_UP: pause_menu.move(-1)
					KEY_DOWN: pause_menu.move(1)
					KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: _pause_choice(pause_menu.sel)
			elif e is InputEventJoypadButton and e.pressed:
				match e.button_index:
					JOY_BUTTON_DPAD_UP: pause_menu.move(-1)
					JOY_BUTTON_DPAD_DOWN: pause_menu.move(1)
					JOY_BUTTON_A, JOY_BUTTON_X: _pause_choice(pause_menu.sel)
					JOY_BUTTON_B: _set_paused(false)
			return
		leave = false
	if leave and cap.is_empty():
		Sound.crowd(-1.0)
		if GameData.story_fight:
			# story mode: the result goes back to the story (Escape mid-fight counts as a loss)
			GameData.story_result = "win" if m.phase == "over" and m.result.winner == "player" else "lose"
			GameData.story_fight = false
			get_tree().change_scene_to_file("res://scenes/story.tscn")
		elif GameData.mode in ["tour", "daily", "survie"]:
			# the tour, the daily challenge and the survival read the result (Escape mid-fight counts as a loss)
			GameData.mode_result = "win" if m.phase == "over" and m.result.winner == "player" else "lose"
			GameData.end_hp = clampf(m.player.health / float(m.t.player.health), 0.0, 1.0)
			get_tree().change_scene_to_file({"tour": "res://scenes/tour.tscn", "daily": "res://scenes/modes.tscn", "survie": "res://scenes/survie.tscn"}[GameData.mode])
		else:
			get_tree().change_scene_to_file("res://scenes/menu.tscn")
		return
	var act = null
	var down := false
	if e is InputEventKey and not e.echo:
		act = KEYS.get(e.physical_keycode)
		down = e.pressed
	elif e is InputEventJoypadButton:
		act = PAD.get(e.button_index)
		down = e.pressed
	elif e is InputEventJoypadMotion:
		var ax := {JOY_AXIS_TRIGGER_LEFT: "duck", JOY_AXIS_TRIGGER_RIGHT: "super"}
		if ax.has(e.axis):
			act = ax[e.axis]
			down = e.axis_value > 0.5
		elif e.axis == JOY_AXIS_LEFT_X:
			_axis("left", e.axis_value < -0.6)
			_axis("right", e.axis_value > 0.6)
		elif e.axis == JOY_AXIS_LEFT_Y:
			_axis("up", e.axis_value < -0.6)
			_axis("down", e.axis_value > 0.6)
	if act != null: _axis(act, down)


## Papy Rocco's tip for a special that keeps landing, built from the move's data.
func _dodge_tip(mv: Dictionary) -> String:
	var ways: Array = []
	var av: Array = mv.get("avoid", [])
	if av.has("dodgeL") and av.has("dodgeR"): ways.append("esquive à gauche ou à droite")
	elif av.has("dodgeL"): ways.append("esquive à gauche")
	elif av.has("dodgeR"): ways.append("esquive à droite")
	if av.has("duck"): ways.append("baisse-toi")
	if mv.get("blockable", false): ways.append("mets ta garde")
	var tip := String(mv.label) + " : "
	if ways.is_empty(): tip += "encaisse en garde"
	elif ways.size() == 1: tip += String(ways[0])
	else: tip += ", ".join(ways.slice(0, ways.size() - 1)) + " ou " + String(ways[-1])
	tip += " !"
	if mv.get("armored", false): tip += " Seul un Coup de grâce brise son blindage."
	elif mv.has("chain"): tip += " Attention, il enchaîne."
	elif float(mv.get("counterWindow", 0)) >= 0.3: tip += " Frappe-le pendant qu’il arme."
	elif mv.has("whiffOpen"): tip += " S’il te rate, il est grand ouvert."
	return tip


## Fight stats for the trophies; recorded once the fight ends (not in demos or captures).
func _track(e: Dictionary) -> void:
	match e.type:
		"hit":
			if e.by == "player":
				last_hit_super = e.super
				if e.get("fire", false): fstats.fireHits += 1
			else:
				fstats.hitsTaken += 1
				var mv2: Dictionary = m.opp.def.moves.get(e.get("move", ""), {})
				if not mv2.is_empty() and OpponentAI.is_special_move(mv2):
					special_hits[e.move] = int(special_hits.get(e.move, 0)) + 1
					if special_hits[e.move] == 2 and not demo: hud.hint(_dodge_tip(mv2))
		"super": fstats.supers += 1
		"weakSpot": fstats.weakSpots += 1
		"recover": fstats.recovered = maxi(int(fstats.recovered), int(e.total))
		"knockdown":
			if e.who == "player": fstats.knockedDown += 1
			elif last_hit_super: fstats.superKO += 1
			if String(e.get("finish", "")) == "spin": fstats.spins += 1
			if String(e.get("finish", "")) != "": fstats.finish = String(e.finish)
			if e.who == "opp": fstats.oppDowns += 1
			if e.who == "opp" and m.down != null and int(m.down.getupAt) > 10 and not e.tko and m.opp.knockdowns == 1: fstats.oneCountKO = 1
		"gag":
			fstats.gags += 1
			fstats.gagIds.append(String(e.id))
		"matchEnd":
			fstats.counters = int(m.stats.counters)
			fstats.perfectDodges = int(m.stats.perfectDodges)
			fstats.maxCombo = int(m.stats.maxCombo)
			fstats.seconds = float(e.seconds)
			fstats.round = int(e.round)
			var dl := String(GameData.load_save().get("difficulty", "normal"))
			fstats.hard = 1 if dl == "difficile" or dl == "legende" else 0
			fstats["expert"] = 1 if dl == "legende" else 0
			fstats.mirror = 1 if m.opp.def.get("mirrored", false) else 0
			if not demo and cap.is_empty():
				for t in Trophies.record_fight(opp_id, e.winner == "player", String(e.method), fstats): hud.trophy(t)
				coins_won = Trophies.last_coins


func _set_paused(on: bool) -> void:
	paused = on
	pause_menu.open = on
	pause_menu.sel = 0
	touch.visible = not on
	held = {}
	pressed = {}
	Sound.pause_fight(on)


## -1: the pause button; 0: resume; 1: main menu (the fight is abandoned, the story is not saved).
func _pause_choice(i: int) -> void:
	if i == -1: _set_paused(true)
	elif i == 0: _set_paused(false)
	else:
		GameData.story_fight = false
		GameData.story_result = ""
		Sound.music("title")
		get_tree().change_scene_to_file("res://scenes/title.tscn")


func _notification(what: int) -> void:
	# the phone's back button, or the app sent to the background, pauses the fight
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if m != null and m.phase != "over" and not paused and not demo and cap.is_empty(): _set_paused(true)


func _axis(act: String, down: bool) -> void:
	if down and not held.get(act, false): pressed[act] = true
	held[act] = down


func _collect() -> Dictionary:
	if demo:
		var b: Dictionary = Bot.input(m, frame_i)
		if cap.has("superAt") and frame_i == int(cap.superAt): b["super"] = true
		return b
	var inp := {"down": held.get("down", false), "up": held.get("up", false)}
	for a in pressed: inp[a] = true
	if cap.has("superAt") and frame_i == int(cap.superAt): inp["super"] = true
	if cap.has("punchAt") and frame_i == int(cap.punchAt):
		inp["punchL" if cap.get("punchHand","R")=="L" else "punchR"]=true
		inp["up"]=cap.get("punchHigh","1")=="1"
	if cap.has("dodgeAt") and frame_i == int(cap.dodgeAt):
		inp["left" if cap.get("dodgeDir","L")=="L" else "right"]=true
	if cap.has("duckAt") and frame_i == int(cap.duckAt): inp["duck"]=true

	# captures: the referee counts 7, 8, 9 (the wake-up kick) without a real knockdown
	if cap.has("kickAt"):
		var kf := frame_i - int(cap.kickAt)
		if kf == 0: referee.enter()
		if kf > 0 and kf % 60 == 0 and kf <= 180: referee.count(6 + kf / 60, kf == 180); seen["kick"] = true
	pressed = {}
	return inp


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	dilate_t = maxf(0.0, dilate_t - delta)
	var target_dilate := 0.3 if dilate_t > 0.0 else 1.0
	dilate = move_toward(dilate, target_dilate, delta * (12.0 if target_dilate < dilate else 3.0))
	var scale_t := m.time_scale() * dilate * (float(Modes.data().slowmo) if rule_fx.has("slowmo") else 1.0)
	if paused or cutin.active: scale_t = 0.0
	if m.phase != "over":
		acc += delta * scale_t
		var guard := 0
		while acc >= STEP and guard < 8:
			m.step(_collect())
			frame_i += 1
			_events(m.drain_events())
			acc -= STEP
			if cutin.active: acc = 0.0; break
			guard += 1
	# hit-stop freezes the bodies on the impact frame; effects and camera keep living
	var anim_dt := 0.0 if m.freeze > 0 or paused or cutin.active else delta * scale_t
	if m.player.on_fire(): fstats.litUp = 1
	pl_view.fire = move_toward(pl_view.fire, 1.0 if m.player.on_fire() else 0.0, delta * (5.0 if m.player.on_fire() else 3.0))
	_update_views(anim_dt)
	_camera(delta)
	if not paused and m.phase != "over": Sound.crowd(0.15 + 0.85 * ring.hype)
	ring.dark = move_toward(ring.dark, 1.0 if m.opp.dark > 0 else 0.0, delta * 3.0)
	flash_rect.color.a = maxf(0.0, flash_rect.color.a - delta * 4.0)
	var lb := 1.0 if m.phase == "intro" or m.phase == "roundBreak" or m.phase == "over" else 0.0
	hud.letterbox = move_toward(hud.letterbox, lb, delta * 2.5)
	_capture()
	var was_over := over_t
	over_t = over_t + delta if m.phase == "over" else 0.0
	if coins_won >= 0 and was_over < 1.4 and over_t >= 1.4:  # the purse
		manga.word("+%d PIÈCES !" % coins_won, Vector2(960, 860), 72, Color("#ffd23a"), -0.05, 2.5)
		Sound.play("coin", -2.0, 1.0, 0.0)
	touch.ready_glow = m.player.charges() > 0
	hud.gauge_at = Vector2(46, 196) if touch.active else Vector2(46, 930)
	# while the referee counts the opponent out, every punch button wins back a little health
	var d = m.down
	hud.heal = float(d.healed) / float(m.t.recover.maxPerDown) if d != null and d.who == "opp" and not d.tko and m.player.health < float(m.t.player.health) else -1.0
	hud.title = "ROUND %d" % m.round if m.phase == "intro" else ("" if m.phase != "over" else ("VICTOIRE !" if m.result.winner == "player" else "DÉFAITE"))


func _update_views(dt: float) -> void:
	var px := anim_p.value("x")
	var to := BoxAnimator.opponent_target(m.opp, anim_o.time, px, memo)
	if m.phase == "over" and m.result.winner == "opp": to = BoxAnimator.opponent_target(_fake_state("victory"), anim_o.time, px, memo)
	anim_o.update(dt, to)
	var po := anim_o.pose()
	po["sx"] = OPP_POS.x
	po["sy"] = OPP_POS.y
	po["scale"] = OPP_SCALE
	_rule_pose(po, 0.0)
	_soap_pose(po, dt)
	_statuses(dt)
	_finish(po)
	opp_view.pose = po
	opp_view.bitmap_frame = ArcadeSprite.opponent_frame(m.opp, memo)
	opp_view.bitmap_state = m.opp.state
	opp_view.combat_frame = m.opp.f
	opp_view.combat_duration = m.opp.dur
	opp_view.combat_hand = String(m.opp.move.get("hand","R")) if m.opp.move!=null else "R"
	opp_view.combat_family = String(m.opp.move.get("anim","jab")) if m.opp.move!=null else "jab"
	opp_view.combat_move=String(m.opp.move.get("id","")) if m.opp.move!=null else ""
	opp_view.combat_time = anim_o.time
	if m.phase == "over" and m.result.winner == "opp": opp_view.bitmap_frame = ArcadeSprite.victory_frame(opp_id)
	opp_view.glow = to.get("glow")
	opp_view.opacity = to.get("alpha", 1.0)
	var gauge := 0.0
	if m.down != null and m.down.who == "player": gauge = float(m.down.gauge) / float(m.down.need)
	var tp := BoxAnimator.player_target(m.player, m.t, anim_p.time, m.phase, memo, gauge)
	if m.phase == "over" and m.result.winner == "player": tp = {"id": "victory", "pose": BoxAnimator.with(BoxAnimator.base_pose("back"), {"gLy": -460.0, "gRy": -460.0, "gLx": -90.0, "gRx": 90.0, "y": -absf(sin(anim_p.time * 6.0)) * 14.0}), "blend": 0.1, "mood": "focus"}
	anim_p.update(dt, tp)
	var pp := anim_p.pose()
	pp["sx"] = PL_POS.x
	pp["sy"] = PL_POS.y
	pp["scale"] = PL_SCALE
	_rule_pose(pp, 1.3)
	pl_view.pose = pp
	pl_view.bitmap_frame = ArcadeSprite.player_frame(m.player, m.t, m.phase, memo)
	pl_view.bitmap_state = m.player.state
	pl_view.combat_time = anim_p.time
	pl_view.punch_visual = PunchMotion.sample(m.player,m.t)
	if not pl_view.punch_visual.is_empty():
		var hand_offset := -24.0 if pl_view.punch_visual.hand == "L" else 24.0
		var high: bool = pl_view.punch_visual.high
		pl_view.punch_target = (_opp_head_screen() + Vector2(hand_offset,12.0)) if high else (OPP_POS + Vector2(hand_offset,-100.0*OPP_SCALE))
	if m.phase == "over" and m.result.winner == "player": pl_view.bitmap_frame = ArcadeSprite.frame(11)
	_props_flight()
	gags.head = _opp_head_screen()
	gags.waist = OPP_POS + Vector2(0, -40 * OPP_SCALE)
	# the weak-spot tell: a twinkle where it must be hit, while it is open
	var open := _weak_open()
	fx.tell = move_toward(fx.tell, 1.0 if open else 0.0, (dt if dt > 0.0 else 1.0 / 60.0) * (12.0 if open else 5.0))
	var ws: Dictionary = m.opp.def.get("weakSpot", {})
	if not ws.is_empty():
		var body: bool = ws.zone == "body"
		fx.tell_pos = (OPP_POS + Vector2(30, -120 * OPP_SCALE)) if body else (_opp_head_screen() + Vector2(46, -40))


## Whether the opponent's weak spot can be hit right now (mirrors HitResolve.is_weak_spot).
func _weak_open() -> bool:
	var o := m.opp
	var ws: Dictionary = o.def.get("weakSpot", {})
	if ws.is_empty() or m.phase != "fight": return false
	match String(ws.on):
		"counter":
			return o.state == "telegraph" and o.move != null and (ws.moves as Array).has(o.move.id) and o.f < o.dur * float(o.move.get("counterWindow", 0)) and not o.vanished()
		"taunt": return o.state == "taunt"
		"heal": return o.state == "taunt" and o.healing > 0
		"crash": return o.state == "recover" and o.crashed
		"armor": return o.state == "telegraph" and o.move != null and o.move.get("armored", false) and m.player.charges() > 0
	return false


## A glove or item by id, whatever the save (captures).
func _gear_by_id(what: String, id: String) -> Dictionary:
	for g in GameData.gear()[what]:
		if g.id == id: return g
	return GameData.gear()[what][0]


## The referee's wake-up kick lands on the fallen opponent: he jolts, and either gets up on the
## next count (DEBOUT !) or sleeps on (ZZZ…, the count goes on to ten).
func _on_referee_kick() -> void:
	var at := Vector2(1130, 820)
	var wakes: bool = m.down != null and int(m.down.getupAt) <= 10
	trauma = maxf(trauma, 0.5)
	manga.focus(at, 0.3)
	manga.word("TOC !", at + Vector2(-40, -90), 90, Color("#fff4c0"), 0.15, 0.5)
	if wakes: manga.word("HEIN ?! DEBOUT !", at + Vector2(-330, -280), 64, Color("#ffe14a"), -0.08, 1.0)
	else: manga.word("ZZZ…", at + Vector2(-260, -260), 70, Color("#bfe3ff"), -0.1, 1.2)
	anim_o.impulse("y", -900.0)
	anim_o.impulse("headRot", 8.0)
	Sound.play("punch_body", -4.0, 0.8)
	Sound.play("crowd_laugh", -6.0)


## Floored by a Coup de grâce (or a lit punch): the finish of its super or element plays
## (render/finish.gd) before he lies still. Moves the drawing, feeds the effect layers, and fires
## the sounds and words at their moments.
func _finish(po: Dictionary) -> void:
	var o := m.opp
	var sf := float(m.t.match.spinFrames)
	var kind := String(memo.get("finish", ""))
	if not (m.phase == "count" and m.down != null and m.down.who == "opp" and kind != "" and o.state == "down" and o.f < sf):
		spin_pos = Vector2.ZERO
		finish_under.kind = ""
		finish_over.kind = ""
		opp_view.soot = move_toward(opp_view.soot, 0.0, 0.01)
		return
	var origin := Vector2(po.sx, po.sy)
	Finish.place(kind, float(o.f), sf, anim_o.time, po, origin, float(po.scale))
	spin_pos = Vector2(po.sx, po.sy)
	var u := float(o.f) / sf
	for fl in [finish_under, finish_over]:
		fl.kind = kind; fl.u = u; fl.pos = spin_pos; fl.sc = float(po.scale); fl.rot = float(po.get("rot", 0.0))
		fl.head = spin_pos + Vector2(0, -330.0 * float(po.scale) * float(po.get("sqY", 1.0)))
	# the element shows on him while he goes down
	if kind == "ice": opp_view.frost = 1.0
	if kind == "zap": opp_view.shock = 1.0 if u < 0.62 else 0.0
	if kind == "blast" and u > 0.05: opp_view.soot = 1.0
	if m.player.element == "glace" and kind != "ice": opp_view.frost = maxf(opp_view.frost, 0.6)
	if m.player.element == "foudre" and kind == "spin": opp_view.shock = 0.5
	var prev := finish_u
	finish_u = u
	var at := func(x: float) -> bool: return prev < x and u >= x
	match kind:
		"ice":
			if at.call(0.0): _finish_word("GLAGLA !", Color("#bff4ff"), "ice_freeze"); flash_rect.color = Color(0.8, 0.95, 1, 0.6)
			if at.call(0.82): _finish_word("CRAAAC !", Color.WHITE, "ice_shatter"); _finish_land()
		"zap":
			if at.call(0.0): _finish_word("BZZZZT !", Color("#fff35a"), "zap_shock")
			if at.call(0.9): _finish_land()
		"launch":
			if at.call(0.0): _finish_word("DÉCOLLAGE !", Color("#9fe8ff"), "finish_launch")
			if at.call(0.47): Sound.play("perfect", -2.0, 1.6, 0.0); manga.word("PING !", Vector2(po.sx + 120, 140), 70, Color.WHITE, 0.1, 0.6)
			if at.call(0.8): _finish_land()
		"flatten":
			if at.call(0.0): _finish_word("SPLATCH !", Color("#ffb02e"), "finish_flatten"); trauma = 1.0
			if at.call(0.56): Sound.play("cue_boing", -2.0, 1.0, 0.0); manga.word("BOING !", Vector2(po.sx, 420), 90, Color("#7dffb0"), -0.1, 0.7)
			if at.call(0.92): _finish_land()
		"wall":
			if at.call(0.0): _finish_word("DANS LES CORDES !", Color("#ffd23a"), "whoosh_big")
			if at.call(0.35): Sound.play("finish_wall", 0.0, 1.0, 0.0); trauma = 0.8
			if at.call(0.85): _finish_land("PATATRAS !")
		"blast":
			if at.call(0.0): _finish_word("KABOUM !", Color("#ff8a2a"), "gag_explosion"); flash_rect.color = Color(1, 0.7, 0.3, 0.7); trauma = 1.0
			if at.call(0.64): Sound.play("pant", -4.0, 0.8); manga.word("KOF KOF…", Vector2(po.sx + 160, 380), 54, Color("#cfcfcf"), 0.1, 0.8)
			if at.call(0.95): _finish_land()
		_:
			if at.call(0.0): Sound.play("spin_whirl", -2.0, 1.0, 0.0)
			if at.call(0.93): _finish_land()


## The statuses drawn on the boxers: his frost and jolts, your locked arm (and the shakes that
## free it).
func _statuses(dt: float) -> void:
	var o := m.opp
	var step := dt if dt > 0.0 else 1.0 / 60.0
	opp_view.frost = move_toward(opp_view.frost, 1.0 if o.frost > 0 else 0.0, step * 4.0)
	shock_t = maxf(0.0, shock_t - step)
	opp_view.shock = clampf(shock_t / 0.4, 0.0, 1.0)
	var p := m.player
	pl_view.cuff_side = -1.0 if p.lock_hand == "L" else 1.0
	pl_view.cuff = move_toward(pl_view.cuff, 1.0 if p.lock > 0 else 0.0, step * 6.0)
	if p.lock < lock_prev - 1 and p.lock > 0:
		# a press of the dead arm's button: it jerks, and frees sooner
		memo["lockShake"] = 1.0
		lock_shaken = true
		Sound.fight_event({"type": "armShake"}, m)
	memo["lockShake"] = maxf(0.0, float(memo.get("lockShake", 0.0)) - step * 5.0)
	if lock_prev > 0 and p.lock == 0:
		hud.popup("BRAS LIBÉRÉ !", Color("#7dffb0"), Vector2(960, 560), true)
		Sound.fight_event({"type": "armFree"}, m)
		if lock_shaken: fstats.armFreed = 1
		lock_shaken = false
	lock_prev = p.lock
	soap_t = maxf(0.0, soap_t - step)
	opp_slip_t = maxf(0.0, opp_slip_t - step)


## The soap ring: after a whiff he slides past you, or lands on his backside and sits there.
func _soap_pose(po: Dictionary, _dt: float) -> void:
	if opp_slip_t <= 0.0: return
	var dur := float(memo.get("oppSlipDur", 0.6))
	var k := 1.0 - opp_slip_t / dur
	var dir := float(memo.get("oppSlipDir", 1.0))
	if memo.get("oppFell", false):
		var down := sin(PI * clampf(k * 1.15, 0.0, 1.0))
		po["sx"] = float(po.sx) + dir * 140.0 * sin(PI * minf(1.0, k * 2.0)) * 0.7
		po["sy"] = float(po.sy) + 70.0 * down
		po["sqY"] = 1.0 - 0.28 * down
		po["rot"] = float(po.get("rot", 0.0)) + dir * 0.25 * down * sin(anim_o.time * 9.0)
	else:
		po["sx"] = float(po.sx) + dir * 170.0 * sin(PI * k)
		po["rot"] = float(po.get("rot", 0.0)) + dir * 0.16 * sin(PI * k)


func _finish_word(text: String, col: Color, snd: String) -> void:
	manga.word(text, Vector2(960, 560), 110, col, -0.08, 1.2)
	Sound.play(snd, 0.0, 1.0, 0.0)


## The finish ends on the canvas: a big thud, the crowd on its feet.
func _finish_land(text := "BADABOUM !") -> void:
	if spin_landed: return
	spin_landed = true
	trauma = 1.0; zoom_kick = 0.1
	manga.impact(OPP_POS + Vector2(0, -60), 0.12)
	manga.word(text, Vector2(960, 420), 130, Color("#ffb02e"), -0.08, 0.9)
	Sound.play("knockdown", -2.0)
	Sound.play("crowd_roar", -2.0)


## The thrown object: leaves the hand at the release, flies for its last thrown.flight frames.
func _props_flight() -> void:
	var o := m.opp
	if o.state == "telegraph" and o.move != null and o.move.has("thrown"):
		var fl := float(o.dur) * float(o.move.thrown.flight) / float(o.move.telegraph)
		var u := (float(o.f) - (float(o.dur) - fl)) / fl
		if u >= 0.0:
			var side := 1.0 if o.move.hand == "L" else -1.0
			var g := "gL" if o.move.hand == "L" else "gR"
			var hand := OPP_POS + Vector2(anim_o.value(g + "x"), anim_o.value(g + "y")) * OPP_SCALE
			props.set_flight(String(o.move.thrown.prop), hand if props.flight == null else props.flight.from, clampf(u, 0.0, 1.0), bool(o.move.thrown.get("lob", false)), side)
			return
	if props.flight != null and o.state != "telegraph": props.arrive(false)
	elif o.state != "telegraph": props.clear()


## A stand-in opponent state for end-of-fight poses that the core does not model.
## Crazy rules that move the bodies: bouncing, floating, slipping, small. ph: a phase offset.
func _rule_pose(p: Dictionary, ph: float) -> void:
	var t := anim_o.time + ph
	if rule_fx.has("bounce"): p.sy = float(p.sy) - absf(sin(t * 4.2)) * 60.0
	if rule_fx.has("moon"): p.sy = float(p.sy) - 30.0 - sin(t * 1.4) * 26.0
	if rule_fx.has("soap"): p.sx = float(p.sx) + sin(t * 1.7) * 26.0 + sin(t * 4.3) * 8.0
	if rule_fx.has("mini"):
		p.scale = float(p.scale) * 0.68
		p.sy = float(p.sy) - (0.0 if ph == 0.0 else 120.0)


func _fake_state(st: String) -> OpponentAI:
	var o := m.opp
	o.state = st
	return o


func _camera(delta: float) -> void:
	trauma = maxf(0.0, trauma - delta * 2.2)
	zoom_kick = move_toward(zoom_kick, 0.0, delta * 0.5)
	var sh := trauma * trauma
	var t := Time.get_ticks_msec() * 0.001
	cam.offset = Vector2(sin(t * 61.0) + sin(t * 37.0) * 0.6, cos(t * 53.0) + sin(t * 29.0) * 0.6) * 22.0 * sh
	cam.rotation = sin(t * 43.0) * 0.012 * sh
	# a slow breathing drift, a little toward the player's dodge side, and impact zooms
	var drift := Vector2(anim_p.value("x") * 0.06 + sin(t * 0.4) * 6.0, sin(t * 0.33) * 4.0)
	var focus := Vector2(960, 540) + drift
	var z := 1.0 + zoom_kick
	if spin_pos != Vector2.ZERO:
		# follow the finish, but never above the arena (the launch goes off the top of the screen)
		var fp := Vector2(clampf(spin_pos.x, 600.0, 1320.0), maxf(spin_pos.y, OPP_POS.y - 160.0))
		focus = focus.lerp(fp + Vector2(0, -120), 0.45)
		z -= 0.04
	elif m.phase == "count" and m.down != null and m.down.who == "opp":
		focus = focus.lerp(OPP_POS + Vector2(0, -60), 0.35)
		z += 0.12
	cam.position = cam.position.lerp(focus, minf(1.0, delta * 6.0))
	cam.zoom = cam.zoom.lerp(Vector2(z, z), minf(1.0, delta * 10.0))


func _opp_head_screen() -> Vector2:
	return OPP_POS + Vector2(anim_o.value("headX"), -300.0 + anim_o.value("headY") + anim_o.value("crouch") * 0.5) * OPP_SCALE * Vector2(1, float(m.opp.def.look.get("height", 1.0)))


func _events(evs: Array) -> void:
	seen[m.opp.state] = true
	seen[m.phase] = true
	for e in evs:
		seen[e.type] = true
		Sound.fight_event(e, m)
		_track(e)
		match e.type:
			"super":
				cutin.title = String(e.get("name", "COUP DE GRÂCE")) + " !"
				cutin.element = PunchMotion.fx_for(String(e.get("id","")),String(m.player.element))
				cutin.hits = int(m.t.super.levels[int(e.get("level",1))-1].hits)
				cutin.start()
			"hit":
				if e.by == "player":
					var dir := 1.0 if e.hand == "L" else -1.0
					memo.hitN += 1
					memo.hitDir = dir
					memo.hitHigh = e.high
					memo.hitBig = bool(e.get("counter", false)) or bool(e.get("super", false)) or bool(e.get("weak", false))
					memo.last = "hurt"
					var at := _opp_head_screen() if e.high else OPP_POS + Vector2(0, -110 * OPP_SCALE)
					at += Vector2(-dir * 30, 10)
					anim_o.flash = 1.0
					var kind := "light"
					if e.super:
						kind = "critical"
						trauma = 0.9; zoom_kick = 0.08
						flash_rect.color = Color(1, 1, 1, 0.10)
						ring.hype = 1.0
						var SL: Dictionary = m.t.super.levels[int(e.level) - 1]
						var blow := int(e.get("blow", 0))
						var last := blow == int(SL.hits) - 1
						if blow == 0: hud.popup(String(SL.name) + " !", Color("#ffd23a"), Vector2(960, 330), true)
						match String(SL.id):
							"tornade":
								manga.word(["VRRR !", "FIOU !", "VLOUF !"][blow % 3], at + Vector2(-dir * 220, -60), 80, Color("#9fe8ff"), -dir * 0.2, 0.35)
							"marteau":
								trauma = 1.0; zoom_kick = 0.12
								flash_rect.color = Color(1, 1, 1, 0.12)
								manga.impact(at, 0.10)
							"comete":
								if last:
									zoom_kick = 0.12; trauma = 1.0
									manga.focus(at, 0.6)
							"eternelle":
								if last:
									flash_rect.color = Color(1, 0.85, 0.3, 0.24)
									manga.impact(at, 0.10)
							"toupie":
								manga.word(["ZIP !", "ZAP !", "ZOU !", "FIOU !"][blow % 4], at + Vector2(-dir * 200, -80 + blow * 6), 70, Color("#ffb0f0"), -dir * 0.25, 0.3)
								if last: manga.focus(at, 0.5)
							"volcan":
								zoom_kick = 0.14; trauma = 1.0
								flash_rect.color = Color(1, 0.45, 0.1, 0.26)
								manga.impact(at, 0.10)
								manga.word("ÉRUPTION !", Vector2(1340, 832), 76, Color("#ff6a1a"), -0.08, 1.0)
								fx.add("critical", at + Vector2(0, -60), 1.0)
							"tonnerre":
								flash_rect.color = Color(0.75, 0.9, 1.0, 0.18 if not last else 0.32)
								manga.word("KRAK !" if not last else "BOUM !!", at + Vector2(-dir * 230, -90), 90 if not last else 130, Color("#bfe8ff"), -dir * 0.15, 0.5)
								if last:
									trauma = 1.0; zoom_kick = 0.12
									manga.impact(at, 0.10)
					elif e.counter:
						kind = "counter"
						trauma = 0.6; zoom_kick = 0.06; dilate_t = 0.3
						ring.hype = minf(1.0, ring.hype + 0.5)
						hud.popup("CONTRE !", Color("#ffd23a"), Vector2(960, 330), true)
					elif e.armor:
						kind = "blocked"
						hud.popup("BLINDÉ", Color("#cfd8e6"), Vector2(960, 330))
					elif e.riposte or e.combo >= 3:
						kind = "strong"; trauma = 0.35
						if e.riposte: hud.popup("RIPOSTE !", Color("#7fffd4"), Vector2(960, 330))
					else:
						trauma = maxf(trauma, 0.18)
					if e.get("fire", false) and kind == "light":
						kind = "strong"; trauma = maxf(trauma, 0.3)
					fx.add(kind, at, dir)
					# secondary motion: the head snaps, the body squashes; big hits knock him back
					var lvl: float = {"light": 0.0, "strong": 1.0, "counter": 2.0, "critical": 3.0}.get(kind, 0.0)
					anim_o.impulse("headRot", dir * (6.0 if e.high else 1.5) * (1.0 + lvl * 0.35))
					anim_o.impulse("squish", (3.0 if e.high else -2.0) * (1.0 + lvl * 0.3))
					if lvl > 0.0:
						anim_o.impulse("x", dir * 500.0 * lvl)
						anim_o.impulse("lean", dir * 1.2 * lvl)
						anim_o.impulse("y", -300.0 * lvl if not e.high else 200.0 * lvl)
					_hit_word(kind, at, dir, e.get("fire", false))
				else:
					var mv := _move(e.move)
					if mv.has("thrown"): props.arrive(true)
					var anim: String = mv.get("anim", "jab")
					memo.pHit = "jaw" if anim == "uppercut" else ("body" if anim == "body" or anim == "kick" else "head")
					memo.pHitDir = -1.0 if e.hand == "L" else 1.0
					memo.pHitN += 1
					memo.last = "landed"
					trauma = 0.55 if e.dmg > 12 else 0.4
					zoom_kick = 0.03
					anim_p.flash = 1.0
					fx.add("hurt", PL_POS + Vector2(memo.pHitDir * -20, -330 * PL_SCALE), 1.0)
					manga.word(["OUF !", "AÏE !", "OUILLE !"][word_i % 3], Vector2(960 + memo.pHitDir * 330, 640), 74, Color("#ff6a5a"), memo.pHitDir * 0.12)
					word_i += 1
					if e.dmg > 12: manga.focus(Vector2(960, 620), 0.3)
					anim_p.impulse("headX", memo.pHitDir * 900.0)
			"blocked":
				if e.by == "opp":
					fx.add("blocked", _opp_head_screen() + Vector2(0, 60 if e.high else 260), 1.0)
					memo.last = "blocked"
					trauma = maxf(trauma, 0.12)
				else:
					fx.add("blocked", PL_POS + Vector2(0, -360 * PL_SCALE), 1.0)
					memo.last = "blocked"
					trauma = maxf(trauma, 0.2)
			"whiff":
				fx.add("whiff", OPP_POS + Vector2(0, -250), 1.0 if m.player.punch != null and m.player.punch.hand == "L" else -1.0)
			"dodge":
				memo.last = "dodged"
				if e.perfect:
					hud.popup("PARFAIT !", Color("#7fffd4"), Vector2(960, 330))
					dilate_t = 0.18
			"stunned":
				hud.popup("SONNÉ !", Color("#ffb02e"), Vector2(960, 330), true)
			"frost":
				fstats.frostHits += 1
				fx.add("blocked", _opp_head_screen() + Vector2(0, 60), 1.0)
				if m.opp.frost == int(m.element().get("frost", 0)) and opp_view.frost < 0.3:
					hud.popup("GELÉ !", Color("#bff4ff"), Vector2(960, 330))
			"shock":
				fstats.shocks += 1
				shock_t = 0.7
				hud.popup("ÉLECTROCUTÉ !", Color("#fff35a"), Vector2(960, 330), true)
				flash_rect.color = Color(1, 1, 0.75, 0.45)
				trauma = maxf(trauma, 0.5)
			"armLock":
				# the Referee's lock: CRAC, a whistle, the arm goes dead
				var side := -1.0 if String(e.hand) == "L" else 1.0
				manga.word("CRAC !", Vector2(960 + side * 300, 700), 100, Color("#ff5a4a"), side * 0.12, 0.8)
				hud.popup("BRAS %s BLOQUÉ !" % ("GAUCHE" if String(e.hand) == "L" else "DROIT"), Color("#ff6a5a"), Vector2(960, 420), true)
				manga.focus(Vector2(960 + side * 300, 760), 0.6)
				trauma = maxf(trauma, 0.7)
				dilate_t = 0.3
				lock_shaken = false
				if not demo: hud.hint("Ton bras est bloqué ! Tape plusieurs fois avec lui pour le libérer, et frappe de l’autre.")
			"rage":
				hud.popup("IL S’ÉNERVE !", Color("#ff5a4a"), Vector2(960, 300), true)
				anim_o.impulse("y", -500.0)
				ring.hype = 1.0
			"combo":
				manga.word("ENCHAÎNEMENT !", Vector2(960, 260), 60, Color("#ff9a3a"), 0.06, 0.6)
			"readYou":
				manga.word("LU !", _opp_head_screen() + Vector2(-160, -120), 70, Color("#ffe14a"), -0.1, 0.6)
			"slide":
				soap_t = 0.4
				fx.add("whiff", PL_POS + Vector2((-1.0 if String(e.dir) == "L" else 1.0) * 300, -60), 1.0)
				if e.get("warn", false): hud.popup("ÇA GLISSE !", Color("#9fe8ff"), Vector2(960, 860))
			"slip":
				hud.popup("OUPS ! ÇA DÉRAPE !", Color("#9fe8ff"), Vector2(960, 820), true)
				manga.word("ZIIIP !", Vector2(960 + (-1.0 if String(e.dir) == "L" else 1.0) * 380, 760), 80, Color.WHITE, 0.1, 0.7)
				Sound.play("crowd_laugh", -6.0)
			"oppSlide", "oppSlip":
				var fell: bool = e.type == "oppSlip"
				memo["oppFell"] = fell
				memo["oppSlipDir"] = 1.0 if String(e.get("dir", "R")) == "L" else -1.0
				memo["oppSlipDur"] = (float(m.t.soap.oppSlide) + (float(m.t.soap.oppFallFrames) if fell else 0.0) + 20.0) / 60.0
				opp_slip_t = float(memo.oppSlipDur)
				if fell:
					fstats.oppSlips += 1
					manga.word("PLAF !", OPP_POS + Vector2(0, 20), 90, Color("#9fe8ff"), -0.12, 0.8)
					hud.popup("IL A GLISSÉ ! FRAPPE !", Color("#7dffb0"), Vector2(960, 330), true)
					Sound.play("crowd_laugh", -4.0)
					Sound.play("slip", -2.0, 0.8)
				else:
					Sound.play("slide_long", -6.0)
			"weakSpot":
				manga.impact(_opp_head_screen(), 0.1)
				manga.focus(_opp_head_screen(), 0.8)
				# the opponent's flaw: a big moment, slowed down, the crowd on its feet
				hud.popup("POINT FAIBLE !", Color("#ffd84a"), Vector2(960, 300), true)
				hud.popup(String(e.label), Color.WHITE, Vector2(960, 380))
				hud.weak_flash = 1.0
				fx.add("critical", _opp_head_screen() + Vector2(0, 40), 1.0)
				trauma = 0.85; zoom_kick = 0.1; dilate_t = 0.45
				flash_rect.color = Color(1, 0.95, 0.7, 0.55)
				ring.hype = 1.0
				anim_o.impulse("headRot", 9.0)
			"parried":
				hud.popup("PARÉ !", Color("#ffd84a"), Vector2(960, 330), true)
				trauma = 0.3
			"armor":
				hud.popup("TIENS BON !", Color("#fff0a0"), Vector2(560, 640), false)
				trauma = 0.35
			"armorBroken":
				hud.popup("BLINDAGE BRISÉ !", Color("#cfd8e6"), Vector2(960, 330), true)
				trauma = 0.7
			"knockdown":
				trauma = 1.0
				ring.hype = 1.0
				flash_rect.color = Color(1, 1, 1, 0.5)
				hud.popup("K.-O. !" if e.tko else "AU TAPIS !", Color("#ff5a4a"), Vector2(960, 400), true)
				var kd_at := _opp_head_screen() if e.who == "opp" else Vector2(960, 700)
				manga.impact(kd_at, 0.12)
				manga.focus(kd_at, 1.0)
				referee.enter()
				var C: Dictionary = Modes.data().crowd
				if e.who == "opp": crowd_throw.bouquets(int(C.bouquets))
				else: crowd_throw.tomatoes(int(C.tomatoes))
				var fin := String(e.get("finish", "")) if e.who == "opp" else ""
				if cap.has("finish") and fin != "": fin = String(cap.finish)  # captures: --finish=ice
				memo["finish"] = fin
				# his own way to fall and to get up: from his id, changing with each knockdown, the
				# fall turned by where the blow came from
				var hh := absi(opp_id.hash())
				memo["fall"] = BoxAnimator.FALL_KINDS[(hh + m.opp.knockdowns + (1 if memo.get("hitDir", 1.0) < 0.0 else 0)) % 4]
				memo["rise"] = BoxAnimator.RISE_KINDS[(hh / 7 + m.opp.knockdowns) % 4]
				memo["spin"] = int(m.t.match.spinFrames) if fin != "" else 0
				spin_landed = false
				finish_u = -1.0
				if fin == "spin":
					manga.word("QUELLE TOUPIE !", Vector2(960, 640), 96, Color("#9fe8ff"), -0.1, 1.6)
					Sound.play("dizzy", -2.0)
			"roundEnd":
				ads.show_ad(Modes.ad_for(absi(opp_id.hash()) % 97 + maxi(GameData.fight_seed, 0), int(e.round)), float(m.t.match.breakFrames) / 60.0 - 0.3)
			"bell":
				ring.hype = 0.6
				hud.popup("BOXE !" if e.start else "GONG !", Color.WHITE, Vector2(960, 420), true)
			"count":
				# the wake-up kick: just before he gets up, or at nine when he stays down
				var n := int(e.get("n", 0))
				var kick: bool = m.down != null and m.down.who == "opp" and (n == int(m.down.getupAt) - 1 or n == 9)
				referee.count(n, kick)
			"gag":
				gags.start(e)
				hud.popup(String(e.text), Color("#ffe14a"), Vector2(960, 250), true)
				ring.hype = 0.9
				trauma = maxf(trauma, 0.35)
				if e.kind == "pause": referee.enter()
			"gagEnd":
				referee.leave()
				hud.popup("BOXE !", Color.WHITE, Vector2(960, 420), true)
			"recover":
				# a green "+" every few points, not on every press
				if int(float(e.total) / 5.0) != int((float(e.total) - float(e.amount)) / 5.0):
					hud.popup("+%d" % int(e.total), Color("#7dffb0"), Vector2(360, 230))
			"getup":
				referee.leave()
			"matchEnd":
				Sound.music("victory" if e.get("winner", "") == "player" else "defeat")
				if String(e.method).contains("KO"): referee.stop_fight()
				else: referee.leave()
			"telegraph":
				# a special announces itself by name, Super Punch-Out style, so it can be learned
				var mv: Dictionary = m.opp.def.moves.get(e.move, {})
				var repeat: bool = mv.has("thrown") and render_frame - last_throw_call < 150
				if mv.has("thrown"):
					last_throw_call = render_frame
					seen["throw"] = true
				if not e.get("feint", false) and not mv.is_empty() and OpponentAI.is_special_move(mv) and not repeat:
					var col := Color("#9fd8ff") if mv.get("armored", false) else (Color("#ff5a3c") if mv.get("cue", "") == "red" else Color("#ffd23a"))
					manga.word(String(mv.label).to_upper() + " !", _opp_head_screen() + Vector2(-330, -10), 64, col, -0.1, 0.9)
					zoom_kick = maxf(zoom_kick, 0.025)
					seen["special"] = true


## A comic-book sound word on the player's hits: bigger and louder for bigger hits.
func _hit_word(kind: String, at: Vector2, dir: float, fire := false) -> void:
	word_i += 1
	var off := Vector2(-dir * 170, -90)
	if fire and kind == "strong":
		manga.word(["FLAM !", "CRAC !", "FWOOM !"][word_i % 3], at + off, 100, Color("#ff7a1a"), -dir * 0.18, 0.5)
		return
	match kind:
		"light": manga.word(["PAF !", "POC !", "TAP !"][word_i % 3], at + off, 62, Color("#fff4c0"), -dir * 0.15, 0.4)
		"strong": manga.word(["BAM !", "PAN !", "VLAN !"][word_i % 3], at + off, 92, Color("#ffb02e"), -dir * 0.18)
		"counter":
			manga.word("VLAAAN !!", at + off * 1.2, 124, Color("#ffd23a"), -dir * 0.2, 0.7)
			manga.focus(at, 0.5)
		"critical":
			manga.word("IMPACT !", Vector2(1350 if dir<0.0 else 570, 504), 68, Color("#fff2b0"), -dir*.08, 0.45)
			manga.impact(at, 0.09)
			manga.focus(at, 0.8)
		"blocked": manga.word("TOC", at + off * 0.6, 52, Color("#a8d8ff"), dir * 0.1, 0.35)


func _move(id) -> Dictionary:
	for mv in m.opp.def.moves:
		if mv is Dictionary and mv.get("id") == id: return mv
	if m.opp.def.moves is Dictionary and m.opp.def.moves.has(id): return m.opp.def.moves[id]
	return {}


func _capture() -> void:
	render_frame += 1
	if cap.has("pauseAt") and render_frame == int(cap.pauseAt): _set_paused(true)
	if cap.has("trophyAt") and render_frame == int(cap.trophyAt): hud.trophy(Trophies.all()[11])
	if cap.has("volleyAt") and render_frame >= int(cap.volleyAt) and m.opp.state == "guard" and not seen.has("throw") and (m.opp.queue.is_empty() or not m.opp.queue[0].has("move") or m.opp.queue[0].move != "jetG"):
		m.opp.queue = [{"move": "jetG"}, {"wait": 10}, {"move": "jetD"}, {"wait": 10}, {"move": "jetFin"}]
	if cap.has("lockAt") and render_frame == int(cap.lockAt):  # captures: the arm lock without the grab
		m.player.lock = 360; m.player.lock_hand = "L"
		_events([{"type": "armLock", "hand": "L", "frames": 360}])
	if cap.has("moveAt") and render_frame == int(cap.moveAt): m.opp.queue = [{"move": String(cap.get("move", "cle"))}]  # captures: --moveAt=200 --move=cle
	if cap.has("tipAt") and render_frame == int(cap.tipAt): hud.hint(_dodge_tip(m.opp.def.moves.values()[1]))
	if render_frame % 120 == 0 and not cap.is_empty(): print("frame ", render_frame, " ", m.phase, " ", m.opp.state)
	if render_frame > 60 * 400: get_tree().quit()  # safety: a trigger that never comes
	if cap.has("on") and not cap.has("from") and seen.has(cap.on):
		cap["from"] = str(render_frame + int(cap.get("delay", "0")))
	if cap.has("still") and (cap.has("from") or not cap.has("on")) and render_frame == int(cap.get("from", cap.get("at", "120"))):
		get_viewport().get_texture().get_image().save_png(cap.still)
		get_tree().quit()
	if cap.has("on") and not cap.has("from") and seen.has(cap.on):
		cap["from"] = str(render_frame + int(cap.get("delay", "0")))
	if cap.has("sheet") and (cap.has("from") or not cap.has("on")):
		var from := int(cap.get("from", "120"))
		var every := int(cap.get("every", "4"))
		if render_frame >= from and (render_frame - from) % every == 0:
			if sheet == null: sheet = Image.create(1920, 1080, false, Image.FORMAT_RGBA8)
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
			sheet.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i((sheet_n % 4) * 480, (sheet_n / 4) * 270))
			sheet_n += 1
			if sheet_n == 16:
				sheet.save_png(cap.sheet)
				get_tree().quit()


## The super for this fight: the equipped one, or --super=N / --super=id in captures.
func _cap_super() -> int:
	if not cap.has("super"): return GameData.equipped_super()
	var v := String(cap.super)
	if v.is_valid_int(): return int(v)
	var L: Array = GameData.tuning().super.levels
	for i in L.size():
		if String(L[i].id) == v: return i + 1
	return 1
