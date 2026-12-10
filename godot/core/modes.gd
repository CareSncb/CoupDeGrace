class_name Modes
extends RefCounted
## Crazy rules, LA TOURNÉE and DÉFI DU JOUR: mirrors src/data/modes.js (same seeds, same draws).
## Data: data/modes.json. A tour is a Dictionary kept in the save under "tour".


static func data() -> Dictionary: return GameData.load_json("res://data/modes.json")


static func rule(id: String) -> Dictionary:
	for r in data().rules:
		if String(r.id) == id: return r
	return {}


static func card(id: String) -> Dictionary:
	for c in data().cards:
		if String(c.id) == id: return c
	return {}


## Applies a mods object to copies of a tuning and a difficulty; returns [tuning, difficulty].
static func apply_mods(T: Dictionary, D: Dictionary, m: Dictionary) -> Array:
	var t := T.duplicate(true)
	var d := D.duplicate(true)
	for k in ["playerDamage", "oppSpeed", "oppDamage", "recoveryMult"]:
		if m.has(k): d[k] = float(d[k]) * float(m[k])
	if m.has("meterMult"):
		for k in ["onHit", "onCounter", "onDodge", "onPerfectDodge"]: t.meter[k] = float(t.meter[k]) * float(m.meterMult)
	if m.has("punchRecovery"): t.punch.recovery = maxf(2.0, float(t.punch.recovery) + float(m.punchRecovery))
	if m.has("perfectWithin"): t.dodge.perfectWithin = float(t.dodge.perfectWithin) + float(m.perfectWithin)
	if m.has("dodgeInvuln"):
		t.dodge.invulnTo = float(t.dodge.invulnTo) + float(m.dodgeInvuln)
		t.dodge.total = float(t.dodge.total) + float(m.dodgeInvuln)
	if m.has("oneCountKO"): t.oneCountKO.base = float(t.oneCountKO.base) + float(m.oneCountKO)
	if m.has("playerHealth"): t.player.health = float(t.player.health) + float(m.playerHealth)
	if m.has("meterStart"): t["meterStart"] = minf(1.0, float(t.get("meterStart", 0.0)) + float(m.meterStart))
	if m.get("soap", 0): t["soapOn"] = true
	return [t, d]


## FNV-1a hash of a string.
static func hash_str(s: String) -> int:
	var h := 0x811c9dc5
	for b in s.to_utf8_buffer():
		h ^= b
		h = Rng.imul(h, 0x01000193)
	return h & Rng.MASK


## Today, as "2026-12-10".
static func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]


static func all_tour_opps() -> Array:
	var out: Array = []
	for t in data().tour.tiers: out.append_array(t)
	return out


## The challenge of a day: {day, opp, rules, seed}.
static func daily_for(day: String) -> Dictionary:
	var r := Rng.new(hash_str(day))
	var all := all_tour_opps()
	var opp: String = all[r.range_int(0, all.size() - 1)]
	var ids: Array = (data().rules as Array).map(func(x): return String(x.id))
	var rules: Array = []
	while rules.size() < int(data().daily.rules):
		var id: String = ids[r.range_int(0, ids.size() - 1)]
		if not rules.has(id): rules.append(id)
	return {"day": day, "opp": opp, "rules": rules, "seed": r.range_int(1, 99999)}


static func new_tour(seed_value: int) -> Dictionary:
	return {"seed": seed_value, "n": 0, "lives": int(data().tour.lives), "cards": [], "rules": [], "next": "", "offer": [], "coins": 0, "coinMult": 1.0, "over": false, "last": "", "forceRule": false}


static func tier_of(n: int) -> int:
	return mini((data().tour.tiers as Array).size() - 1, (n - 1) / 3)


static func plan_next(tour: Dictionary) -> Dictionary:
	var T: Dictionary = data().tour
	var n := int(tour.n) + 1
	var r := Rng.new(int(tour.seed) * 31 + n * 977)
	var pool: Array = (T.tiers[tier_of(n)] as Array).filter(func(id): return id != tour.get("last", ""))
	var out := tour.duplicate(true)
	out.next = pool[r.range_int(0, pool.size() - 1)]
	var rules: Array = (tour.rules as Array).duplicate()
	var want := 1 if n % int(T.bossEvery) == 0 else (1 if n >= int(T.ruleFrom) and r.next() < float(T.ruleChance) else 0)
	if rules.size() < want or (tour.get("forceRule", false) and rules.is_empty()):
		var free: Array = (data().rules as Array).filter(func(x): return not rules.has(x.id))
		rules.append(String(free[r.range_int(0, free.size() - 1)].id))
	out.rules = rules
	out.forceRule = false
	return out


static func draw_cards(tour: Dictionary) -> Array:
	var r := Rng.new(int(tour.seed) * 17 + int(tour.n) * 131)
	var pool: Array = []
	for c in data().cards:
		var cc: Dictionary = (c as Dictionary).duplicate()
		cc["w"] = float(c.get("w", 1))
		pool.append(cc)
	var out: Array = []
	while out.size() < 3:
		var c := r.weighted(pool.filter(func(x): return not out.has(x.id)))
		out.append(String(c.id))
	return out


