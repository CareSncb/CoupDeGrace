class_name Match
extends RefCounted
## One fight: clock, damage, meter, knockdowns, rounds, decision and statistics. Port of
## src/core/match.js. Call step(input) 60 times per second; read drain_events() for sound and visuals.
## Phases: intro, fight, count, roundBreak, over.

var t: Dictionary
var diff: Dictionary
var def: Dictionary
var rng: Rng
var player: Player
var opp: OpponentAI
var round := 1
var time_left: int
var phase := "intro"
var pf := 0
var freeze := 0
var slow := 0
var events: Array = []
var round_kd := {"player": 0, "opp": 0}
var down = null  # Dictionary or null
var result = null  # Dictionary or null
var score = null
var frame := 0
var combo_clock := 0
var gag_rng: Rng          # its own stream: incidents never change the opponent's choices
var ko_rng: Rng           # whether a knockdown is the last one
var elem_rng: Rng         # the lightning's shocks
var soap_rng: Rng         # the soap ring: whether he falls
var gag = null            # the running 'pause' incident (Dictionary) or null
var gag_at := -1
var round_frames := 0
var force_gag := ""      # captures only (--gag=<id>): that incident, early in round 1
var stats := {
	"thrown": 0, "landed": 0, "blocked": 0, "counters": 0, "supers": 0, "dodges": 0, "perfectDodges": 0,
	"taken": 0, "guarded": 0, "ripostes": 0, "combo": 0, "maxCombo": 0, "kdInflicted": 0, "kdSuffered": 0,
	"damageDealt": 0.0, "frames": 0,
}


func _init(tuning: Dictionary, opponent: Dictionary, difficulty: Dictionary, seed_value: int = 1, super_level: int = 1, element := "feu") -> void:
	# the hard levels give him more health (difficulty.oppHealth)
	if float(difficulty.get("oppHealth", 1.0)) != 1.0:
		opponent = opponent.duplicate()
		opponent.health = OpponentAI.jround(float(opponent.health) * float(difficulty.oppHealth))
	t = tuning; diff = difficulty; def = opponent
	rng = Rng.new(seed_value)
	player = Player.new(t); player.rhythm_mode = true
	player.super_level = super_level
	player.element = element
	opp = OpponentAI.new(def, rng, diff)
	time_left = int(t.match.roundSeconds) * 60
	events.append({"type": "intro", "round": 1})
	gag_rng = Rng.new(seed_value + 7919)
	ko_rng = Rng.new(seed_value + 104729)
	elem_rng = Rng.new(seed_value + 1299709)
	soap_rng = Rng.new(seed_value + 15485863)
	plan_gag()


## Picks whether and when this round has a wacky incident.
func plan_gag() -> void:
	var G: Dictionary = t.gags
	var yes := gag_rng.next() < float(G.chance)
	var at := gag_rng.range_int(int(G.minFrame), int(G.maxFrame))
	gag_at = at if yes else -1
	round_frames = 0


## Fires the round's incident when both boxers are neutral.
func maybe_gag() -> bool:
	var p := player
	var o := opp
	if gag_at < 0 or round_frames < gag_at: return false
	if not (o.state == "guard" or o.state == "idle") or not (p.state == "idle" or p.state == "block"): return false
	var pool: Array = []
	for g in t.gags.list:
		var c: Dictionary = (g as Dictionary).duplicate(); c["w"] = 1; pool.append(c)
	if def.has("gag"):
		var c2: Dictionary = (def.gag as Dictionary).duplicate(); c2["w"] = 3; pool.append(c2)
	var gg: Dictionary = gag_rng.weighted(pool)
	for c3 in pool:
		if c3.id == force_gag: gg = c3
	gag_at = -1
	events.append({"type": "gag", "id": gg.id, "kind": gg.kind, "frames": gg.frames, "text": gg.text})
	if gg.kind == "opp": o.set_state("stunned", int(gg.frames))
	elif gg.kind == "player":
		p.set_state("hit", int(gg.frames)); o.set_state("guard", int(gg.frames))
	else:
		phase = "gag"; pf = 0; gag = gg; p.reset_state(); o.set_state("guard", 30)
	return true


