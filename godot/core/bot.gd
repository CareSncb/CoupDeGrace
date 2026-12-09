class_name Bot
extends RefCounted
## A scripted player: reads the opponent's wind-up and answers it. Used by the parity test and by
## the fight scene's demo mode (--demo).

static func input(m: Match, i: int) -> Dictionary:
	var o := m.opp
	var inp := {}
	if m.phase == "count": return {"punchL": true} if i % 4 == 0 else {}
	if o.state == "telegraph" and o.move != null:
		var left: int = o.dur - o.f
		var lead := 4 if o.move.get("dodgeWindow", 0) else 6
		if left == lead:
			var d = null
			for a in o.move.avoid:
				if (a as String).begins_with("dodge"): d = a; break
			if (not o.move.get("blockable", false) or o.move.cue != "white") and (o.move.avoid as Array).size():
				if d == "dodgeL": inp["left"] = true
				elif d == "dodgeR": inp["right"] = true
				else: inp["duck"] = true
		inp["down"] = o.move.get("blockable", false) and (o.move.cue == "white" or (o.move.avoid as Array).is_empty()) and left < 12
	var open := ["recover", "taunt", "stunned", "hit"].has(o.state)
	if open and i % 7 == 0:
		inp["punchL"] = true; inp["up"] = (i / 7) % 2 == 0
	if m.player.charges() >= 1 and (o.state == "stunned" or (o.move != null and o.move.get("armored", false) and o.state == "telegraph")): inp["super"] = true
	return inp
