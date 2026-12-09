class_name HitResolve
extends RefCounted
## The "hitboxes" of a frontal boxing game. Nothing here is spatial: an attack targets a lane,
## and the defender's state at the impact frame decides the outcome. Port of src/core/hit-resolve.js.


## Outcome of an opponent attack against the player's current defense.
## defense: "dodgeL" | "dodgeR" | "duck" | "block" | "" (none).
## Returns {result: "avoided"|"blocked"|"hit", mult}.
static func attack_on_player(move: Dictionary, defense: String) -> Dictionary:
	if defense != "" and defense != "block" and (move.avoid as Array).has(defense):
		return {"result": "avoided", "mult": 0.0}
	if defense == "block" and move.get("blockable", false):
		return {"result": "blocked", "mult": 0.0}
	if defense == "duck" and move.get("duckPunish", 0):
		return {"result": "hit", "mult": float(move.duckPunish)}
	return {"result": "hit", "mult": 1.0}


## Outcome of a player punch against the opponent's vulnerability.
## Returns {result: "whiff"|"blocked"|"hit"|"counter", mult}.
static func punch_on_opponent(punch: Dictionary, v: Dictionary) -> Dictionary:
	var g: String = v.guard
	if g == "immune":
		return {"result": "whiff", "mult": 0.0}
	var covered: bool = g == "all" or (g == "high" and punch.high) or (g == "low" and not punch.high)
	if covered:
		return {"result": "blocked", "mult": 0.0}
	if v.get("counter", false):
		return {"result": "counter", "mult": 1.0}
	if v.get("taunt", false):
		return {"result": "hit", "mult": 1.5}
	if v.get("stunned", false):
		return {"result": "hit", "mult": 1.25}
	return {"result": "hit", "mult": 1.0}
