class_name OpponentAI
extends RefCounted
## Data-driven opponent. Port of src/core/opponent-ai.js. Its behaviour comes entirely from its
## definition (data/opponents/*.json): phases chosen by health and knockdowns, weighted patterns of
## steps (wait, move, feint, mirror, predict, parry, dark, taunt), reactions to being hit or blocked.
## The engine never names a specific boxer.
##
## States: guard, telegraph, active, recover, feint, taunt, parry, hit, stunned, block, cover,
## down, getup, ko, victory.

var def: Dictionary
var rng: Rng
var diff: Dictionary
var health: float
var knockdowns := 0
var clock := 0
var phase := 0
## Player habits, for adaptive opponents.
var memory := {"dodgeL": 0, "dodgeR": 0, "duck": 0, "block": 0, "lastZones": [], "lastDodges": [], "guardFrames": 0}
var random_guard := ""
var random_guard_idx := -1
var healing := 0.0
var weak_hits := 0      # weak-spot exploits since his last weak-spot knockdown
var crashed := false    # in the opening after a missed charge

var queue: Array = []
## Patterns since the last special one, and the moves thrown this fight (id -> true); see next_step().
var since_special := 0
var thrown := {}
var move = null  # Dictionary or null
var hits_in_row := 0
var pending_riposte := false
var recover_frames := 0
var say = null  # String or null
var dark := 0
var dark_total := 0
var parry_open := 0
var state := "guard"
var f := 0
var dur := 0


func _init(definition: Dictionary, random: Rng, difficulty: Dictionary) -> void:
	def = definition; rng = random; diff = difficulty
	health = float(def.health)
	reset_for_round()


func reset_for_round() -> void:
	queue = []; move = null; hits_in_row = 0
	pending_riposte = false; recover_frames = 0; say = null
	dark = 0; dark_total = 0; parry_open = 0
	set_state("guard", 40)


func set_state(s: String, d: int = 0) -> void:
	state = s; f = 0; dur = d


func speed() -> float:
	return float(def.phases[phase].speed) * float(diff.oppSpeed)


## JavaScript Math.round for the positive values used here.
static func jround(x: float) -> int:
	return int(floor(x + 0.5))


## Scales a duration by the current speed.
func frames(n: float) -> int:
	return maxi(2, jround(n / speed()))


## The zone covered while guarding: "high" | "low" | "all" | "none".
func guard_zone() -> String:
	var g: Dictionary = def.guard
	match g.mode:
		"alternate":
			return g.second if int(floor(clock / float(g.period))) % 2 else g.first
		"random":
			# a new guard each period, drawn from the seeded generator
			var idx := int(floor(clock / float(g.period)))
			if idx != random_guard_idx:
				random_guard_idx = idx
				random_guard = g.first if rng.next() < 0.5 else g.second
			return random_guard
		"adaptive":
			# covers the zone the player aimed at most in their last three punches
			var z: Array = (memory.lastZones as Array).slice(-3)
			if z.is_empty(): return g.first
			var high := z.count("high")
			return "high" if high * 2 >= z.size() else "low"
	return g.mode


## True while a vanishing move hides the first part of its wind-up.
func vanished() -> bool:
	return state == "telegraph" and move != null and move.get("vanish", 0) and f < dur * float(move.vanish)


## What a player punch meets this frame.
func vulnerability() -> Dictionary:
	match state:
		"guard": return {"guard": guard_zone()}
		"telegraph", "feint":
			if move.get("airborne", false): return {"guard": "immune"}  # in the air: out of reach
			if vanished(): return {"guard": "immune"}  # vanished: nothing to hit
			if move.get("armored", false): return {"guard": "none", "armor": true}  # takes the blow and keeps coming
			var w: float = float(move.get("counterWindow", 0))
			return {"guard": "none", "counter": true} if f < dur * w else {"guard": "all"}
		"active", "block", "cover": return {"guard": "all"}
		"recover": return {"guard": "none", "open": true}
		"taunt": return {"guard": "none", "open": true, "taunt": true}
		"parry": return {"guard": "all", "parry": true}
		# once the combo limit is reached he covers: no endless juggling
		"hit": return {"guard": "all" if hits_in_row >= def.react.maxCombo else "none"}
		"stunned": return {"guard": "none", "stunned": true}
	return {"guard": "immune"}


func update_phase() -> void:
	var ratio := health / float(def.health)
	var p := 0
	var phases: Array = def.phases
	for i in phases.size():
		var w: Dictionary = phases[i].get("when", {})
		if (w.has("healthBelow") and ratio < w.healthBelow) or (w.has("knockdownsAtLeast") and knockdowns >= w.knockdownsAtLeast):
			p = i
	phase = p


