class_name DuelAnim
extends RefCounted
## The other boxer of an online duel, seen from the front: a Player (core/player.gd) drawn with the
## opponents' gestures (BoxAnimator.STRIKES), so a friend's punch winds up and reads like a CPU
## opponent's. Same result format as BoxAnimator.opponent_target.


## Target pose of the friend facing us. memo: what the renderer saw (last hit taken).
static func front_target(p: Player, T: Dictionary, time: float, phase: String, memo: Dictionary) -> Dictionary:
	var A := BoxAnimator
	var g := A._guard_front("high")
	var P: Dictionary = g
	var id := p.state
	var blend := 0.09
	var mood := "confident"
	var glow = null
	var f := p.f
	var hr := p.health / float(T.player.health)
	match p.state:
		"idle":
			P = g.duplicate()
			A._alive(P, time, 1.0, {})
			mood = "tired" if hr < 0.3 else "focus"
			blend = 0.14
		"block":
			P = A.with(g, {"gLx": 30.0, "gLy": -250.0, "gRx": -30.0, "gRy": -250.0, "gLz": 1.15, "gRz": 1.15, "crouch": 14.0, "headY": 10.0})
			mood = "focus"
			blend = 0.04
		"punch", "super":
			var sup := p.state == "super"
			var SL: Dictionary = T.super.levels[int(p.punch.level) - 1] if sup else {}
			var su: int = int(SL.get("startup", T.super.startup)) if sup else int(T.punch.startup)
			var hand: String = p.punch.hand
			var anim := "jab" if p.punch.high else "body"
			var local_f := f
			var blow := 0
			if sup:
				var sp: int = int(SL.get("spacing", T.super.spacing))
				var k := f - su
				if k >= 0:
					blow = mini(int(SL.hits) - 1, int(k / sp))
					local_f = su + (k - blow * sp)
					hand = "R" if blow % 2 == 0 else "L"
				anim = _super_anim(String(SL.id), blow, int(SL.hits))
			var side := 1.0 if hand == "L" else -1.0
			var F: Dictionary = A.STRIKES[anim]
			id = "%s:%s:%s:%d" % [p.state, anim, hand, blow]
			var ac := int(T.super.active if sup else T.punch.active)
			if local_f < su:
				# the wind-up: settle, cock, a held beat, then the blow lands on the impact frame
				var u := float(local_f) / float(su)
				P = A.sample([{"u": 0.15, "p": A.resolve(F.settle, side, hand), "e": "inout"},
					{"u": 0.7, "p": A.resolve(F.cock, side, hand), "e": "out3"},
					{"u": 0.88, "p": A.resolve(A.with(F.cock, {"sh": float(F.cock.get("sh", 0.0)) + 4.0}), side, hand), "e": "inout"},
					{"u": 1.0, "p": A.resolve(F.contact, side, hand), "e": "in"}], u, g)
				glow = {"side": side, "color": Color("#ff3b30") if sup else Color.WHITE, "amount": u}
				mood = "angry"
			elif local_f < su + ac:
				P = A.sample([{"u": 1.0, "p": A.resolve(F.follow, side, hand), "e": "out"}], float(local_f - su) / maxf(1.0, ac), A.with(g, A.resolve(F.contact, side, hand)))
				mood = "angry"
			else:
				var rest := maxf(1.0, float(p.dur - su - ac)) if not sup else 20.0
				var u2 := clampf(float(local_f - su - ac) / rest, 0.0, 1.0)
				P = A.sample([{"u": 0.3, "p": A.resolve(F.sag, side, hand), "e": "out"}, {"u": 1.0, "p": g, "e": "back"}], u2, A.with(g, A.resolve(F.follow, side, hand)))
			blend = 0.02
		"dodge":
			# his left is our right
			var sd := 1.0 if p.dodge_dir == "L" else -1.0
			P = A.lerp_pose(g, A.with(g, {"x": sd * 210.0, "lean": sd * 0.26, "headX": sd * 30.0, "hip": sd * 16.0, "crouch": 18.0}), A.defense_envelope(f, p.dur, int(T.dodge.invulnFrom), int(T.dodge.invulnTo)))
			mood = "focus"
			blend = 0.02
		"duck":
			P = A.lerp_pose(g, A.with(g, {"crouch": 90.0, "y": 70.0, "squash": 0.9, "headY": 20.0, "gLy": -150.0, "gRy": -150.0}), A.defense_envelope(f, p.dur, int(T.duck.invulnFrom), int(T.duck.invulnTo)))
			mood = "focus"
			blend = 0.02
		"recoil":
			# his punch bounced off the guard: thrown off balance, wide open
			var u := float(f) / maxf(1.0, float(p.dur))
			P = A.sample([{"u": 0.15, "p": {"gLx": 140.0, "gLy": -150.0, "gRx": -140.0, "gRy": -150.0, "lean": -0.1, "y": -10.0, "headRot": 0.1}, "e": "snap"},
				{"u": 1.0, "p": g, "e": "inout"}], u, g)
			mood = "pain"
			blend = 0.02
		"hit":
			id = "hit:" + str(memo.get("hitN", 0))
			var dir: float = memo.get("hitDir", 1.0)
			var big: float = 1.5 if memo.get("hitBig", false) else 1.0
			var snap: Dictionary
			if memo.get("hitHigh", true):
				snap = {"headRot": dir * 0.55 * big, "headX": dir * 52.0 * big, "headY": -16.0 * big, "lean": dir * 0.16 * big, "x": dir * 34.0 * big,
					"twist": dir * 0.35 * big, "y": -14.0 * big, "hip": -dir * 12.0,
					"gLx": 150.0 + dir * 30.0 * big, "gLy": -250.0 - 40.0 * big, "gRx": -150.0 + dir * 30.0 * big, "gRy": -230.0 - 30.0 * big, "jaw": 1.0}
			else:
				snap = {"crouch": 62.0 * big, "squash": 0.88, "headY": 34.0 * big, "y": 22.0, "lean": dir * 0.05, "x": dir * 14.0,
					"gLx": 40.0, "gLy": -60.0, "gRx": -40.0, "gRy": -60.0, "jaw": 1.0}
			var u := float(f) / maxf(1.0, float(p.dur))
			if p.dur > int(T.hitstun) + 4:
				# a long daze (broken guard, a super's stun): wobbling on his feet
				P = A.with(A._guard_front("low"), {"lean": sin(time * 2.6) * 0.12, "headRot": sin(time * 2.6 + 0.6) * 0.2, "x": sin(time * 2.6) * 18.0, "crouch": 30.0, "headY": 12.0})
				mood = "dizzy"
			else:
				P = A.sample([{"u": 0.0, "p": snap, "e": "snap"}, {"u": 0.55, "p": {}, "e": "hold"}, {"u": 1.0, "p": A.with(g, {"crouch": 14.0}), "e": "back"}], u, g)
				mood = "pain"
			blend = 0.02
		"down", "ko":
			var u := 1.0 if p.state == "ko" else clampf(float(f) / 26.0, 0.0, 1.0)
			P = A.sample([
				{"u": 0.22, "p": {"y": -16.0, "lean": -0.18, "headRot": -0.34, "headY": -10.0, "gLx": 150.0, "gLy": -270.0, "gRx": -140.0, "gRy": -250.0, "gLz": 0.9, "gRz": 0.9}, "e": "out"},
				{"u": 0.55, "p": {"y": 60.0, "crouch": 50.0, "squash": 0.8, "lean": -0.24, "gLy": -170.0, "gRy": -160.0}, "e": "in"},
				{"u": 1.0, "p": {"y": 150.0, "squash": 0.58, "lean": -0.32, "headRot": -0.4, "headY": 16.0, "crouch": 30.0, "gLx": 150.0, "gLy": -60.0, "gRx": -140.0, "gRy": -80.0}, "e": "back"},
			], u, g)
			mood = "defeated" if p.state == "ko" or u > 0.6 else "down"
			blend = 0.03
		"victory":
			P = A.with(g, {"gLx": 84.0, "gLy": -400.0 + sin(time * 8.0) * 10.0, "gRx": -84.0, "gRy": -400.0 + cos(time * 8.0) * 10.0, "gLz": 0.9, "gRz": 0.9})
			P.y = -absf(sin(time * 6.0)) * 12.0
			mood = "victory"
	if phase == "count" and p.state != "down" and p.state != "ko":
		# the other boxer is on the floor: steps aside, guard lowered
		P = A.with(P, {"x": 300.0, "y": float(P.get("y", 0.0)) + 20.0, "gLy": -200.0, "gRy": -200.0})
	return {"id": id, "pose": P, "blend": blend, "mood": mood, "face": {"look": 0.0, "damage": 1.0 - hr}, "glow": glow, "alpha": 1.0, "arcade": A.arcade_frame(p.state, p.f, p.state in ["punch", "super", "dodge", "duck", "block", "hit", "recoil"])}


## The opponents' strike drawn for blow i of a super, by super id.
static func _super_anim(id: String, blow: int, hits: int) -> String:
	match id:
		"tornade": return "hook"
		"marteau": return "overhead"
		"comete": return "hook" if blow == 0 else "uppercut"
		"eternelle": return "uppercut" if blow == hits - 1 else ("jab" if blow % 2 == 0 else "hook")
		"toupie": return "hook"
		"volcan": return "uppercut"
		"tonnerre": return "overhead" if blow == hits - 1 else ("hook" if blow % 2 else "jab")
		"blizzard": return "overhead" if blow == hits - 1 else ("hook" if blow % 2 else "jab")
		"eclair": return "body" if blow % 2 else "jab"
		"boomerang": return "hook"
		"meteore": return "overhead"
		"phare": return "charge"
	return "uppercut" if blow == 0 else ("hook" if blow % 2 else "jab")
