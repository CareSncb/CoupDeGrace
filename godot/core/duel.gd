class_name Duel
extends RefCounted
## Online duel between two friends: two Players face each other, no AI and no randomness, so two
## machines fed the same inputs stay in step frame for frame (lockstep, see net/net_link.gd).
## Port of src/core/duel.js. Indices 0 and 1 are the two boxers; every event carries who.
## Phases: intro, fight, count, roundBreak, over.

var t: Dictionary
var p: Array[Player] = []
var round := 1
var time_left := 0
var phase := "intro"
var pf := 0
var freeze := 0
var frame := 0
var events: Array = []
var round_kd := [0, 0]
var down = null
var result = null
var score := [0, 0]
var stats: Array = []


## supers: the super punch each boxer equipped (1-based).
func _init(tuning: Dictionary, supers: Array = [1, 1]) -> void:
	var D: Dictionary = tuning.duel
	# the duel's own timing: a readable wind-up on every punch
	t = tuning.duplicate()
	var pu: Dictionary = (tuning.punch as Dictionary).duplicate()
	pu.startup = D.startup
	pu.recovery = D.recovery
	t.punch = pu
	for i in 2:
		var pl := Player.new(t)
		pl.super_level = int(supers[i]) if i < supers.size() else 1
		p.append(pl)
		stats.append({"thrown": 0, "landed": 0, "counters": 0, "blocked": 0, "dodges": 0, "kd": 0})
	time_left = int(D.roundSeconds) * 60
	events.append({"type": "intro", "round": 1})


func drain_events() -> Array:
	var e := events
	events = []
	return e


## Advances one logic frame with both boxers' inputs.
func step(in_a: Dictionary = {}, in_b: Dictionary = {}) -> void:
	var ins := [in_a, in_b]
	frame += 1
	if phase == "fight":
		for i in 2: p[i].read_input(ins[i], freeze > 0)
	if freeze > 0:
		freeze -= 1
		return
	pf += 1
	match phase:
		"intro":
			if pf >= int(t.match.introFrames):
				phase = "fight"; pf = 0
				events.append({"type": "bell", "start": true})
		"fight": fight_step()
		"count": count_step(ins)
		"roundBreak":
			if pf >= int(t.match.breakFrames): start_round(round + 1)


func fight_step() -> void:
	time_left -= 1
	if time_left <= 0:
		end_round()
		return
	# both boxers move on the same frame; their blows land in order 0 then 1
	var hits: Array = []
	for i in 2:
		var n0 := events.size()
		var imp = p[i].tick(events)
		if imp != null and imp.get("blow", 0) > 0: stats[i].thrown += 1
		for k in range(n0, events.size()):
			events[k]["who"] = i
			if events[k].type == "punch" or events[k].type == "super": stats[i].thrown += 1
		hits.append(imp)
	for i in 2:
		if hits[i] != null and phase == "fight": resolve(i, hits[i])


## Boxer a's blow pu reaches the other boxer.
func resolve(a: int, pu: Dictionary) -> void:
	var T := t
	var D: Dictionary = T.duel
	var A := p[a]
	var d := 1 - a
	var B := p[d]
	var lvl = T.super.levels[int(pu.level) - 1] if pu.super else null
	var def := B.defense()
	if def == "block" and lvl != null and lvl.get("guardBreak", false): def = ""  # a super goes through the guard
	var avoided: bool = def == "dodgeL" or def == "dodgeR" or (def == "duck" and pu.high)
	if avoided:
		var perfect: bool = def != "duck" and B.f - int(T.dodge.invulnFrom) <= int(T.dodge.perfectWithin)
		if perfect: B.riposte = int(T.counter.riposteFrames)
		B.add_meter(T.meter.onPerfectDodge if perfect else T.meter.onDodge)
		stats[d].dodges += 1
		events.append({"type": "dodge", "who": d, "by": a, "kind": def, "perfect": perfect})
		return
	if def == "block":
		var bb: float = T.punch.dmgHead if pu.high else T.punch.dmgBody
		B.health -= bb * float(D.damageMult) * float(T.block.damageMult)
		A.set_state("recoil", int(T.punch.blockedRecoil)); A.buffer = null
		B.blocks += 1; stats[d].blocked += 1
		events.append({"type": "blocked", "who": d, "by": a, "high": pu.high, "hand": pu.hand})
		freeze = int(T.hitstop.blocked)
		if B.blocks >= int(D.guardCrush):
			# the guard gives way after a few punches in a row
			B.blocks = 0; B.set_state("hit", int(D.crushStun)); B.buffer = null
			events.append({"type": "guardCrush", "who": d, "by": a})
		if B.health <= 0:
			B.health = 0.0
			knockdown(d)
		return
	var counter: bool = B.committed() and not pu.super
	var riposte: bool = not pu.super and A.riposte > 0
	var fire: bool = not pu.super and A.on_fire()
	var mult := 1.0
	if counter: mult *= float(D.counterMult)
	if riposte:
		mult *= float(T.counter.riposteMult)
		A.riposte = 0
	if def == "duck": mult *= float(D.duckBodyMult)
	if fire: mult *= float(T.fire.mult)
	var base: float
	if pu.super: base = float(T.super.damage) * float(lvl.mult) / float(lvl.hits)
	else: base = T.punch.dmgHead if pu.high else T.punch.dmgBody
	var dmg := base * float(D.damageMult) * mult
	B.health -= dmg; B.blocks = 0
	var stun := int(T.hitstun)
	if lvl != null and lvl.has("stun") and int(pu.get("blow", -1)) == int(lvl.hits) - 1: stun = int(lvl.stun)
	B.set_state("hit", stun); B.buffer = null
	B.add_meter(-float(T.meter.lossOnHit))
	if not pu.super: A.add_meter(T.meter.onCounter if counter else T.meter.onHit)
	A.landed = true
	stats[a].landed += 1
	if counter: stats[a].counters += 1
	events.append({"type": "hit", "who": d, "by": a, "dmg": dmg, "counter": counter, "riposte": riposte, "fire": fire, "super": pu.super,
		"level": pu.get("level"), "blow": pu.get("blow"), "high": pu.high, "hand": pu.hand})
	freeze = int(T.hitstop.super if pu.super else (T.hitstop.counter if counter else T.hitstop.hit))
	if B.health <= 0:
		B.health = 0.0
		knockdown(d)


