class_name Finish
extends RefCounted
## The KO finishes: how an opponent floored by a Coup de grâce goes down, over match.spinFrames.
## Each super has its own (tuning.super.levels[].finish, carried by the knockdown event):
##  - spin     the spinning top: speeds up, arms flung out by the spin, head lagging behind,
##             the body stretched by the speed, then he loses his balance, wobbles and drops
##  - ice      frozen solid mid-recoil, slides away on the ice and back, the block cracks, shatters
##  - zap      electrocuted, rigid and flickering, then topples stiff like a plank, smoking
##  - launch   sent flying: cartwheels off the top of the screen, a twinkle, crashes back down
##  - flatten  hammered into a pancake, springs back up like an accordion, wobbles and drops
##  - wall     blasted into the back ropes, which stretch and fire him back, he faceplants
##  - blast    (a lit punch of fire) an explosion: blown up and back, lands charred and smoking,
##             blinks, coughs a smoke ring, and keels over
## body() gives the body pose (front view keys of BoxAnimator); place() moves, turns and squashes
## the whole drawing (screen keys sx, sy, scale, flipX, rot, sqX, sqY). Pure functions of the
## frame, so a capture at any frame shows the same thing.

const KINDS := ["spin", "ice", "zap", "launch", "flatten", "wall", "blast"]
const SPIN_TURNS := 4.5


## How fast the top spins at u (0..1 of the finish): 0 at the start, 1 at the peak, 0 again.
static func spin_speed(u: float) -> float:
	var v := clampf(u / 0.88, 0.0, 1.0)
	return 0.5 * (1.0 - cos(TAU * v))


## The top's angle at u: the integral of spin_speed, SPIN_TURNS turns in all.
static func spin_angle(u: float) -> float:
	var v := clampf(u / 0.88, 0.0, 1.0)
	return SPIN_TURNS * TAU * (v - sin(TAU * v) / TAU)


static func _eo(t: float) -> float: return 1.0 - (1.0 - t) * (1.0 - t)
static func _ei(t: float) -> float: return t * t


## Where the finish ends: the pose the ordinary fall (BoxAnimator "down") then settles from.
const LIE := {"y": 120.0, "squash": 0.62, "lean": -0.28, "headRot": -0.4, "headY": 16.0, "crouch": 30.0, "gLx": 160.0, "gLy": -60.0, "gRx": -150.0, "gRy": -70.0, "jaw": 1.0}