static func take_card(tour: Dictionary, id: String) -> Dictionary:
	var c := card(id)
	var t := tour.duplicate(true)
	t.offer = []
	if c.has("life"): t.lives = int(t.lives) + int(c.life)
	if c.has("coins"): t.coins = int(t.coins) + int(c.coins)
	if c.get("rule", false): t.forceRule = true
	if c.has("coinMult"): t.coinMult = float(t.coinMult) + float(c.coinMult)
	if not c.get("once", false): (t.cards as Array).append(id)
	return t


static func tour_result(tour: Dictionary, won: bool) -> Dictionary:
	var t := tour.duplicate(true)
	t.rules = []
	if won:
		t.n = int(t.n) + 1
		t.last = t.next
		t.offer = draw_cards(t)
	else:
		t.lives = int(t.lives) - 1
		t.over = int(t.lives) <= 0
	return t


static func tour_mods(tour: Dictionary) -> Array:
	var out: Array = []
	for id in tour.cards: out.append(card(String(id)).get("mods", {}))
	for id in tour.rules: out.append(rule(String(id)).get("mods", {}))
	var T: Dictionary = data().tour
	var past := int(tour.n) + 1 - (T.tiers as Array).size() * 3
	if past > 0: out.append({"oppSpeed": 1.0 + float(T.endlessSpeed) * past, "oppDamage": 1.0 + float(T.endlessDamage) * past})
	return out


# ---------------------------------------------------------------- SURVIE (mirrors modes.js)

static func new_survival(seed_value: int) -> Dictionary:
	return {"seed": seed_value, "n": 0, "hp": 1.0, "next": "", "last": "", "over": false}


static func survival_next(s: Dictionary) -> Dictionary:
	var r := Rng.new(int(s.seed) * 53 + (int(s.n) + 1) * 7919)
	var pool: Array = all_tour_opps().filter(func(id): return id != s.get("last", ""))
	var out := s.duplicate(true)
	out.next = pool[r.range_int(0, pool.size() - 1)]
	return out


static func survival_mods(s: Dictionary) -> Array:
	var S: Dictionary = data().survival
	return [{"oppSpeed": 1.0 + float(S.speedStep) * int(s.n), "oppDamage": 1.0 + float(S.damageStep) * int(s.n)}]


static func survival_result(s: Dictionary, won: bool, hp_left: float) -> Dictionary:
	var out := s.duplicate(true)
	if not won:
		out.over = true
		return out
	out.n = int(s.n) + 1
	out.last = s.next
	out.next = ""
	out.hp = minf(1.0, maxf(0.1, hp_left) + float(data().survival.heal))
	return out


# ---------------------------------------------------------------- MODE MIROIR

## Every boxer left-handed: hands, dodges and predictions swapped (a copy).
static func mirror_def(def: Dictionary) -> Dictionary:
	var d := def.duplicate(true)
	var flip := {"L": "R", "R": "L", "dodgeL": "dodgeR", "dodgeR": "dodgeL"}
	for k in d.moves:
		var mv: Dictionary = d.moves[k]
		if mv.has("hand"): mv.hand = flip.get(String(mv.hand), mv.hand)
		if mv.has("avoid"): mv.avoid = (mv.avoid as Array).map(func(a): return flip.get(String(a), a))
	for ph in d.phases:
		for p in ph.patterns:
			for st in p.steps:
				if st.has("predict"): st.predict = {"L": st.predict.R, "R": st.predict.L}
				if st.has("say") and st.say is Dictionary: st.say = {"L": st.say.get("R", ""), "R": st.say.get("L", "")}
	d["mirrored"] = true
	return d


# ---------------------------------------------------------------- PUNCHING-BALL, ads

static func pad_life(n: int) -> float:
	var M: Dictionary = data().minigame
	return maxf(float(M.life[1]), float(M.life[0]) - float(M.speedUp) * n)


static func pad_points(n: int) -> int:
	var P: Array = data().minigame.points
	return int(P[mini(P.size() - 1, n / 5)])


static func mini_coins(score: int, coin_div := -1) -> int:
	var M: Dictionary = data().minigame
	return mini(int(M.coinMax), score / (int(M.coinDiv) if coin_div <= 0 else coin_div))


## The gym's mini-game `id` (data/modes.json "minigames").
static func minigame(id: String) -> Dictionary:
	for m in data().minigames:
		if String(m.id) == id: return m
	return data().minigames[0]


# ---------------------------------------------------------------- ESQUIVE-TOMATES, RELÈVE-TOI !

## What dodges a throw: from the left you go right, from the right you go left, straight you duck.
static func dodge_need(from: String) -> String:
	return String({"L": "right", "R": "left", "C": "down"}[from])


static func dodge_flight(n: int) -> float:
	var D: Dictionary = data().dodge
	return maxf(float(D.flight[1]), float(D.flight[0]) - float(D.speedUp) * n)


## Round r of RELÈVE-TOI !: seconds per count, bar per tap (%), drain per second (%).
static func getup_level(r: int) -> Dictionary:
	var G: Dictionary = data().getup
	var k := minf(1.0, float(r) / float(int(G.rounds) - 1))
	var lerp_of := func(ab: Array) -> float: return float(ab[0]) + (float(ab[1]) - float(ab[0])) * k
	return {"count": lerp_of.call(G.count), "perTap": lerp_of.call(G.perTap), "drain": lerp_of.call(G.drain)}


static func ad_for(seed_value: int, round_n: int) -> Dictionary:
	var A: Array = data().ads
	return A[(seed_value * 3 + round_n * 5) % A.size()]