## Events since the last call.
## The player's element (tuning.elements), fire when unknown.
func element() -> Dictionary:
	var E: Array = t.get("elements", [])
	for e in E:
		if String(e.id) == player.element: return e
	return E[0] if E.size() else {"id": "feu", "mult": t.fire.mult}


func drain_events() -> Array:
	var e := events
	events = []
	return e


## Speed the main loop should run logic at (slow motion).
func time_scale() -> float:
	return float(t.slowmo.scale) if slow > 0 else 1.0


## Advances one logic frame.
func step(inp: Dictionary = {}) -> void:
	frame += 1
	if phase == "fight": player.read_input(inp, freeze > 0)
	if freeze > 0:
		freeze -= 1
		return
	if slow > 0: slow -= 1
	pf += 1
	match phase:
		"intro":
			if pf >= t.match.introFrames:
				phase = "fight"; pf = 0; events.append({"type": "bell", "start": true})
		"fight": fight_step()
		"count": count_step(inp)
		"gag":
			if pf >= int(gag.frames):
				phase = "fight"; gag = null; events.append({"type": "gagEnd"})
		"roundBreak":
			if pf >= t.match.breakFrames: start_round(round + 1)


func fight_step() -> void:
	var p := player
	var o := opp
	var ev := events
	stats.frames += 1
	if combo_clock > 0:
		combo_clock -= 1
		if combo_clock == 0: stats.combo = 0
	time_left -= 1
	if time_left <= 0:
		end_round()
		return
	round_frames += 1
	if maybe_gag() and phase != "fight": return
	var n0 := ev.size()
	var punch = p.tick(ev)
	if punch != null and punch.get("blow", 0) > 0: stats.thrown += 1
	p.pace(ev)
	for i in range(n0, ev.size()):
		if ev[i].type == "punch" or ev[i].type == "super": stats.thrown += 1
		if ev[i].type == "super": stats.supers += 1
	o.memory.guardFrames = o.memory.guardFrames + 1 if p.state == "block" else 0
	if (p.state == "dodge" or p.state == "slip") and p.f == 0:
		o.memory["dodge" + p.dodge_dir] += 1
		o.memory.lastDodges.append(p.dodge_dir)
		if o.memory.lastDodges.size() > 6: o.memory.lastDodges.pop_front()
	if p.state == "duck" and p.f == 0: o.memory.duck += 1
	if punch != null: resolve_punch(punch)
	if phase != "fight": return
	var attack = o.tick(ev)
	# Leave enough time after forced hit-stun for a buffered defense to activate.
	if o.state == "telegraph" and o.f == 0 and p.state == "hit":
		var startup := maxi(int(t.block.startup), maxi(int(t.dodge.invulnFrom), int(t.duck.invulnFrom)))
		o.dur = maxi(o.dur, p.dur - p.f + startup)
	if attack != null: resolve_attack(attack)