func knockdown(who: int) -> void:
	var T := t
	var B := p[who]
	phase = "count"; pf = 0
	freeze = int(T.hitstop.knockdown)
	round_kd[who] += 1
	stats[1 - who].kd += 1
	var tko: bool = round_kd[who] >= int(T.match.tkoKnockdowns)
	B.knockdowns += 1
	B.set_state("down"); B.buffer = null
	var other := p[1 - who]
	other.set_state("idle"); other.buffer = null
	down = {"who": who, "count": 0, "gauge": 0.0, "need": float(T.getup.baseNeed) + float(T.getup.needPerKnockdown) * (B.knockdowns - 1), "tko": tko, "healed": 0.0}
	events.append({"type": "knockdown", "who": who, "tko": tko})


func count_step(ins: Array) -> void:
	var T := t
	var d: Dictionary = down
	var who: int = d.who
	var B := p[who]
	var W := p[1 - who]
	B.f += 1; W.f += 1
	if d.tko and pf >= int(T.match.fallFrames) + 60:
		finish(1 - who, "KO technique")
		return
	if pf > int(T.match.fallFrames) and (pf - int(T.match.fallFrames)) % 60 == 0:
		d.count += 1
		events.append({"type": "count", "n": d.count, "who": who})
	if not d.tko:
		# the boxer on the floor mashes to get up...
		if _mash(ins[who]): d.gauge += float(T.getup.mashPerPress)
		d.gauge = maxf(0.0, d.gauge - float(T.getup.decayPerFrame))
		# ...while the other one mashes to win back a little health
		if _mash(ins[1 - who]):
			var h := minf(float(T.recover.perPress), minf(float(T.recover.maxPerDown) - d.healed, float(T.player.health) - W.health))
			if h > 0:
				W.health += h; d.healed += h
				events.append({"type": "recover", "who": 1 - who, "amount": h, "total": d.healed})
		if d.gauge >= d.need and pf > int(T.match.fallFrames):
			var rs: Array = T.getup.restore
			B.health = float(T.player.health) * float(rs[mini(B.knockdowns, rs.size()) - 1])
			B.reset_state(); W.reset_state()
			phase = "fight"; down = null
			events.append({"type": "getup", "who": who})
			return
	if d.count >= 10: finish(1 - who, "KO")


static func _mash(inp: Dictionary) -> bool:
	return inp.get("punchL", false) or inp.get("punchR", false) or inp.get("super", false)


func end_round() -> void:
	var T := t
	events.append({"type": "bell", "start": false})
	if round >= int(T.match.rounds):
		decide()
		return
	phase = "roundBreak"; pf = 0
	for pl in p: pl.health = minf(float(T.player.health), pl.health + float(T.player.health) * float(T.match.betweenRoundHeal))
	events.append({"type": "roundEnd", "round": round})


func start_round(n: int) -> void:
	round = n
	time_left = int(t.duel.roundSeconds) * 60
	round_kd = [0, 0]
	for pl in p:
		pl.reset_state()
		pl.blocks = 0
	phase = "intro"; pf = 0
	events.append({"type": "intro", "round": n})


## Points decision after the last round: blows landed, counters and knockdowns.
func decide() -> void:
	for i in 2: score[i] = roundi(stats[i].landed + 2 * stats[i].counters + 10 * stats[i].kd)
	var w := 0
	if score[0] == score[1]: w = 0 if p[0].health >= p[1].health else 1
	else: w = 0 if score[0] > score[1] else 1
	finish(w, "Décision")


func finish(winner: int, method: String) -> void:
	phase = "over"; pf = 0
	result = {"winner": winner, "method": method, "round": round}
	p[winner].set_state("victory")
	if p[1 - winner].state != "down": p[1 - winner].set_state("ko")
	var e := {"type": "matchEnd"}
	e.merge(result)
	events.append(e)


## A short fingerprint of the state, compared between the two machines to catch a desync.
func hash_state() -> int:
	var h := frame
	for pl in p: h = (h * 31 + roundi(pl.health * 100.0) + pl.f * 7 + int(pl.meter * 3.0)) % 1000000007
	return h
