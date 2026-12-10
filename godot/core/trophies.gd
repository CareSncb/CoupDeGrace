class_name Trophies
extends RefCounted
## Trophies (res://data/trophies.json, from src/data/trophies.js): records each fight in the saved
## career, then unlocks what the career and the fight now satisfy. Meta-game only: never read by
## the fight logic.

## Stats of one fight, filled by fight.gd from the events (see src/data/trophies.js for the list).
static func new_fight_stats() -> Dictionary:
	return {"hitsTaken": 0, "counters": 0, "perfectDodges": 0, "maxCombo": 0, "weakSpots": 0, "supers": 0, "superKO": 0,
		"fireHits": 0, "litUp": 0, "recovered": 0, "knockedDown": 0, "seconds": 0, "round": 1, "gags": 0, "gagIds": [], "spins": 0, "oneCountKO": 0, "oppDowns": 0, "hard": 0, "mirror": 0,
		"expert": 0, "armFreed": 0, "frostHits": 0, "shocks": 0, "oppSlips": 0, "finish": ""}


static func all() -> Array:
	return GameData.load_json("res://data/trophies.json")


## Adds a finished fight to the career and returns the trophies it unlocked (dictionaries).
## won: the player won; method: the result method ("KO", "KO technique", "Décision"...).
static var last_coins := 0  # the coins the last recorded fight paid


static func record_fight(opp: String, won: bool, method: String, fs: Dictionary) -> Array:
	var save := GameData.load_save()
	last_coins = GameData.fight_coins({"won": won, "ko": method == "KO", "perfect": won and int(fs.hitsTaken) == 0,
		"knockdowns": int(fs.get("oppDowns", 0)), "firstWin": won and not (save.beaten as Dictionary).has(opp)})
	save["coins"] = int(save.get("coins", 0)) + last_coins
	if won:
		save.wins = int(save.wins) + 1
		save.beaten[opp] = int(save.beaten.get(opp, 0)) + 1
		# the album: a gold card for a win in Difficile, in the mirror, or taking 3 hits at most
		if int(fs.get("hard", 0)) > 0 or int(fs.get("mirror", 0)) > 0 or int(fs.hitsTaken) <= 3:
			if not save.has("gold"): save["gold"] = {}
			save.gold[opp] = true
	for k in fs:
		if fs[k] is int or fs[k] is float:
			save.totals[k] = float(save.totals.get(k, 0)) + float(fs[k])
	# the KO finishes seen (trophy finisseur)
	if String(fs.get("finish", "")) != "" and not (save.finishes as Array).has(String(fs.finish)): save.finishes.append(String(fs.finish))
	for g in fs.gagIds:
		if not (save.gagsSeen as Array).has(g): save.gagsSeen.append(g)
	var got := unlock(save, fs, won, method)
	GameData.write_save(save)
	return got


## Story progress changed: checks the story trophies. Returns what was unlocked.
static func check_story() -> Array:
	var save := GameData.load_save()
	var got := unlock(save, {}, false, "")
	if not got.is_empty(): GameData.write_save(save)
	return got


## Unlocks into save every trophy now satisfied; fs is the fight just played ({} for none).
static func unlock(save: Dictionary, fs: Dictionary, won: bool, method: String) -> Array:
	var got: Array = []
	for t in all():
		if (save.trophies as Array).has(t.id): continue
		if _met(t, save, fs, won, method):
			save.trophies.append(t.id)
			got.append(t)
	return got


static func _met(t: Dictionary, save: Dictionary, fs: Dictionary, won: bool, method: String) -> bool:
	match String(t.kind):
		"beat": return save.beaten.has(t.opp)
		"beatAll":
			for c in GameData.circuits():
				if t.circuit != "*" and c.id != t.circuit: continue
				for id in c.opponents:
					if not save.beaten.has(id): return false
			return true
		"story": return int(save.story) >= int(t.n)
		"wins": return int(save.wins) >= int(t.n)
		"total": return float(save.totals.get(t.stat, 0)) >= float(t.min)
		"distinctGags": return (save.gagsSeen as Array).size() >= int(t.min)
		"gear":
			var n := 0
			for g in GameData.gear()[t.what]:
				if g.has("unlock") and GameData.gear_unlocked(g, save): n += 1
			return n >= int(t.min)
		"fight":
			if fs.is_empty() or (t.get("win", false) and not won): return false
			return float(fs.get(t.stat, 0)) >= float(t.min)
		"record":
			var v = save.get(String(t.key), 0)
			return (float(v.size()) if (v is Dictionary or v is Array) else float(v)) >= float(t.min)
		"fightMax":
			if fs.is_empty() or not won: return false
			if t.has("method") and not method.begins_with(String(t.method)): return false
			return float(fs.get(t.stat, 0)) <= float(t.max)
	return false