func resolve_punch(pu: Dictionary) -> void:
	var T := t
	var p := player
	var o := opp
	var s := stats
	var ev := events
	var lvl = T.super.levels[pu.level - 1] if pu.super else null
	var v := o.vulnerability()
	if lvl != null and lvl.guardBreak and v.guard != "immune":
		v.guard = "none"; v["parry"] = false  # a charged Coup de grace goes through the guard
	if not pu.super:
		o.memory.lastZones.append("high" if pu.high else "low")
		if o.memory.lastZones.size() > 6: o.memory.lastZones.pop_front()
	if v.get("parry", false):
		# thrown into a parry stance: turned aside, and the answer comes at once
		p.set_state("recoil", int(T.punch.blockedRecoil))
		if p.buffer != null and p.buffer.type not in ["duck", "dodge"]: p.buffer = null
		s.combo = 0; p.riposte = 0
		o.parried(ev)
		freeze = int(T.hitstop.counter)
		return
	var r := HitResolve.punch_on_opponent(pu, v)
	if r.result == "whiff":
		s.combo = 0; p.riposte = 0
		ev.append({"type": "whiff"})
		return
	if r.result == "blocked":
		p.set_state("recoil", int(T.punch.blockedRecoil))
		if p.buffer != null and p.buffer.type not in ["duck", "dodge"]: p.buffer = null
		s.blocked += 1; s.combo = 0; p.riposte = 0
		o.on_punched("blocked", ev)
		ev.append({"type": "blocked", "by": "opp", "hand": pu.hand, "high": pu.high, "super": pu.super})
		freeze = int(T.hitstop.blocked)
		return
	var counter: bool = r.result == "counter"
	var zone: float = def.weakness.head if pu.high else def.weakness.body
	var base: float
	if pu.super: base = T.super.damage * lvl.mult / lvl.hits
	else: base = T.punch.dmgHead if pu.high else T.punch.dmgBody
	var riposte: bool = not pu.super and p.riposte > 0
	if riposte: p.riposte = 0
	var fire: bool = not pu.super and p.on_fire()
	var el: Dictionary = element() if fire else {}
	var counter_mult: float = 1.0
	if counter: counter_mult = float(o.move.get("counterMult", T.counter.mult)) if o.move != null else float(T.counter.mult)
	var armor: bool = v.get("armor", false)
	var armor_mult: float = float(T.armor.chipMult) if armor and not pu.super else 1.0  # an armoured wind-up only takes a scratch
	var ws: Dictionary = def.get("weakSpot", {})
	var weak: bool = not ws.is_empty() and HitResolve.is_weak_spot(ws, pu, o, counter, v)
	var dmg: float = base * (float(T.stamina.tiredMult) if pu.get("tired", false) else 1.0) * r.mult * counter_mult * (1.0 if weak else armor_mult) * (float(T.counter.riposteMult) if riposte else 1.0) * (float(el.mult) if fire else 1.0) * zone * (float(T.weakSpot.mult) if weak else 1.0) * float(diff.playerDamage)
	o.health -= dmg; p.landed = true
	if not pu.super and not pu.get("tired", false): p.add_meter(T.meter.onCounter if counter else T.meter.onHit)
	if weak: p.add_meter(T.weakSpot.meter)
	s.landed += 1; s.damageDealt += dmg; combo_clock = int(T.counter.comboGap); s.combo += 1; s.maxCombo = maxi(s.maxCombo, s.combo)
	if counter: s.counters += 1
	if riposte: s.ripostes += 1
	ev.append({"type": "hit", "by": "player", "dmg": dmg, "counter": counter, "riposte": riposte,
		"armor": armor and not pu.super, "super": pu.super, "level": pu.get("level"), "blow": pu.get("blow"),
		"high": pu.high, "hand": pu.hand, "combo": s.combo, "weak": weak, "fire": fire})
	freeze = (mini(int(T.hitstop.super), 4 if int(pu.get("blow",0))<int(lvl.hits)-1 else 8) if pu.super else int(T.hitstop.counter if counter or weak else T.hitstop.hit))
	if o.health <= 0:
		o.health = 0.0
		var fin: String = String(lvl.get("finish", "spin")) if lvl != null else ("spin" if pu.super else (String(el.get("finish", "")) if fire else ""))
		knockdown("opp", {"super": bool(pu.super), "counter": counter, "finish": fin})
		return
	if weak:
		# the third exploit floors him at once; he gets up with no more health than he had
		var ratio: float = o.health / float(def.health)
		if o.exploit_weak_spot(ws, T.weakSpot, ev):
			knockdown("opp"); down.restore = minf(float(down.restore), ratio)
		return
	if armor:
		if pu.super: o.armor_break(ev)  # only a Coup de grace stops him
		return
	if pu.get("tired", false) and not riposte: return
	o.on_punched("counter" if counter else "hit", ev)
	if el.has("frost"):  # ice: he slows down
		o.frost = int(el.frost); ev.append({"type": "frost"})
	if el.has("shock") and elem_rng.next() < float(el.shock):  # lightning: sometimes it jolts him
		o.queue = []; o.set_state("stunned", int(el.shockFrames)); ev.append({"type": "shock"})
	# some supers leave him dazed after their last blow
	if lvl != null and lvl.has("stun") and int(pu.blow) == int(lvl.hits) - 1 and phase == "fight" and o.state != "down": o.set_state("stunned", int(lvl.stun))


