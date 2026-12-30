class_name ArcadeSprite
extends RefCounted
## Original bitmap frames: the 60 Hz simulation chooses the action, never vice versa.
const CELL := 144
const IDS := ["player", "metronome", "toro", "imperia"]

static func frame(n: int, flip := false) -> Dictionary:
	return {"frame": n, "flip": flip}

static func texture_for(id: String) -> Texture2D:
	if id not in IDS or not RetroStyle.enabled: return null
	var p := "res://assets/sprites/%s.png" % id
	if not ResourceLoader.exists(p): return null
	return load(p) as Texture2D

static func _mirror(id: String, n: int, hand: String) -> bool:
	var native := "L" if id == "toro" or (id == "metronome" and n == 7) else "R"
	return hand != native

static func opponent_frame(o: OpponentAI, memo: Dictionary) -> Dictionary:
	var mv = o.move
	var anim: String = mv.get("anim", "jab") if mv != null else "jab"
	var hand: String = mv.get("hand", "L") if mv != null else "L"
	var t := float(o.f) / maxf(1.0, o.dur)
	var wind := 4 if anim == "hook" else (6 if anim in ["uppercut", "body", "charge", "dive", "overhead"] else 2)
	var strike := 5 if anim in ["hook", "body"] else (7 if anim in ["uppercut", "dive", "overhead"] else 3)
	var id: String = o.def.id
	match o.state:
		"telegraph", "feint":
			if t < 0.12: return frame(0)
			if mv != null and mv.has("thrown") and t >= 1.0 - float(mv.thrown.flight) / float(mv.telegraph):
				return frame(strike, _mirror(id, strike, hand))
			return frame(wind, _mirror(id, wind, hand))
		"active": return frame(strike, _mirror(id, strike, hand))
		"recover":
			if o.f < 2: return frame(strike, _mirror(id, strike, hand))
			return frame(11 if o.crashed else 10)
		"hit":
			return frame(10 if t > 0.72 else (8 if memo.get("hitHigh", true) else 9), float(memo.get("hitDir", 1.0)) < 0.0)
		"stunned", "down", "ko": return frame(11)
		"getup": return frame(9 if t < 0.4 else (1 if t < 0.75 else 0))
		"victory": return frame(7)
		"taunt": return frame(2 if o.f % 24 < 12 else 10)
		"parry", "block", "cover": return frame(0)
	var zone := o.guard_zone()
	return frame(1 if zone == "low" else (10 if zone == "none" else 0))

static func player_frame(p: Player, T: Dictionary, phase: String, memo: Dictionary) -> Dictionary:
	var f := p.f
	match p.state:
		"block": return frame(1)
		"dodge": return frame(7 if p.dodge_dir == "L" else 6)
		"duck": return frame(8)
		"slip": return frame(9, p.dodge_dir == "R")
		"hit", "recoil", "down", "ko": return frame(9, float(memo.get("pHitDir", 1.0)) > 0.0)
		"victory": return frame(11)
		"punch":
			var flip: bool = p.punch.hand == "L"
			var start: int = int(T.punch.startup)
			var active: int = int(T.punch.active)
			if f < start: return frame(0 if f == 0 else 10, flip)
			if f < start + active + 2: return frame(2 if p.punch.high else 5, flip)
			return frame(1 if f < start + active + 5 else 0)
		"super":
			var lv: Dictionary = T.super.levels[p.punch.level - 1]
			var start: int = int(lv.get("startup", T.super.startup))
			var sp: int = int(lv.get("spacing", T.super.spacing))
			var k := f - start
			if k < 0: return frame(10)
			var blow := mini(int(lv.hits) - 1, int(k / sp))
			var since := k - blow * sp
			if since < int(T.super.active) + 1: return frame(11, blow % 2 == 1)
			if blow < int(lv.hits) - 1: return frame(10, (blow + 1) % 2 == 1)
			return frame(0)
	return frame(8 if phase == "count" else 0)

## Preserve a customised player avatar instead of silently substituting fixed art.
static func default_champion(save: Dictionary, glove: Dictionary, item: Dictionary, rules: Array) -> bool:
	var base: Dictionary = GameData.champion().champ
	var current := GameData.champ_of(save)
	for key in ["skin", "hair", "hairStyle", "eyes", "shorts", "trim", "face", "hat"]:
		if current.get(key) != base.get(key): return false
	# Gear IDs and special cosmetic modifiers remain visually correct through the original rig.
	if String(glove.get("id", "")) != "classique": return false
	if glove.get("pattern", "") != "" or item.get("wire", false): return false
	if Color.html(String(glove.get("color", "#16b59a"))).h < 0.36 or Color.html(String(glove.get("color", "#16b59a"))).h > 0.59: return false
	return not rules.has("bighead") and not rules.has("biggloves")

static func glove_pos(f: int, side: float) -> Vector2:
	var points := [Vector2(0.22,0.33),Vector2(0.16,0.64),Vector2(0.29,0.34),Vector2(0.21,0.48),Vector2(0.35,0.42),Vector2(-0.16,0.45),Vector2(0.19,0.76),Vector2(0.29,0.18)]
	var p := Vector2(0.22,0.5) if f >= points.size() else points[f] as Vector2
	return Vector2(0.5 + side * p.x, p.y)