## The body pose of a finish at frame f of sf. guard: the boxer's own guard (his style).
## Returns {pose, mood, face, blend}.
static func body(kind: String, f: float, sf: float, time: float, guard: Dictionary) -> Dictionary:
	var u := clampf(f / maxf(1.0, sf), 0.0, 1.0)
	var P: Dictionary
	var mood := "dizzy"
	var face := {"look": 0.0, "damage": 1.0}
	var blend := 0.06
	match kind:
		"ice":
			if u < 0.82:
				# frozen mid-recoil, not a hair moves (a faint shiver)
				P = BoxAnimator.with(guard, {"lean": -0.1, "headRot": -0.25, "headY": -12.0, "gLx": 170.0, "gLy": -330.0, "gRx": -160.0, "gRy": -150.0, "gLz": 0.9, "gRz": 1.1, "crouch": 4.0, "jaw": 1.0})
				P.x = sin(time * 80.0) * 2.0
				mood = "panic"
				blend = 0.02 if u > 0.06 else 0.05
			else:
				P = BoxAnimator.with(guard, LIE)
				P.lean = sin(time * 8.0) * 0.1
				mood = "dizzy"
				face["stars"] = true
		"zap":
			if u < 0.62:
				# every hair on end, arms rigid, rattling
				P = BoxAnimator.with(guard, {"gLx": 230.0, "gLy": -420.0, "gRx": -230.0, "gRy": -420.0, "gLz": 1.0, "gRz": 1.0, "crouch": -20.0, "jaw": 1.0})
				P.headRot = sin(time * 90.0) * 0.15
				P.lean = sin(time * 70.0) * 0.06
				P.y = -absf(sin(time * 40.0)) * 18.0
				P.gLx += sin(time * 110.0) * 14.0
				P.gRx += cos(time * 95.0) * 14.0
				mood = "shout"
				blend = 0.02
			else:
				P = BoxAnimator.with(guard, {"gLx": 120.0, "gLy": -300.0, "gRx": -120.0, "gRy": -300.0, "crouch": 0.0, "jaw": 1.0, "headY": -6.0})
				mood = "defeated"
				blend = 0.04
		"launch":
			if u < 0.12:
				P = BoxAnimator.with(guard, {"headY": -40.0, "jaw": 1.0, "lean": -0.05, "gLx": 130.0, "gLy": -120.0, "gRx": -130.0, "gRy": -120.0, "y": -30.0, "crouch": -30.0})
				mood = "pain"
			elif u < 0.8:
				var w := time * 14.0
				P = BoxAnimator.with(guard, {"gLx": 170.0 * cos(w), "gLy": -300.0 + 120.0 * sin(w), "gRx": -170.0 * cos(w + 1.0), "gRy": -300.0 + 120.0 * sin(w + 1.0), "crouch": -20.0, "jaw": 1.0, "kick": 0.2 + 0.15 * sin(w * 1.3)})
				mood = "panic"
			else:
				P = BoxAnimator.with(guard, LIE)
				mood = "defeated"
				face["stars"] = true
		"flatten":
			if u < 0.55:
				P = BoxAnimator.with(guard, {"headY": 40.0, "crouch": 60.0, "gLx": 240.0, "gLy": -40.0, "gRx": -240.0, "gRy": -40.0, "jaw": 1.0})
				mood = "defeated"
			elif u < 0.82:
				var w2 := time * 16.0
				P = BoxAnimator.with(guard, {"gLx": 190.0, "gLy": -260.0 + 80.0 * sin(w2), "gRx": -190.0, "gRy": -260.0 + 80.0 * cos(w2), "jaw": 1.0, "crouch": 10.0})
				P.headRot = sin(time * 9.0) * 0.3
				mood = "dizzy"
				face["stars"] = true
			else:
				P = BoxAnimator.with(guard, LIE)
				mood = "defeated"
		"blast":
			if u < 0.5:
				var w4 := time * 15.0
				P = BoxAnimator.with(guard, {"gLx": 200.0, "gLy": -360.0 + 60.0 * sin(w4), "gRx": -200.0, "gRy": -360.0 + 60.0 * cos(w4), "lean": -0.12, "jaw": 1.0, "kick": 0.25, "crouch": -16.0})
				mood = "panic"
			elif u < 0.8:
				# charred, standing, arms hanging, blinking
				P = BoxAnimator.with(guard, {"gLx": 110.0, "gLy": -90.0, "gRx": -110.0, "gRy": -90.0, "gLz": 0.95, "gRz": 0.95, "crouch": 8.0, "jaw": 0.6, "headY": 6.0})
				P.lean = sin(time * 3.0) * 0.04
				mood = "dizzy"
			else:
				P = BoxAnimator.with(guard, BoxAnimator.with(LIE, {"lean": 0.24}))
				mood = "defeated"
		"wall":
			if u < 0.35:
				P = BoxAnimator.with(guard, {"lean": -0.2, "headRot": -0.35, "headY": -14.0, "gLx": 200.0, "gLy": -150.0, "gRx": -200.0, "gRy": -150.0, "gLz": 1.3, "gRz": 1.3, "crouch": -10.0, "jaw": 1.0})
				mood = "pain"
			elif u < 0.45:
				P = BoxAnimator.with(guard, {"squash": 0.88, "gLx": 250.0, "gLy": -400.0, "gRx": -250.0, "gRy": -400.0, "gLz": 0.8, "gRz": 0.8, "jaw": 1.0, "headY": 10.0})
				mood = "down"
				blend = 0.03
			elif u < 0.84:
				var w3 := time * 13.0
				P = BoxAnimator.with(guard, {"lean": 0.18 + sin(time * 7.0) * 0.08, "gLx": 150.0 + 60.0 * cos(w3), "gLy": -240.0 + 90.0 * sin(w3), "gRx": -150.0 - 60.0 * cos(w3 + 1.5), "gRy": -240.0 + 90.0 * sin(w3 + 1.5), "crouch": 24.0, "jaw": 1.0})
				P.headRot = sin(time * 8.0) * 0.25
				mood = "dizzy"
				face["stars"] = true
			else:
				P = BoxAnimator.with(guard, BoxAnimator.with(LIE, {"lean": 0.3, "headY": 30.0}))
				mood = "defeated"
		_:
			# the spinning top
			var sp := spin_speed(u)
			var ang := spin_angle(u)
			var reach := 120.0 + 130.0 * sp
			var wob := clampf((u - 0.7) / 0.2, 0.0, 1.0)
			P = BoxAnimator.with(guard, {
				# the spin flings the arms out; they swing up and down as the body turns
				"gLx": reach, "gLy": -250.0 + 70.0 * sin(ang * 2.0) - 60.0 * sp, "gRx": -reach, "gRy": -250.0 - 70.0 * sin(ang * 2.0) - 60.0 * sp,
				"gLz": 1.0 + 0.35 * cos(ang), "gRz": 1.0 - 0.35 * cos(ang),
				# the head lags behind the body and lolls
				"headRot": -0.4 * sp * sin(ang) + sin(time * 5.0) * 0.2 * wob, "headX": -30.0 * sp * sin(ang),
				"jaw": 1.0, "crouch": 14.0 + 30.0 * wob, "twist": 0.3 * sp * sin(ang),
				# hopping on the toes at full speed, staggering at the end
				"y": -absf(sin(time * 12.0)) * 22.0 * sp, "lean": sin(time * 6.0) * 0.28 * wob})
			mood = "dizzy"
			face["stars"] = true
			blend = 0.08
			if u > 0.92:
				P = BoxAnimator.with(guard, LIE)
				mood = "defeated"
				blend = 0.05
	return {"pose": P, "mood": mood, "face": face, "blend": blend}