func resolve_attack(m: Dictionary) -> void:
	var T := t
	var p := player
	var o := opp
	var s := stats
	var ev := events
	var defense := p.defense()
	var r := HitResolve.attack_on_player(m, defense)
	var dmg: float = float(m.damage) * float(diff.oppDamage)
	# dodged too soon: some moves follow you; on the hard levels every move does (difficulty.dodgeWindow)
	var dw := INF
	if m.get("dodgeWindow", 0): dw = float(m.dodgeWindow)
	if diff.get("dodgeWindow", 0): dw = minf(dw, float(diff.dodgeWindow))
	var from_f: int = int(T.duck.invulnFrom if defense == "duck" else T.dodge.invulnFrom)
	if r.result == "avoided" and dw < INF and (defense != "duck" or diff.get("dodgeWindow", 0)) and p.f - from_f > dw:
		r.result = "hit"; r.mult = 1.0; ev.append({"type": "early"})  # dodged too soon: he followed
	# A previous opening cannot be carried across another incoming attack.
	p.riposte = 0
	s.combo = 0
	if r.result == "avoided":
		var perfect: bool = p.state != "slip" and p.f - from_f <= T.dodge.perfectWithin
		# Preserve authored multi-hit strings: only the last blow grants the fast punish.
		o.clean_evade = perfect and not m.get("chain")
		if o.clean_evade: p.riposte = int(T.counter.riposteFrames)
		if m.get("whiffOpen", 0):
			o.recover_frames = int(m.whiffOpen); o.crashed = true; ev.append({"type": "crash", "say": m.get("whiffSay")})
		p.add_meter(T.meter.onPerfectDodge if perfect else T.meter.onDodge)
		if perfect:
			o.recover_frames += int(T.counter.perfectDodgeOpening); s.perfectDodges += 1
		# Leave enough time for a legal counter from the actual defensive animation.
		if not m.get("chain"):
			var to_punch := maxi(0, p.attack_cancel_frame() - p.f)
			var guaranteed := maxi(0, to_punch + int(T.punch.startup) + int(diff.get("punishWindow", 13)) - int(m.active))
			o.recover_frames = maxi(o.recover_frames, guaranteed)
		if T.get("soapOn", false):
			# the soap ring: his whiff slides him past you, sometimes onto his backside
			var fall: bool = soap_rng.next() < float(T.soap.oppFall)
			o.recover_frames += int(T.soap.oppSlide) + (int(T.soap.oppFallFrames) if fall else 0)
			ev.append({"type": "oppSlip" if fall else "oppSlide", "dir": m.hand})
		s.dodges += 1
		ev.append({"type": "dodge", "kind": defense, "perfect": perfect, "move": m.id})
		return
	if r.result == "blocked":
		p.health -= dmg * T.block.damageMult
		o.recover_frames = OpponentAI.jround(o.recover_frames * 0.5)
		s.guarded += 1
		ev.append({"type": "blocked", "by": "player", "move": m.id})
		freeze = int(T.hitstop.blocked)
		if p.health <= 0:
			p.health = 0.0; knockdown("player")
		return
	var mult: float = r.mult * (1.25 if p.committed() else 1.0)
	p.health -= dmg * mult
	p.add_meter(-T.meter.lossOnHit)
	# a charging super with armor (tuning.super.levels[].armor) takes the blow and keeps going
	var armored: bool = p.state == "super" and bool(T.super.levels[int(p.punch.level) - 1].get("armor", false))
	if armored: ev.append({"type": "armor"})
	else:
		p.set_state("hit", int(T.hitstun)); p.buffer = null
	if m.get("chill", 0):
		p.chill = int(m.chill); ev.append({"type": "chill"})  # frozen gloves: slower punches for a while
	if m.get("drain", 0) and p.meter > 0:
		p.add_meter(-float(m.drain)); ev.append({"type": "drain"})  # steals the super meter
	if m.get("lockArm", 0):  # the final boss's arm lock: the arm on that side goes dead for a while
		p.lock = int(m.lockArm); p.lock_hand = "R" if m.hand == "L" else "L"
		ev.append({"type": "armLock", "hand": p.lock_hand, "frames": int(m.lockArm)})
	o.recover_frames = int(m.recoveryOnHit) if m.has("recoveryOnHit") else OpponentAI.jround(m.recovery * 0.5)
	s.taken += 1; s.combo = 0
	ev.append({"type": "hit", "by": "opp", "dmg": dmg * mult, "move": m.id, "hand": m.hand})
	freeze = int(T.hitstop.playerHit)
	if p.health <= 0:
		p.health = 0.0; knockdown("player")