## Whether a pattern's "if" condition holds now.
func condition(c) -> bool:
	if c == null: return true
	var zones: Array = memory.lastZones
	var last = zones[zones.size() - 1] if zones.size() else null
	if c.has("playerGuarding") and memory.guardFrames < c.playerGuarding: return false
	if c.has("lastPunch") and last != c.lastPunch: return false
	return true


## Runs the next pattern step.
## Whether a move is special: unblockable, armored, red-cued or a combination.
static func is_special_move(mv: Dictionary) -> bool:
	return not mv.get("blockable", false) or mv.get("armored", false) or mv.get("cue", "") == "red" or mv.has("chain")


## Whether a pattern holds a special move or a trick.
func is_special(p: Dictionary) -> bool:
	for s in p.steps:
		if s.has("move"):
			if is_special_move(def.moves[s.move]): return true
		if s.has("predict") or s.has("mirror") or s.has("dark") or s.has("parry"): return true
	return false


## Runs the next pattern step. Every diff.specialEvery patterns at most, the pick is a special one,
## preferring a special the player has not seen yet this fight.
func next_step(events: Array) -> void:
	update_phase()
	if queue.is_empty():
		var usable: Array = []
		for p in def.phases[phase].patterns:
			if condition(p.get("if")): usable.append(p)
		var pool := usable
		if since_special >= int(diff.get("specialEvery", 3)) - 1:
			var special: Array = []
			var fresh: Array = []
			for p in usable:
				if not is_special(p): continue
				special.append(p)
				for s in p.steps:
					if s.has("move") and not thrown.has(s.move): fresh.append(p); break
			if not fresh.is_empty(): pool = fresh
			elif not special.is_empty(): pool = special
		var pick: Dictionary = rng.weighted(pool)
		since_special = 0 if is_special(pick) else since_special + 1
		queue = (pick.steps as Array).duplicate()
	var step: Dictionary = queue.pop_front()
	say = null; healing = 0.0
	if step.has("wait"):
		var j: int = int(def.phases[phase].get("jitter", 0))
		set_state("guard", frames(float(step.wait) + (rng.range_int(-j, j) if j else 0)))
	elif step.get("move"):
		start_move(step.move, events)
	elif step.get("feint"):
		move = def.moves[step.feint]
		set_state("feint", frames(float(step.at)))
		events.append({"type": "telegraph", "move": move.id, "cue": move.cue, "feint": true})
	elif step.get("mirror"):
		# throws back the player's last punch: high -> mirror.high, body -> mirror.low
		var zones: Array = memory.lastZones
		var last = zones[zones.size() - 1] if zones.size() else "high"
		start_move(step.mirror.high if last == "high" else step.mirror.low, events)
	elif step.get("predict"):
		# punishes the player's habit: the side they dodged to most in their last three dodges
		var d: Array = (memory.lastDodges as Array).slice(-3)
		var l := d.count("L")
		var fav: String
		if d.is_empty(): fav = "L" if rng.next() < 0.5 else "R"
		else: fav = "L" if l * 2 >= d.size() else "R"
		start_move(step.predict[fav], events)
		say = step.get("say", {}).get(fav) if step.get("say") is Dictionary else null
	elif step.get("parry"):
		# parry stance: a punch thrown into it is turned aside and answered at once
		move = null; parry_open = int(step.get("open", 40))
		set_state("parry", frames(float(step.parry))); say = step.get("say")
		events.append({"type": "parryStance"})
	elif step.get("dark"):
		# the lights go out: only the gloves stay visible
		dark = int(step.dark); dark_total = dark
		set_state("guard", frames(float(step.get("pause", 24)))); say = step.get("say")
		events.append({"type": "lightsOut"})
	elif step.get("taunt"):
		set_state("taunt", int(step.taunt)); say = step.get("say")
		healing = (float(def.health) * float(step.heal) / 100.0) / float(step.taunt) if step.get("heal") else 0.0
		events.append({"type": "taunt", "say": say, "heal": step.has("heal") and step.heal})


func start_move(id: String, events: Array) -> void:
	assert(def.moves.has(id), "Unknown move %s for %s" % [id, def.id])
	var m: Dictionary = def.moves[id]
	move = m; hits_in_row = 0; thrown[id] = true
	recover_frames = jround(float(m.recovery) * float(diff.recoveryMult))
	set_state("telegraph", frames(float(m.telegraph)))
	events.append({"type": "telegraph", "move": m.id, "cue": m.cue})