## Moves the drawing of a finishing opponent. po: the pose being drawn (sx, sy, scale already set
## to his place); origin: his place; f of sf frames.
static func place(kind: String, f: float, sf: float, time: float, po: Dictionary, origin: Vector2, sc: float) -> void:
	var u := clampf(f / maxf(1.0, sf), 0.0, 1.0)
	match kind:
		"ice":
			var k := clampf((u - 0.1) / 0.7, 0.0, 1.0)
			var depth := sin(PI * BoxAnimator.ease_in_out(k))
			po["sx"] = origin.x + 260.0 * sin(TAU * k) * 0.6
			po["sy"] = origin.y - 170.0 * depth
			po["scale"] = sc * (1.0 - 0.28 * depth)
			po["rot"] = 0.18 * sin(TAU * k)
			var c := cos(PI * k * 2.0)
			po["flipX"] = signf(c) * maxf(0.45, absf(c))
			if u >= 0.82:
				var v := (u - 0.82) / 0.18
				po["sqY"] = 1.0 - 0.3 * _eo(v)
		"zap":
			if u >= 0.62:
				var k2 := _ei(clampf((u - 0.62) / 0.28, 0.0, 1.0))
				# toppling backward: the body foreshortens from the feet, a stiff little tilt
				po["sqY"] = 1.0 - 0.55 * k2
				po["rot"] = -0.22 * k2
				if u > 0.9: po["sqY"] = 0.45 + 0.08 * exp(-(u - 0.9) * 40.0) * cos((u - 0.9) * 90.0)
		"launch":
			var hi := 1500.0
			if u < 0.12:
				po["sy"] = origin.y - 40.0 * _eo(u / 0.12)
			elif u < 0.45:
				var k3 := _eo((u - 0.12) / 0.33)
				po["sy"] = origin.y - 40.0 - hi * k3
				po["rot"] = k3 * TAU * 1.25
				po["scale"] = sc * (1.0 + 0.1 * k3)
			elif u < 0.62:
				po["sy"] = origin.y - hi - 400.0  # off the top of the screen
			elif u < 0.8:
				var k4 := _ei((u - 0.62) / 0.18)
				po["sy"] = origin.y - hi * (1.0 - k4)
				po["rot"] = fposmod(TAU * 1.25 + k4 * TAU * 0.75, TAU)
				po["scale"] = sc * 1.05
			else:
				var v2 := u - 0.8
				po["sqY"] = 1.0 - 0.4 * exp(-v2 * 22.0) * cos(v2 * 60.0)
				po["sqX"] = 1.0 + 0.3 * exp(-v2 * 22.0) * cos(v2 * 60.0)
		"flatten":
			if u < 0.06:
				var k5 := _eo(u / 0.06)
				po["sqY"] = 1.0 - 0.74 * k5
				po["sqX"] = 1.0 + 0.6 * k5
			elif u < 0.55:
				po["sqY"] = 0.26
				po["sqX"] = 1.6 + 0.05 * sin(time * 20.0)
			elif u < 0.82:
				var v3 := (u - 0.55) / 0.27
				var s := exp(-v3 * 4.0) * cos(v3 * 16.0)
				po["sqY"] = clampf(1.0 - 0.74 * s, 0.26, 1.4)
				po["sqX"] = clampf(1.0 + 0.6 * s, 0.7, 1.6)
				po["sy"] = origin.y - 80.0 * sin(PI * clampf(v3 * 1.6, 0.0, 1.0))
			else:
				po["rot"] = sin(time * 6.0) * 0.12 * (1.0 - (u - 0.82) / 0.18)
		"blast":
			if u < 0.5:
				var k6 := clampf((u - 0.04) / 0.46, 0.0, 1.0)
				var back := _eo(k6)
				po["sy"] = origin.y - 150.0 * back - 320.0 * sin(PI * k6)
				po["scale"] = sc * (1.0 - 0.22 * back)
				po["rot"] = -0.35 * sin(PI * k6)
			elif u < 0.8:
				var v5 := u - 0.5
				po["sy"] = origin.y - 150.0
				po["scale"] = sc * 0.78
				po["sqY"] = 1.0 - 0.18 * exp(-v5 * 25.0) * cos(v5 * 70.0)
			else:
				var k7 := _ei(clampf((u - 0.8) / 0.2, 0.0, 1.0))
				po["sy"] = origin.y - 150.0 * (1.0 - k7)
				po["scale"] = sc * (0.78 + 0.22 * k7)
		"wall":
			var depth2: float
			if u < 0.35: depth2 = _eo(u / 0.35)
			elif u < 0.45:
				depth2 = 1.0
				po["sqX"] = 1.0 + 0.16 * sin((u - 0.35) / 0.1 * PI)
			elif u < 0.84:
				var v4 := (u - 0.45) / 0.39
				depth2 = 1.0 - 1.18 * BoxAnimator.ease_in_out(v4)
				po["sx"] = origin.x + sin(v4 * PI * 3.0) * 60.0
			else:
				depth2 = -0.18 + 0.18 * _eo((u - 0.84) / 0.16)
			po["sy"] = origin.y - 210.0 * depth2
			po["scale"] = sc * (1.0 - 0.36 * depth2)
		_:
			# the top runs once round the ring (smaller at the back), turning on itself
			var th := BoxAnimator.ease_in_out(clampf(u / 0.9, 0.0, 1.0)) * TAU
			var dp := 0.5 - 0.5 * cos(th)
			var sp := spin_speed(u)
			var ang := spin_angle(u)
			po["sx"] = origin.x + 560.0 * sin(th)
			po["sy"] = origin.y - 150.0 * dp
			po["scale"] = sc * (1.0 - 0.3 * dp)
			var c2 := cos(ang)
			po["flipX"] = signf(c2) * maxf(0.5, absf(c2))  # never a stick seen edge-on
			# stretched by the speed, wobbling on its axis like a real top (precession)
			po["sqY"] = 1.0 + 0.1 * sp
			var wob := clampf((u - 0.7) / 0.2, 0.0, 1.0)
			po["rot"] = 0.13 * sin(ang * 0.5) * sp + sin(time * 5.0) * 0.2 * wob


## The finish a knockdown gets: the super's own, or by the element on the gloves when a plain lit
## punch floors him (glace: ice, foudre: zap), or none.
static func pick(event_finish: String, element: String, lit: bool) -> String:
	if event_finish != "": return event_finish
	if lit and element == "glace": return "ice"
	if lit and element == "foudre": return "zap"
	return ""