## cause: {super, counter}, the blow that floored him.
func knockdown(who: String, cause: Dictionary = {}) -> void:
	var T := t
	phase = "count"; pf = 0; stats.combo = 0; combo_clock = 0; player.riposte = 0
	freeze = int(T.hitstop.knockdown); slow = int(T.slowmo.knockdownFrames)
	round_kd[who] += 1
	var tko: bool = round_kd[who] >= T.match.tkoKnockdowns
	if who == "opp":
		opp.knock_down(); stats.kdInflicted += 1
		var n := opp.knockdowns
		var g: Dictionary = def.getup
		var K: Dictionary = T.oneCountKO
		var chance: float = float(K.base) + (float(K.super) if cause.get("super", false) else 0.0) + (float(K.counter) if cause.get("counter", false) else 0.0) + float(K.perKnockdown) * (n - 1)
		# this time he stays down for the ten (never on the hard levels' first knockdowns)
		# champions resist (def.tough): less likely to stay down, and one more safe knockdown on the hard levels
		var tough: int = int(def.get("tough", 0))
		var safe: int = int(diff.get("safeDowns", 0)) + (tough if int(diff.get("safeDowns", 0)) > 0 else 0)
		var out: bool = not tko and n > safe and ko_rng.next() < chance * float(diff.get("koMult", 1.0)) * maxf(0.0, 1.0 - 0.35 * tough)
		var at: int = int(g.counts[n - 1] - diff.getupBonus) if n <= g.counts.size() and not out else 99
		# a finish (a super's, or a lit punch's element) plays before he lies still
		var spin: bool = String(cause.get("finish", "")) != ""
		down = {"who": who, "count": 0, "getupAt": 99 if tko else at,
			"restore": float(g.restore[mini(n, g.restore.size()) - 1]), "tko": tko, "healed": 0.0,
			"spin": spin, "finish": String(cause.get("finish", "")) if spin else "", "fall": int(T.match.fallFrames) + (int(T.match.spinFrames) if spin else 0)}
		player.set_state("idle"); player.buffer = null
		player.reset_pace()
	else:
		player.knockdowns += 1; stats.kdSuffered += 1
		player.set_state("down"); player.buffer = null
		var n := player.knockdowns
		down = {"who": who, "count": 0, "gauge": 0.0, "need": float(T.getup.baseNeed + T.getup.needPerKnockdown * (n - 1)), "tko": tko,
			"spin": false, "finish": "", "fall": int(T.match.fallFrames)}
		opp.queue = []; opp.set_state("guard", 9999)
	events.append({"type": "knockdown", "who": who, "tko": tko, "spin": down.spin, "finish": down.finish})