func cover(events: Array) -> void:
	queue = []
	set_state("cover", int(def.react.coverFrames))
	events.append({"type": "cover"})


## Advances one frame. Returns the move reaching its impact frame this frame, or null.
func tick(events: Array):
	f += 1; clock += 1
	if dark > 0:
		dark -= 1
		if dark == 0: events.append({"type": "lightsOn"})
	var impact = null
	match state:
		"guard":
			if f >= dur: next_step(events)
		"telegraph":
			if f >= dur:
				set_state("active", int(move.active)); impact = move
		"active":
			if f >= dur:
				# a chained move (boomerang) comes straight back
				if move.get("chain"):
					var keep = say
					start_move(move.chain, events); say = keep
				else:
					set_state("recover", recover_frames)
		"feint":
			if f >= dur:
				events.append({"type": "feint", "move": move.id}); set_state("guard", 14)
		"taunt":
			if healing: health = minf(float(def.health), health + healing)
			if f >= dur:
				hits_in_row = 0; healing = 0.0; set_state("guard", 8)
		"recover":
			if f >= dur:
				hits_in_row = 0; crashed = false; set_state("guard", 8)
		"parry":
			if f >= dur:
				say = null; set_state("recover", parry_open); events.append({"type": "parryEnd"})
		"hit":
			if f >= dur:
				if hits_in_row >= def.react.maxCombo: cover(events)
				else: set_state("guard", 10)
		"stunned":
			if f >= dur:
				hits_in_row = 0; set_state("guard", 10)
		"block":
			if f >= dur:
				if pending_riposte:
					pending_riposte = false; queue = []; start_move(def.react.riposte, events)
				else:
					set_state("guard", 6)
		"cover":
			if f >= dur:
				hits_in_row = 0; start_move(def.react.riposte, events)
		"getup":
			if f >= dur:
				set_state("guard", 30); events.append({"type": "ready"})
	return impact


## Reaction to a player punch. result: "blocked" | "hit" | "counter".
func on_punched(result: String, events: Array) -> void:
	var r: Dictionary = def.react
	if result == "blocked":
		if state == "guard":
			set_state("block", 10)
			pending_riposte = rng.next() < r.counterOnBlock
		return
	queue = []; say = null; crashed = false
	if state == "taunt" and healing:
		# interrupted while recovering strength: long opening
		healing = 0.0; hits_in_row = 1
		set_state("stunned", int(r.stunFrames)); events.append({"type": "healBroken"})
		return
	if result == "counter":
		hits_in_row = 1
		if move != null and move.get("stunOnCounter", false):
			set_state("stunned", int(r.stunFrames)); events.append({"type": "stunned"})
		else:
			set_state("hit", int(r.hitstun) + 6)
		return
	hits_in_row += 1
	if state == "stunned":
		if hits_in_row >= r.maxCombo + r.stunBonusHits: cover(events)
		return
	set_state("hit", int(r.hitstun))


## His weak spot was hit: dazed for a long flurry, or floored on the knockdownAt-th time.
## Returns true when he must go down now.
func exploit_weak_spot(ws: Dictionary, w: Dictionary, events: Array) -> bool:
	weak_hits += 1; queue = []; say = null; healing = 0.0; crashed = false
	var down: bool = weak_hits >= int(w.knockdownAt)
	events.append({"type": "weakSpot", "label": ws.label, "n": weak_hits, "of": int(w.knockdownAt), "down": down})
	if down:
		weak_hits = 0
		return true
	hits_in_row = 1 - int(w.extraHits)  # dazed: more hits land before he covers up
	set_state("stunned", int(w.dazeFrames))
	return false


## A punch met the parry stance: turned aside and answered at once.
func parried(events: Array) -> void:
	queue = []
	start_move(def.react.get("parryRiposte", def.react.riposte), events)
	say = def.get("lines", {}).get("parry")
	events.append({"type": "parried"})


## A Coup de grace cracked the armour of a wind-up: long opening.
func armor_break(events: Array) -> void:
	queue = []; say = null; hits_in_row = 1
	set_state("stunned", jround(float(def.react.stunFrames) * 1.5))
	events.append({"type": "armorBroken"})


func knock_down() -> void:
	crashed = false; dark = 0; knockdowns += 1; queue = []; move = null; say = null; set_state("down")


func get_up(health_ratio: float) -> void:
	health = float(def.health) * health_ratio; hits_in_row = 0
	set_state("getup", 50)