func count_step(inp: Dictionary) -> void:
	var T := t
	var d: Dictionary = down
	opp.f += 1; player.f += 1  # the fighter on the floor keeps animating
	if d.tko and pf >= int(d.fall) + 60:
		finish("player" if d.who == "opp" else "opp", "KO technique")
		return
	if pf > int(d.fall) and (pf - int(d.fall)) % 60 == 0:
		d.count += 1
		events.append({"type": "count", "n": d.count, "who": d.who})
	if d.who == "player" and not d.tko:
		if inp.get("punchL", false) or inp.get("punchR", false) or inp.get("super", false): d.gauge += T.getup.mashPerPress
		d.gauge = maxf(0.0, d.gauge - T.getup.decayPerFrame)
		if d.gauge >= d.need and pf > int(d.fall):
			var restore: Array = T.getup.restore
			player.health = T.player.health * restore[mini(player.knockdowns, restore.size()) - 1]
			player.reset_state()
			opp.set_state("guard", 50)
			phase = "fight"; down = null
			events.append({"type": "getup", "who": "player"})
			return
	if d.who == "opp" and not d.tko and (inp.get("punchL", false) or inp.get("punchR", false) or inp.get("super", false)):
		# catch your breath: mashing while he is down heals a little
		var room := minf(float(T.recover.maxPerDown) - float(d.healed), float(T.player.health) - player.health)
		var h := minf(float(T.recover.perPress), room)
		if h > 0:
			player.health += h
			d.healed = float(d.healed) + h
			events.append({"type": "recover", "amount": h, "total": d.healed})
	if d.who == "opp" and d.count >= d.getupAt:
		opp.get_up(d.restore)
		phase = "fight"; down = null
		events.append({"type": "getup", "who": "opp"})
		return
	if d.count >= 10: finish("player" if d.who == "opp" else "opp", "KO")


func end_round() -> void:
	var T := t
	events.append({"type": "bell", "start": false})
	if round >= T.match.rounds:
		decide()
		return
	phase = "roundBreak"; pf = 0
	player.health = minf(T.player.health, player.health + T.player.health * T.match.betweenRoundHeal)
	opp.health = minf(float(def.health), opp.health + float(def.health) * T.match.betweenRoundHeal)
	events.append({"type": "roundEnd", "round": round})


func start_round(n: int) -> void:
	stats.combo = 0; combo_clock = 0
	round = n; time_left = int(t.match.roundSeconds) * 60
	round_kd = {"player": 0, "opp": 0}
	player.reset_state()
	opp.reset_for_round()
	phase = "intro"; pf = 0
	gag = null; plan_gag()
	events.append({"type": "intro", "round": n})


## Points decision at the end of the last round.
func decide() -> void:
	var s := stats
	var mine: float = s.landed + 2 * s.counters + 10 * s.kdInflicted
	var theirs: float = 2 * s.taken + s.guarded * 0.5 + 10 * s.kdSuffered
	score = {"player": OpponentAI.jround(mine), "opp": OpponentAI.jround(theirs)}
	finish("player" if mine >= theirs else "opp", "Décision")


func finish(winner: String, method: String) -> void:
	phase = "over"; pf = 0
	result = {"winner": winner, "method": method, "round": round, "seconds": OpponentAI.jround(stats.frames / 60.0)}
	if winner == "player":
		opp.set_state("ko"); player.set_state("victory")
	else:
		opp.set_state("victory")
		if player.state != "down": player.set_state("ko")
	var e: Dictionary = result.duplicate()
	e["type"] = "matchEnd"
	events.append(e)
