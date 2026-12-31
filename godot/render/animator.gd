class_name BoxAnimator
extends RefCounted
## Animation system, driven by the combat state (never played on its own):
##
## 1. Clips: key poses on a normalised time u, each with its easing (anticipation, acceleration,
##    deceleration, overshoot). A clip's time comes from the logic state (f / dur), so the frame where
##    a glove reaches its target is exactly the logic impact frame: hitboxes and drawing stay in sync.
## 2. State machine: combat state + move family -> clip id. A new id starts a cross-fade from the
##    pose actually on screen; the fade length depends on the target (hit reactions cut in at once).
## 3. Secondary motion: every channel follows its target through a damped spring integrated at a
##    fixed 1/600 s step (stable at any frame rate): gloves overshoot slightly (follow-through), the
##    head lags the body (overlapping action), squash recovers with a wobble.
## 4. Life layer: breathing, weight shifts, glove circles, blinks, gaze, smooth expression changes.
## 5. Impulses: impacts kick spring velocities (head snap, body fold, recoil).

const CHANNELS := ["x", "y", "lean", "twist", "headX", "headY", "headRot", "crouch", "squash", "squish", "hip", "sh", "jaw",
	"gLx", "gLy", "gLz", "gRx", "gRy", "gRz", "kick", "kickH"]
## kick: a leg thrown at the camera, 0..1 extension, its sign the side of the leg; kickH: 0 body, 1 head.
const MIRROR := ["x", "lean", "twist", "headX", "headRot", "hip", "kick"]
## Spring stiffness and damping ratio per channel.
const SPRING := {
	"gLx": [9000.0, 0.55], "gLy": [9000.0, 0.55], "gLz": [9000.0, 0.6], "gRx": [9000.0, 0.55], "gRy": [9000.0, 0.55], "gRz": [9000.0, 0.6],
	"x": [3000.0, 0.8], "y": [2600.0, 0.7], "headX": [1700.0, 0.5], "headY": [1700.0, 0.55], "headRot": [1500.0, 0.45],
	"squish": [900.0, 0.22], "squash": [2200.0, 0.4],
}
const DEFAULT_SPRING := [2200.0, 0.75]
const H := 1.0 / 600.0

var view: String
var time := 0.0
var flash := 0.0
var s := {}  # channel -> [value, velocity]
var clip := ""
var from := {}
var blend_t := 1.0
var blend_dur := 0.0
var face := {"eyes": "open", "lid": 0.25, "brow": 0.0, "browIn": 0.0, "mouth": "flat", "look": 0.0, "sweat": 0.0, "blush": 0.0, "pupil": 1.0}
var blink := 0.0
var next_blink := 2.0
var jaw_v := 0.0
# The pose clock is keyed to the 60 Hz simulation, never the number of draw calls.
var _arcade_key := ""

## Set a key pose immediately, including when hit-stop makes dt zero. The first
## frame of an impact cannot be blended away by a spring or a 30 Hz pose hold.
func _arcade_update(dt: float, tgt: Dictionary) -> bool:
	if not RetroStyle.enabled or not tgt.has("arcade"): return false
	var a: Dictionary = tgt.arcade
	if not a.get("direct", false):
		_arcade_key = ""
		return false
	var frame: int = a.frame
	var bucket := frame if a.get("exact", false) or not RetroStyle.pixelated else int(frame / 2) * 2
	var key := "%s:%s:%d" % [tgt.id, "exact" if a.get("exact", false) else "held", bucket]
	if key == _arcade_key: return true
	_arcade_key = key
	var new_clip: bool = clip != String(tgt.id)
	clip = tgt.id
	blend_t = 0.0
	blend_dur = 0.0
	for c in CHANNELS:
		var ch: Array = s[c]
		var goal := float(tgt.pose[c])
		# Controlled finite velocity for a crisp, short smear, not a lingering ghost.
		ch[1] = clampf((goal - float(ch[0])) * 60.0, -4500.0, 4500.0) if c in ["gLx", "gLy", "gRx", "gRy"] else 0.0
		ch[0] = goal
	# New facial expression is presented on the same frame as the body; even at dt=0.
	if new_clip or a.get("exact", false):
		var want: Dictionary = MOODS.get(tgt.get("mood", "confident"), MOODS.confident).duplicate()
		want.merge(tgt.get("face", {}), true)
		face.merge({"sweat": 0.0, "blush": 0.0, "pupil": 1.0, "stars": false, "browIn": 0.0}, true)
		face.merge(want, true)
	else:
		_update_face(dt, tgt)
	return true

static func arcade_frame(state: String, frame: int, exact: bool = false) -> Dictionary:
	return {"frame": frame, "exact": exact, "direct": state not in ["idle", "guard", "intro", "victory", "taunt", "stunned"]}


func _init(v: String) -> void:
	view = v
	var b := base_pose(v)
	for c in CHANNELS: s[c] = [float(b[c]), 0.0]


static func base_pose(v: String) -> Dictionary:
	if v == "front":
		return {"x": 0.0, "y": 0.0, "lean": 0.0, "twist": 0.0, "headX": 0.0, "headY": 0.0, "headRot": 0.0, "crouch": 0.0, "squash": 1.0, "squish": 0.0,
			"hip": 0.0, "sh": 0.0, "jaw": 0.0, "gLx": 72.0, "gLy": -196.0, "gLz": 1.0, "gRx": -72.0, "gRy": -196.0, "gRz": 1.0, "kick": 0.0, "kickH": 0.0}
	return {"x": 0.0, "y": 0.0, "lean": 0.0, "twist": 0.0, "headX": 0.0, "headY": 0.0, "headRot": 0.0, "crouch": 0.0, "squash": 1.0, "squish": 0.0,
		"hip": 0.0, "sh": 0.0, "jaw": 0.0, "gLx": -74.0, "gLy": -300.0, "gLz": 1.0, "gRx": 74.0, "gRy": -300.0, "gRz": 1.0, "kick": 0.0, "kickH": 0.0}


func impulse(ch: String, v: float) -> void:
	s[ch][1] += v


func value(ch: String) -> float:
	return s[ch][0]


func current() -> Dictionary:
	var out := {}
	for c in CHANNELS: out[c] = s[c][0]
	return out


## Advances the animation. tgt: {id, pose, blend (s), mood, face overrides}.
func update(dt: float, tgt: Dictionary) -> void:
	time += dt
	flash = maxf(0.0, flash - dt * 3.0)
	if _arcade_update(dt, tgt): return
	if tgt.id != clip:
		from = current()
		clip = tgt.id
		blend_t = 0.0
		blend_dur = float(tgt.get("blend", 0.08))
	blend_t += dt
	var k := 1.0 if blend_dur <= 0.0 else ease_in_out(clampf(blend_t / blend_dur, 0.0, 1.0))
	var target: Dictionary = tgt.pose if k >= 1.0 else lerp_pose(from, tgt.pose, k)
	var n := mini(120, maxi(1, int(ceil(dt / H))))
	var h := dt / n
	for c in CHANNELS:
		var sp: Array = SPRING.get(c, DEFAULT_SPRING)
		var stiff: float = sp[0]
		var damp: float = 2.0 * sp[1] * sqrt(stiff)
		var ch: Array = s[c]
		var goal: float = target[c]
		for i in n:
			ch[1] += (stiff * (goal - ch[0]) - damp * ch[1]) * h
			ch[0] += ch[1] * h
	_update_face(dt, tgt)


func _update_face(dt: float, tgt: Dictionary) -> void:
	var want: Dictionary = MOODS.get(tgt.get("mood", "confident"), MOODS.confident).duplicate()
	for key in tgt.get("face", {}): want[key] = tgt.face[key]
	# numeric features glide from one expression to the next; shapes switch
	var r := minf(1.0, dt * 14.0)
	for key in ["lid", "brow", "browIn", "sweat", "blush", "pupil"]:
		face[key] = lerpf(float(face.get(key, 0.0)), float(want.get(key, 0.0 if key != "pupil" else 1.0)), r)
	face.mouth = want.get("mouth", "flat")
	face.eyes = want.get("eyes", "open")
	face.stars = want.get("stars", false)
	face.look = lerpf(float(face.look), float(want.get("look", 0.0)), minf(1.0, dt * 8.0))
	face.damage = want.get("damage", 0.0)
	# blinks, only on open eyes
	next_blink -= dt
	if next_blink <= 0.0:
		blink = 0.12
		next_blink = 1.8 + randf() * 3.2
	if blink > 0.0:
		blink -= dt
		if face.eyes in ["open", "narrow", "wide"]: face.eyes = "closed"


## The pose to draw (gloves as {x, y, z, vx, vy}).
func pose() -> Dictionary:
	var out := current()
	out["gL"] = {"x": s.gLx[0], "y": s.gLy[0], "z": maxf(0.3, s.gLz[0]), "vx": s.gLx[1], "vy": s.gLy[1]}
	out["gR"] = {"x": s.gRx[0], "y": s.gRy[0], "z": maxf(0.3, s.gRz[0]), "vx": s.gRx[1], "vy": s.gRy[1]}
	out["face"] = face.duplicate()
	out["flash"] = flash
	out["time"] = time
	return out


# ---------------------------------------------------------------- clip maths

static func ease_in_out(t: float) -> float: return t * t * (3.0 - 2.0 * t)


static func curve(kind: String, t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	match kind:
		"linear": return t
		"in": return t * t
		"out": return 1.0 - (1.0 - t) * (1.0 - t)
		"out3": return 1.0 - pow(1.0 - t, 3.0)
		"snap": return 1.0 - pow(1.0 - t, 4.0)
		"back":
			var c := 1.9
			return 1.0 + (c + 1.0) * pow(t - 1.0, 3.0) + c * pow(t - 1.0, 2.0)
		"hold": return 0.0
	return ease_in_out(t)


static func lerp_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for c in CHANNELS: out[c] = lerpf(float(a.get(c, 0.0)), float(b.get(c, 0.0)), t)
	return out


## Resolves a key written for a lead glove on screen side +1: L* = lead glove, O* = other glove;
## horizontal channels are mirrored by side.
static func resolve(k: Dictionary, side: float, lead: String) -> Dictionary:
	var other := "R" if lead == "L" else "L"
	var out := {}
	for key in k:
		var v: float = k[key]
		if key.length() == 2 and (key[0] == "L" or key[0] == "O"):
			var hand := lead if key[0] == "L" else other
			out["g" + hand + key[1]] = v * side if key[1] == "x" else v
		else:
			out[key] = v * side if key in MIRROR else v
	return out


## Samples keys [{u, p, e}] at u, starting from the start pose (each key overrides the previous one).
static func sample(keys: Array, u: float, start: Dictionary) -> Dictionary:
	var prev := start.duplicate()
	var pu := 0.0
	for k in keys:
		var nxt := prev.duplicate()
		for key in k.p: nxt[key] = k.p[key]
		if u <= k.u:
			var span: float = k.u - pu
			var t := 1.0 if span <= 0.0 else (u - pu) / span
			return lerp_pose(prev, nxt, curve(k.get("e", "inout"), t))
		prev = nxt
		pu = k.u
	return prev


static func with(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate()
	for k in over: out[k] = over[k]
	return out


# ---------------------------------------------------------------- expressions

## Face presets by mood. Numeric features blend; eyes and mouth switch.
const MOODS := {
	"confident": {"eyes": "open", "lid": 0.35, "brow": 0.2, "browIn": 0.0, "mouth": "smirk"},
	"jolly": {"eyes": "happy", "lid": 0.0, "brow": -0.4, "browIn": 0.0, "mouth": "smile", "blush": 0.6},
	"taunt": {"eyes": "narrow", "lid": 0.2, "brow": -0.4, "browIn": 0.0, "mouth": "grin"},
	"focus": {"eyes": "narrow", "lid": 0.35, "brow": 0.7, "browIn": 0.0, "mouth": "flat"},
	"angry": {"eyes": "narrow", "lid": 0.15, "brow": 1.0, "browIn": 0.0, "mouth": "grit"},
	"shout": {"eyes": "wide", "lid": 0.0, "brow": 1.0, "browIn": 0.0, "mouth": "shout"},
	"smug": {"eyes": "narrow", "lid": 0.45, "brow": -0.3, "browIn": 0.0, "mouth": "smirk"},
	"tired": {"eyes": "open", "lid": 0.6, "brow": -0.2, "browIn": 0.6, "mouth": "pant", "sweat": 1.0},
	"pain": {"eyes": "squeeze", "lid": 0.0, "brow": -0.5, "browIn": 1.0, "mouth": "ouch"},
	"panic": {"eyes": "wide", "lid": 0.0, "brow": -0.6, "browIn": 1.0, "mouth": "open", "sweat": 0.7, "pupil": 0.6},
	"dizzy": {"eyes": "dizzy", "lid": 0.0, "brow": -0.4, "browIn": 0.8, "mouth": "wobble", "stars": true},
	"down": {"eyes": "squeeze", "lid": 0.0, "brow": -0.6, "browIn": 1.0, "mouth": "open"},
	"defeated": {"eyes": "x", "lid": 0.0, "brow": -0.6, "browIn": 1.0, "mouth": "open"},
	"victory": {"eyes": "happy", "lid": 0.0, "brow": -0.3, "browIn": 0.0, "mouth": "grin"},
}


# ---------------------------------------------------------------- opponent (front view)

## The ways to fall (opponent, front view): keyframes from the guard to lying on the canvas.
##  back: knocked onto his back; twist: spun round by the blow and down on his side;
##  knees: drops to his knees, then flat on his face; timber: stiff as a plank, straight back.
const FALLS := {
	"back": [
		{"u": 0.22, "p": {"y": -16.0, "lean": -0.18, "headRot": -0.34, "headY": -10.0, "gLx": 150.0, "gLy": -270.0, "gRx": -140.0, "gRy": -250.0, "gLz": 0.9, "gRz": 0.9}, "e": "out"},
		{"u": 0.55, "p": {"y": 60.0, "crouch": 50.0, "squash": 0.8, "lean": -0.24, "gLy": -170.0, "gRy": -160.0}, "e": "in"},
		{"u": 1.0, "p": {"y": 150.0, "squash": 0.58, "lean": -0.32, "headRot": -0.4, "headY": 16.0, "crouch": 30.0, "gLx": 150.0, "gLy": -60.0, "gRx": -140.0, "gRy": -80.0}, "e": "back"}],
	"twist": [
		{"u": 0.3, "p": {"twist": 1.1, "lean": 0.3, "headRot": 0.5, "headX": 40.0, "gLx": -60.0, "gLy": -300.0, "gRx": -200.0, "gRy": -200.0, "crouch": 20.0}, "e": "out"},
		{"u": 0.6, "p": {"y": 80.0, "twist": 0.8, "lean": 0.5, "squash": 0.78, "crouch": 50.0}, "e": "in"},
		{"u": 1.0, "p": {"y": 160.0, "twist": 0.6, "squash": 0.55, "lean": 0.62, "headRot": 0.6, "headY": 20.0, "crouch": 34.0, "gLx": 60.0, "gLy": -30.0, "gRx": -220.0, "gRy": -60.0}, "e": "back"}],
	"knees": [
		{"u": 0.3, "p": {"y": 70.0, "crouch": 80.0, "squash": 0.86, "headY": 20.0, "headRot": 0.1, "gLx": 90.0, "gLy": -120.0, "gRx": -90.0, "gRy": -120.0}, "e": "out"},
		{"u": 0.55, "p": {"y": 90.0, "crouch": 90.0, "squash": 0.82, "headY": 30.0, "lean": 0.05}, "e": "hold"},
		{"u": 1.0, "p": {"y": 170.0, "squash": 0.5, "lean": 0.2, "headY": 40.0, "headRot": 0.2, "crouch": 40.0, "gLx": 200.0, "gLy": -20.0, "gRx": -200.0, "gRy": -20.0}, "e": "in"}],
	"timber": [
		{"u": 0.35, "p": {"lean": -0.08, "headRot": -0.1, "gLx": 80.0, "gLy": -140.0, "gRx": -80.0, "gRy": -140.0, "crouch": -6.0}, "e": "out"},
		{"u": 1.0, "p": {"y": 140.0, "squash": 0.5, "lean": -0.42, "headRot": -0.3, "headY": 10.0, "crouch": 0.0, "gLx": 110.0, "gLy": -90.0, "gRx": -110.0, "gRy": -90.0}, "e": "in"}],
}
const FALL_KINDS := ["back", "twist", "knees", "timber"]
const RISE_KINDS := ["normal", "kip", "ropes", "wobble"]


## Strike families, written for the lead glove on screen side +1. Each has:
## cock (wound-up pose, held while the cue shows), contact (glove at the target, reached exactly on
## the impact frame), follow (follow-through during the active frames), sag (the opening).
const STRIKES := {
	"jab": {"settle": {"Lx": 82.0, "Ly": -190.0, "crouch": 6.0, "twist": 0.08},
		"cock": {"Lx": 104.0, "Ly": -250.0, "Lz": 0.82, "twist": -0.45, "lean": -0.05, "crouch": 10.0, "hip": -8.0, "sh": 6.0, "Ox": -48.0, "Oy": -210.0},
		"contact": {"Lx": 14.0, "Ly": 0.0, "Lz": 2.0, "twist": 0.55, "lean": 0.03, "crouch": -4.0, "hip": 10.0, "sh": -4.0, "Ox": -70.0, "Oy": -200.0},
		"follow": {"Lx": 8.0, "Ly": 8.0, "Lz": 2.15, "twist": 0.62},
		"sag": {"Lx": 52.0, "Ly": -150.0, "Lz": 1.35, "twist": 0.25, "lean": 0.07, "crouch": 12.0, "Ox": -84.0, "Oy": -160.0}},
	"hook": {"settle": {"Lx": 96.0, "Ly": -186.0, "crouch": 8.0, "twist": 0.15},
		"cock": {"Lx": 238.0, "Ly": -236.0, "Lz": 0.85, "twist": -1.15, "lean": -0.15, "crouch": 16.0, "hip": -16.0, "headX": -10.0, "sh": 10.0, "Ox": -40.0, "Oy": -214.0},
		"contact": {"Lx": -40.0, "Ly": -20.0, "Lz": 1.95, "twist": 0.95, "lean": 0.1, "crouch": 2.0, "hip": 16.0, "headX": 12.0, "Ox": -84.0, "Oy": -190.0},
		"follow": {"Lx": -96.0, "Ly": -40.0, "Lz": 1.6, "twist": 1.15, "lean": 0.13},
		"sag": {"Lx": -20.0, "Ly": -140.0, "Lz": 1.3, "twist": 0.6, "lean": 0.1, "crouch": 14.0, "Ox": -96.0, "Oy": -150.0}},
	"body": {"settle": {"Lx": 86.0, "Ly": -170.0, "crouch": 14.0},
		"cock": {"Lx": 128.0, "Ly": -110.0, "Lz": 0.8, "twist": -0.6, "lean": -0.06, "crouch": 38.0, "hip": -10.0, "Ox": -54.0, "Oy": -200.0},
		"contact": {"Lx": 8.0, "Ly": 80.0, "Lz": 1.8, "twist": 0.5, "crouch": 32.0, "hip": 10.0, "Ox": -70.0, "Oy": -190.0},
		"follow": {"Lx": 2.0, "Ly": 90.0, "Lz": 1.9, "twist": 0.6},
		"sag": {"Lx": 40.0, "Ly": -70.0, "Lz": 1.3, "twist": 0.3, "crouch": 26.0, "Ox": -84.0, "Oy": -150.0}},
	"overhead": {"settle": {"Lx": 80.0, "Ly": -210.0, "crouch": 10.0},
		"cock": {"Lx": 56.0, "Ly": -420.0, "Lz": 0.85, "twist": -0.35, "lean": -0.07, "crouch": -26.0, "y": -10.0, "sh": 16.0, "Ox": -60.0, "Oy": -220.0},
		"contact": {"Lx": 8.0, "Ly": 50.0, "Lz": 2.1, "twist": 0.3, "lean": 0.08, "crouch": 28.0, "y": 8.0, "Ox": -80.0, "Oy": -180.0},
		"follow": {"Lx": 6.0, "Ly": 80.0, "Lz": 2.0, "crouch": 34.0},
		"sag": {"Lx": 30.0, "Ly": -60.0, "Lz": 1.3, "crouch": 36.0, "lean": 0.06, "Ox": -90.0, "Oy": -140.0}},
	"charge": {"settle": {"Lx": 60.0, "Ly": -180.0, "Ox": -60.0, "Oy": -180.0, "crouch": 20.0},
		"cock": {"Lx": 44.0, "Ly": -170.0, "Lz": 0.85, "Ox": -44.0, "Oy": -170.0, "Oz": 0.85, "crouch": 54.0, "squash": 0.94},
		"contact": {"Lx": 16.0, "Ly": 0.0, "Lz": 2.3, "Ox": -16.0, "Oy": 0.0, "Oz": 2.3, "crouch": -10.0, "y": 30.0, "squash": 1.05},
		"follow": {"Lx": 12.0, "Ly": 6.0, "Lz": 2.35, "Ox": -12.0, "Oy": 6.0, "Oz": 2.35},
		"sag": {"Lx": 70.0, "Ly": -120.0, "Lz": 1.3, "Ox": -70.0, "Oy": -120.0, "Oz": 1.3, "crouch": 20.0, "y": 14.0}},
	"dive": {"settle": {"Lx": 70.0, "Ly": -200.0, "Ox": -70.0, "Oy": -200.0, "crouch": 30.0, "squash": 0.92},
		"cock": {"Lx": 76.0, "Ly": -330.0, "Lz": 0.9, "Ox": -76.0, "Oy": -330.0, "Oz": 0.9, "crouch": -22.0, "y": -45.0, "squash": 1.06},
		"contact": {"Lx": 14.0, "Ly": 0.0, "Lz": 2.2, "Ox": -14.0, "Oy": 0.0, "Oz": 2.2, "crouch": 30.0, "y": 30.0, "squash": 0.85},
		"follow": {"Lx": 10.0, "Ly": 10.0, "Lz": 2.2, "Ox": -10.0, "Oy": 10.0, "Oz": 2.2},
		"sag": {"Lx": 90.0, "Ly": -110.0, "Lz": 1.2, "Ox": -90.0, "Oy": -110.0, "Oz": 1.2, "crouch": 40.0, "y": 20.0}},
	# the Referee's arm lock: both arms spread wide like a whistle call (cock), then both hands
	# snap shut on the wrist at chest height (contact) and twist it (follow)
	"grab": {"settle": {"Lx": 80.0, "Ly": -200.0, "Ox": -80.0, "Oy": -200.0, "crouch": 10.0},
		"cock": {"Lx": 300.0, "Ly": -250.0, "Lz": 0.8, "Ox": -300.0, "Oy": -250.0, "Oz": 0.8, "lean": -0.12, "crouch": -14.0, "y": -12.0, "sh": 18.0, "squash": 1.04},
		"contact": {"Lx": 30.0, "Ly": -60.0, "Lz": 2.1, "Ox": -30.0, "Oy": -40.0, "Oz": 2.1, "lean": 0.12, "crouch": 18.0, "twist": 0.3, "squash": 0.96},
		"follow": {"Lx": -20.0, "Ly": -20.0, "Lz": 2.15, "Ox": -70.0, "Oy": -80.0, "Oz": 2.15, "twist": 0.75, "lean": 0.14},
		"sag": {"Lx": 50.0, "Ly": -120.0, "Lz": 1.3, "Ox": -60.0, "Oy": -130.0, "Oz": 1.3, "crouch": 22.0, "lean": 0.06}},
	# a thrown object (src/data/throws.js): arm cocked behind the shoulder, then flung at the camera;
	# "contact" here is the release, the object then flies on its own
	"throw": {"settle": {"Lx": 110.0, "Ly": -230.0, "crouch": 6.0, "twist": -0.2},
		"cock": {"Lx": 190.0, "Ly": -360.0, "Lz": 0.7, "twist": -0.95, "lean": -0.16, "crouch": -8.0, "hip": -14.0, "headX": -8.0, "sh": 12.0, "Ox": -70.0, "Oy": -230.0},
		"contact": {"Lx": 20.0, "Ly": -250.0, "Lz": 1.75, "twist": 0.8, "lean": 0.12, "crouch": 10.0, "hip": 14.0, "headX": 10.0, "Ox": -96.0, "Oy": -200.0},
		"follow": {"Lx": -50.0, "Ly": -120.0, "Lz": 1.45, "twist": 0.95, "lean": 0.14, "crouch": 18.0},
		"sag": {"Lx": -30.0, "Ly": -110.0, "Lz": 1.3, "twist": 0.6, "lean": 0.1, "crouch": 20.0, "Ox": -90.0, "Oy": -150.0}},
	# kicks: no rules in this ring. The knee comes up (chamber), then the boot shoots at the camera;
	# the gloves stay up for balance. "kick" aims at the body, "highkick" at the face.
	"kick": {"settle": {"Lx": 90.0, "Ly": -210.0, "Ox": -80.0, "Oy": -210.0, "crouch": 10.0, "kick": 0.0},
		"cock": {"kick": 0.38, "kickH": 0.0, "Lx": 140.0, "Ly": -270.0, "Lz": 0.9, "Ox": -120.0, "Oy": -250.0, "lean": -0.1, "crouch": -12.0, "y": -14.0, "twist": -0.25, "hip": -14.0},
		"contact": {"kick": 1.0, "kickH": 0.0, "Lx": 170.0, "Ly": -290.0, "Ox": -150.0, "Oy": -260.0, "lean": -0.16, "crouch": -16.0, "y": -8.0, "twist": 0.15, "hip": 10.0},
		"follow": {"kick": 1.04, "lean": -0.18},
		"sag": {"kick": 0.18, "Lx": 96.0, "Ly": -190.0, "Ox": -90.0, "Oy": -180.0, "crouch": 18.0, "lean": 0.04, "y": 6.0}},
	"highkick": {"settle": {"Lx": 90.0, "Ly": -220.0, "Ox": -80.0, "Oy": -220.0, "crouch": 6.0, "kick": 0.0},
		"cock": {"kick": 0.45, "kickH": 0.7, "Lx": 160.0, "Ly": -250.0, "Lz": 0.9, "Ox": -150.0, "Oy": -230.0, "lean": -0.2, "crouch": -20.0, "y": -20.0, "twist": -0.35, "hip": -20.0},
		"contact": {"kick": 1.0, "kickH": 1.0, "Lx": 190.0, "Ly": -240.0, "Ox": -170.0, "Oy": -220.0, "lean": -0.28, "crouch": -22.0, "y": -10.0, "twist": 0.2, "hip": 16.0},
		"follow": {"kick": 1.04, "lean": -0.3},
		"sag": {"kick": 0.2, "kickH": 0.3, "Lx": 96.0, "Ly": -190.0, "Ox": -90.0, "Oy": -180.0, "crouch": 20.0, "lean": 0.05, "y": 8.0}},
	"uppercut": {"settle": {"Lx": 86.0, "Ly": -170.0, "crouch": 16.0},
		"cock": {"Lx": 76.0, "Ly": -40.0, "Lz": 0.8, "twist": -0.7, "lean": 0.16, "crouch": 66.0, "hip": -8.0, "Ox": -50.0, "Oy": -210.0},
		"contact": {"Lx": 10.0, "Ly": -60.0, "Lz": 2.05, "twist": 0.4, "lean": -0.05, "crouch": -18.0, "y": -12.0, "Ox": -70.0, "Oy": -200.0},
		"follow": {"Lx": 6.0, "Ly": -170.0, "Lz": 1.8, "crouch": -26.0, "y": -16.0},
		"sag": {"Lx": 30.0, "Ly": -230.0, "Lz": 1.3, "lean": -0.08, "crouch": -10.0, "Ox": -90.0, "Oy": -150.0}},
}


static func _guard_front(zone: String, style: Dictionary = {}) -> Dictionary:
	var b := base_pose("front")
	b.lean += float(style.get("lean", 0.0))
	b.crouch += float(style.get("crouch", 0.0))
	if zone != "low": b = with(b, Styles.GUARDS.get(style.get("guard", "high"), {}))
	if zone == "low": return with(b, {"gLx": 74.0, "gLy": -110.0, "gRx": -74.0, "gRy": -110.0, "crouch": 8.0})
	if zone == "all": return with(b, {"gLx": 31.0, "gLy": -244.0, "gRx": -31.0, "gRy": -244.0, "crouch": 14.0, "gLz": 1.12, "gRz": 1.12})
	if zone == "none": return with(b, {"gLx": 108.0, "gLy": -105.0, "gRx": -108.0, "gRy": -105.0, "gLz": 0.9, "gRz": 0.9, "sh": -8.0})
	return b


## The life layer: breathing, weight shifts, glove circles. amp scales it (0 = frozen).
static func _alive(P: Dictionary, time: float, amp: float, style: Dictionary) -> void:
	var br := sin(time * TAU * 0.42)
	P.y += br * 3.0 * amp
	P.sh += br * 4.0 * amp
	P.headY += br * 1.8 * amp
	var sw := sin(time * TAU * float(style.get("swayRate", 0.55)) + 1.0)
	P.hip += sw * 7.0 * amp * float(style.get("sway", 1.0))
	P.x += sw * 6.0 * amp * float(style.get("sway", 1.0))
	P.lean += sw * 0.018 * amp
	var bounce: float = style.get("bounce", 0.0)
	if bounce > 0: P.y -= absf(sin(time * PI * float(style.get("bounceRate", 2.0)))) * bounce * amp
	P.gLx += sin(time * 3.1) * 3.5 * amp
	P.gLy += cos(time * 3.1) * 3.5 * amp
	P.gRx += sin(time * 2.7 + 2.0) * 3.5 * amp
	P.gRy += cos(time * 2.7 + 2.0) * 3.5 * amp
	P.headX += sin(time * 0.9) * 2.5 * amp
	P.headRot += sin(time * 0.7) * 0.025 * amp
	var jit: float = style.get("jitter", 0.0)
	if jit > 0:
		# nervous energy: quick irregular twitches
		var k := sin(time * 23.0) * sin(time * 7.3)
		P.headRot += k * 0.05 * jit * amp
		P.gLy += sin(time * 19.0) * 6.0 * jit * amp
		P.gRy += sin(time * 17.0 + 1.0) * 6.0 * jit * amp


## Target of the opponent's animation. memo: what the renderer saw (last hit taken, last attack outcome).
static func opponent_target(o: OpponentAI, time: float, player_x: float, memo: Dictionary) -> Dictionary:
	var def: Dictionary = o.def
	var style: Dictionary = Styles.of(String(def.get("id", "")))
	var t := clampf(float(o.f) / o.dur, 0.0, 1.0) if o.dur > 0 else 0.0
	var mv = o.move
	var lead: String = mv.hand if mv != null else "L"
	var side := 1.0 if lead == "L" else -1.0
	var F: Dictionary = STRIKES.get(mv.anim, STRIKES.jab) if mv != null else STRIKES.jab
	var hr := o.health / float(def.health)
	var id := o.state
	var P: Dictionary
	var blend := 0.09
	var mood := "confident"
	var glow = null
	var alpha := 1.0
	var gaze := clampf(-player_x / 190.0, -1.0, 1.0)
	match o.state:
		"guard", "intro":
			var zone := o.guard_zone()
			id = "guard:" + zone
			P = _guard_front(zone, style)
			_alive(P, time, 1.0, style)
			if style.get("beat", false) and def.guard.has("period"):
				# the metronome: sways and nods exactly on the beat of his guard swap
				var beat := fmod(float(o.clock), float(def.guard.period)) / float(def.guard.period)
				P.x += sin(beat * TAU) * 12.0
				P.lean += sin(beat * TAU) * 0.035
				P.headY -= pow(1.0 - beat, 6.0) * 9.0
			mood = "tired" if hr < 0.3 else ("angry" if o.phase > 0 else ("smug" if memo.get("last") == "landed" else String(style.get("mood", "confident"))))
			blend = 0.14
		"telegraph", "feint":
			id = "wind:" + String(mv.id) + (":f" if o.state == "feint" else "")
			var start := _guard_front("high", style)
			var rel := 1.0 if o.state == "feint" else 1.0 - minf(0.18, 3.0 / maxf(1.0, o.dur))
			var keys := [
				{"u": rel * 0.14, "p": resolve(F.settle, side, lead), "e": "inout"},
				{"u": rel * 0.48, "p": resolve(F.cock, side, lead), "e": "out3"},
				{"u": rel, "p": resolve(with(F.cock, {"sh": float(F.cock.get("sh", 0.0)) + 4.0}), side, lead), "e": "inout"},
			]
			if rel < 1.0: keys.append({"u": 1.0, "p": resolve(F.contact, side, lead), "e": "in"})
			if mv.has("thrown") and o.state == "telegraph":
				# wind-up, release, then the follow-through held while the object flies
				var rl := 1.0 - float(mv.thrown.flight) / float(mv.telegraph)
				keys = [
					{"u": rl * 0.2, "p": resolve(F.settle, side, lead), "e": "inout"},
					{"u": rl * 0.8, "p": resolve(F.cock, side, lead), "e": "out3"},
					{"u": rl, "p": resolve(with(F.cock, {"sh": float(F.cock.get("sh", 0.0)) + 6.0}), side, lead), "e": "inout"},
					{"u": minf(1.0, rl + 0.08), "p": resolve(F.contact, side, lead), "e": "in"},
					{"u": 1.0, "p": resolve(with(F.contact, F.follow), side, lead), "e": "out"},
				]
			P = sample(keys, t, start)
			if def.get("stoic", false) and t < rel: P = lerp_pose(start, P, 0.4)  # the stoic barely shows it
			_alive(P, time, 0.35, style)
			if mv.anim == "uppercut" and not def.get("stoic", false) and t < rel:
				P["g" + lead + "x"] += sin(time * 70.0) * 4.0 * t  # trembling power
			mood = "focus" if def.get("stoic", false) or o.phase == 0 else "angry"
			if def.get("stoic", false): mood = "focus"
			if mv.get("cue", "white") != "none":
				glow = {"side": side, "color": _cue_color(mv.cue), "amount": t, "foot": mv.anim in ["kick", "highkick"]}
			if mv.has("thrown") and t > 1.0 - float(mv.thrown.flight) / float(mv.telegraph): glow = null
			if mv.get("vanish", 0) and o.state == "telegraph":
				var v := float(mv.vanish)
				if t < v:
					alpha = 1.0 - t / 0.08 if t < 0.08 else 0.06
					glow = null
					P.x += sin(time * 40.0) * 30.0
				else:
					var k2 := clampf((t - v) / (1.0 - v), 0.0, 1.0)
					alpha = minf(1.0, 0.3 + k2 * 2.0)
					P.x += side * 70.0 * (1.0 - k2)
			if mv.get("armored", false): glow = {"side": side, "color": Color("#cfd8e6"), "amount": 0.4 + 0.6 * t}
			blend = 0.06
		"active":
			id = "strike:" + String(mv.id)
			P = sample([{"u": 1.0, "p": resolve(F.follow, side, lead), "e": "out"}], t, with(_guard_front("high", style), resolve(F.contact, side, lead)))
			if mv.get("airborne", false):
				P.y += 12.0
				P.squash = minf(P.squash, 0.88)
			mood = "shout"
			if def.get("stoic", false): mood = "focus"
			if mv.get("cue", "white") != "none": glow = {"side": side, "color": _cue_color(mv.cue), "amount": 1.0, "foot": mv.anim in ["kick", "highkick"]}
			blend = 0.0
		"recover":
			id = "recover"
			var follow := with(with(_guard_front("high", style), resolve(F.contact, side, lead)), resolve(F.follow, side, lead)) if mv != null else _guard_front("high", style)
			# The entire counter window must look open: no early return to a closed guard.
			var open_pose := with(_guard_front("none", style), resolve(F.sag, side, lead))
			open_pose.gLz = minf(open_pose.gLz, 1.1)
			open_pose.gRz = minf(open_pose.gRz, 1.1)
			open_pose.gLx = maxf(open_pose.gLx, 84.0)
			open_pose.gRx = minf(open_pose.gRx, -84.0)
			open_pose.gLy = maxf(open_pose.gLy, -155.0)
			open_pose.gRy = maxf(open_pose.gRy, -155.0)
			P = lerp_pose(follow, open_pose, curve("out3", clampf(float(o.f + 1) / 3.0, 0.0, 1.0)))
			_alive(P, time, 0.5, style)
			if o.f >= 2:
				P.gLy = maxf(P.gLy, -155.0)
				P.gRy = maxf(P.gRy, -155.0)
			var last = memo.get("last")
			mood = "panic" if last == "dodged" else ("smug" if last == "landed" else "tired")
			blend = 0.05
		"taunt":
			P = _guard_front("high", style)
			P.gLx = 80.0 + sin(time * 9.0) * 30.0
			P.gLy = -300.0 + cos(time * 18.0) * 12.0
			P.gLz = 0.95
			P.gRx = -70.0
			P.gRy = -110.0
			P.lean = sin(time * 4.5) * 0.05
			P.headRot = sin(time * 4.5) * 0.1
			P.hip = sin(time * 4.5) * 12.0
			mood = "taunt"
		"parry":
			P = with(_guard_front("high", style), {"gLx": -34.0, "gLy": -190.0, "gRx": 34.0, "gRy": -190.0, "gLz": 1.1, "gRz": 1.1, "crouch": 6.0})
			_alive(P, time, 0.4, style)
			mood = "smug"
			glow = {"side": 0, "color": Color("#ffd84a"), "amount": 0.2 + 0.15 * sin(time * 9.0)}
		"hit":
			id = "hit:" + str(memo.get("hitN", 0))
			var dir: float = memo.get("hitDir", 1.0)
			# A sharp reaction: the head whips round, the guard flies open, the body is thrown
			# back (or folds over a body blow), held a beat, then he pulls himself back together
			var big: float = 1.5 if memo.get("hitBig", false) else 1.0
			var snap: Dictionary
			if memo.get("hitHigh", true):
				snap = {"headRot": dir * 0.55 * big, "headX": dir * 52.0 * big, "headY": -16.0 * big, "lean": dir * 0.16 * big, "x": dir * 34.0 * big,
					"twist": dir * 0.35 * big, "y": -14.0 * big, "squash": 1.04, "hip": -dir * 12.0,
					"gLx": 150.0 + dir * 30.0 * big, "gLy": -250.0 - 40.0 * big, "gRx": -150.0 + dir * 30.0 * big, "gRy": -230.0 - 30.0 * big, "jaw": 1.0}
			else:
				snap = {"crouch": 62.0 * big, "squash": 0.88, "headY": 34.0 * big, "y": 22.0, "lean": dir * 0.05, "x": dir * 14.0,
					"twist": dir * 0.2, "gLx": 40.0, "gLy": -60.0, "gRx": -40.0, "gRy": -60.0, "gLz": 1.15, "gRz": 1.15, "jaw": 1.0}
			var g := _guard_front("high", style)
			var struck := with(g, snap)
			# Impact immediately, hold the silhouette, then stagger back with an exposed guard.
			P = lerp_pose(struck, _guard_front("none", style), curve("out", clampf((t - 0.46) / 0.54, 0.0, 1.0)))
			mood = "pain"
			blend = 0.02
		"stunned":
			P = with(_guard_front("low", style), {"gLx": 84.0, "gLy": -80.0, "gRx": -84.0, "gRy": -80.0})
			P.lean = sin(time * 2.6) * 0.12
			P.headRot = sin(time * 2.6 + 0.6) * 0.2
			P.x = sin(time * 2.6) * 18.0
			P.crouch = 30.0 + sin(time * 5.2) * 8.0
			P.headY = 12.0
			P.gLy += sin(time * 2.6 + 1.0) * 14.0
			P.gRy += sin(time * 2.6 + 1.4) * 14.0
			mood = "dizzy"
			blend = 0.05
		"block", "cover":
			P = with(_guard_front("high", style), {"gLx": 30.0, "gLy": -250.0, "gRx": -30.0, "gRy": -250.0, "gLz": 1.15, "gRz": 1.15, "crouch": 24.0 if o.state == "cover" else 10.0, "headY": 10.0})
			mood = "focus"
			blend = 0.04
		"down", "ko":
			id = o.state
			# floored by a Coup de grâce: first he spins round the ring, arms windmilling, then drops
			var sf := float(memo.get("spin", 0))
			if o.state == "down" and sf > 0.0 and o.f < sf:
				# the finish of the super or element that floored him (render/finish.gd)
				var fb := Finish.body(String(memo.get("finish", "spin")), float(o.f), sf, time, _guard_front("high", style))
				return {"id": "finish", "pose": fb.pose, "blend": fb.blend, "mood": fb.mood, "face": fb.face, "glow": null, "alpha": 1.0}
			var u := 1.0 if o.state == "ko" else clampf((o.f - (sf if o.state == "down" else 0.0)) / 26.0, 0.0, 1.0)
			if sf > 0.0 and o.state == "down": u = 1.0  # the finish already laid him down
			# each boxer falls his own way (memo.fall, set by the fight from his id and the knockdown)
			var fall := FALLS.get(String(memo.get("fall", "back")), FALLS.back) as Array
			P = sample(fall, u, _guard_front("high", style))
			mood = "defeated" if o.state == "ko" or u > 0.6 else "down"
			blend = 0.03
		"getup":
			var fl := FALLS.get(String(memo.get("fall", "back")), FALLS.back) as Array
			var dn: Dictionary = fl[fl.size() - 1].p
			var rise := String(memo.get("rise", "normal"))
			var steps: Array
			match rise:
				"kip":  # a spring: rolls back and kips up in one go
					steps = [{"u": 0.3, "p": {"y": 170.0, "squash": 0.5, "crouch": 60.0, "lean": -0.4, "gLx": 120.0, "gLy": -300.0, "gRx": -120.0, "gRy": -300.0}, "e": "inout"},
						{"u": 0.55, "p": {"y": -60.0, "squash": 1.12, "crouch": -20.0, "lean": 0.0, "gLx": 160.0, "gLy": -420.0, "gRx": -160.0, "gRy": -420.0}, "e": "out"},
						{"u": 1.0, "p": _guard_front("high", style), "e": "back"}]
				"ropes":  # hauls himself up on an invisible rope, hand over hand
					steps = [{"u": 0.25, "p": {"y": 90.0, "squash": 0.72, "crouch": 50.0, "lean": 0.22, "gLx": 200.0, "gLy": -330.0, "gRx": 40.0, "gRy": -120.0}, "e": "inout"},
						{"u": 0.5, "p": {"y": 50.0, "squash": 0.85, "crouch": 34.0, "lean": 0.18, "gLx": 60.0, "gLy": -160.0, "gRx": 190.0, "gRy": -360.0}, "e": "inout"},
						{"u": 0.75, "p": {"y": 10.0, "squash": 0.96, "crouch": 14.0, "lean": 0.1, "gLx": 210.0, "gLy": -400.0, "gRx": -40.0, "gRy": -200.0}, "e": "inout"},
						{"u": 1.0, "p": _guard_front("high", style), "e": "back"}]
				"wobble":  # staggers up and has to find his balance
					steps = [{"u": 0.4, "p": {"y": 30.0, "squash": 0.86, "lean": -0.2, "crouch": 36.0, "gLx": 90.0, "gLy": -80.0, "gRx": -90.0, "gRy": -80.0}, "e": "inout"},
						{"u": 0.65, "p": {"y": 0.0, "squash": 1.0, "lean": 0.22, "crouch": 10.0, "gLx": 220.0, "gLy": -300.0, "gRx": -220.0, "gRy": -300.0}, "e": "inout"},
						{"u": 0.82, "p": {"lean": -0.16, "gLx": 200.0, "gLy": -330.0, "gRx": -200.0, "gRy": -280.0}, "e": "inout"},
						{"u": 1.0, "p": _guard_front("high", style), "e": "back"}]
				_:
					steps = [{"u": 0.35, "p": {"y": 40.0, "squash": 0.8, "lean": -0.1, "crouch": 40.0, "gLx": 70.0, "gLy": -60.0, "gRx": -70.0, "gRy": -60.0, "headRot": -0.1}, "e": "inout"},
						{"u": 0.7, "p": {"y": 10.0, "squash": 0.97, "lean": 0.08, "crouch": 16.0, "headRot": 0.12}, "e": "inout"},
						{"u": 1.0, "p": _guard_front("high", style), "e": "back"}]
			P = sample(steps, t, with(_guard_front("high", style), dn))
			P.lean += sin(time * 6.0) * 0.05 * (1.0 - t)
			if rise == "wobble": P.headRot = sin(time * 7.0) * 0.25 * (1.0 - t)
			mood = "tired"
		"victory":
			P = with(_guard_front("high", style), {"gLx": 84.0, "gLy": -400.0 + sin(time * 8.0) * 10.0, "gRx": -84.0, "gRy": -400.0 + cos(time * 8.0) * 10.0, "gLz": 0.9, "gRz": 0.9})
			P.y = -absf(sin(time * 6.0)) * 12.0
			mood = "victory"
		_:
			P = _guard_front("high", style)
	var fo := {"look": gaze, "damage": 1.0 - hr}
	return {"id": id, "pose": P, "blend": blend, "mood": mood, "face": fo, "glow": glow, "alpha": alpha, "arcade": arcade_frame(o.state, o.f, o.state in ["active", "hit", "block", "cover", "parry"] or (o.state == "telegraph" and o.f >= o.dur - 3))}


static func _cue_color(cue: String) -> Color:
	match cue:
		"red": return Color("#ff3b30")
		"blue": return Color("#4fd8ff")
		"steel": return Color("#cfd8e6")
	return Color.WHITE


# ---------------------------------------------------------------- player (back view)

## Player punch shapes, written for the lead glove on screen side +1 (his right hand).
const PUNCHES := {
	"jab": {"cock": {"Lx": 96.0, "Ly": -282.0, "Lz": 1.08, "twist": -0.18, "sh": 6.0}, "contact": {"Lx": 10.0, "Ly": -610.0, "Lz": 0.66, "twist": 0.6, "lean": 0.06, "y": -50.0, "x": -26.0, "hip": 10.0},
		"follow": {"Lx": 6.0, "Ly": -625.0, "Lz": 0.62}},
	"hook": {"cock": {"Lx": 150.0, "Ly": -250.0, "Lz": 1.1, "twist": -0.35, "lean": -0.04, "sh": 8.0}, "contact": {"Lx": -6.0, "Ly": -470.0, "Lz": 0.78, "twist": 0.75, "lean": 0.08, "y": -30.0, "x": -40.0, "hip": 14.0, "crouch": 12.0},
		"follow": {"Lx": -36.0, "Ly": -462.0, "Lz": 0.8, "twist": 0.85}},
	"upper": {"cock": {"Lx": 120.0, "Ly": -170.0, "Lz": 1.15, "twist": -0.8, "lean": -0.08, "crouch": 40.0, "y": 30.0}, "contact": {"Lx": 8.0, "Ly": -620.0, "Lz": 0.72, "twist": 0.7, "lean": 0.05, "y": -70.0, "crouch": -20.0, "x": -20.0},
		"follow": {"Lx": 4.0, "Ly": -670.0, "Lz": 0.68, "y": -80.0}},
	# supers (tuning.super.levels): a whirling hook, the two-fisted hammer, the rising comet
	"spin": {"cock": {"Lx": 200.0, "Ly": -290.0, "Lz": 1.15, "twist": -1.25, "lean": -0.06, "sh": 10.0, "x": 30.0}, "contact": {"Lx": -30.0, "Ly": -470.0, "Lz": 0.78, "twist": 1.25, "lean": 0.1, "y": -30.0, "x": -70.0, "hip": 22.0, "crouch": 10.0},
		"follow": {"Lx": -80.0, "Ly": -455.0, "Lz": 0.8, "twist": 1.45}},
	"hammer": {"cock": {"Lx": 50.0, "Ly": -760.0, "Lz": 1.05, "Ox": -50.0, "Oy": -760.0, "Oz": 1.05, "crouch": -34.0, "y": -50.0, "lean": -0.14, "headY": -10.0},
		"contact": {"Lx": 18.0, "Ly": -400.0, "Lz": 0.7, "Ox": -18.0, "Oy": -400.0, "Oz": 0.7, "crouch": 56.0, "y": 46.0, "lean": 0.14},
		"follow": {"Lx": 18.0, "Ly": -360.0, "Lz": 0.72, "Ox": -18.0, "Oy": -360.0, "Oz": 0.72, "crouch": 62.0, "y": 52.0}},
	"comet": {"cock": {"Lx": 120.0, "Ly": -110.0, "Lz": 1.2, "twist": -0.95, "lean": -0.1, "crouch": 86.0, "y": 80.0}, "contact": {"Lx": 6.0, "Ly": -740.0, "Lz": 0.64, "twist": 0.85, "lean": 0.04, "y": -200.0, "crouch": -46.0, "x": -20.0},
		"follow": {"Lx": 4.0, "Ly": -800.0, "Lz": 0.6, "y": -230.0, "crouch": -50.0}},
	# 2.0 supers: the boomerang's wide sweeping arc, the meteor's jump and dive, the lighthouse beam
	# (both fists charged at the chest, then shot straight out), the lightning's low zigzag jab
	"arc": {"cock": {"Lx": 340.0, "Ly": -250.0, "Lz": 1.2, "twist": -1.45, "lean": -0.1, "sh": 12.0, "x": 50.0, "crouch": 14.0},
		"contact": {"Lx": -90.0, "Ly": -480.0, "Lz": 0.76, "twist": 1.4, "lean": 0.12, "y": -24.0, "x": -90.0, "hip": 26.0, "crouch": 6.0},
		"follow": {"Lx": -200.0, "Ly": -440.0, "Lz": 0.82, "twist": 1.6, "lean": 0.14}},
	"dive": {"cock": {"Lx": 60.0, "Ly": -720.0, "Lz": 1.0, "Ox": -60.0, "Oy": -700.0, "Oz": 1.0, "crouch": -40.0, "y": -170.0, "lean": -0.1, "headY": -12.0},
		"contact": {"Lx": 14.0, "Ly": -440.0, "Lz": 0.66, "Ox": -30.0, "Oy": -420.0, "Oz": 0.7, "crouch": 50.0, "y": 50.0, "lean": 0.16},
		"follow": {"Lx": 14.0, "Ly": -400.0, "Lz": 0.68, "Ox": -30.0, "Oy": -390.0, "Oz": 0.72, "crouch": 58.0, "y": 58.0}},
	"beam": {"cock": {"Lx": 50.0, "Ly": -230.0, "Lz": 1.3, "Ox": -50.0, "Oy": -230.0, "Oz": 1.3, "crouch": 44.0, "y": 36.0, "lean": -0.06, "sh": 14.0, "squash": 0.95},
		"contact": {"Lx": 16.0, "Ly": -560.0, "Lz": 0.58, "Ox": -16.0, "Oy": -560.0, "Oz": 0.58, "crouch": -10.0, "y": -40.0, "lean": 0.1, "squash": 1.04},
		"follow": {"Lx": 14.0, "Ly": -580.0, "Lz": 0.56, "Ox": -14.0, "Oy": -580.0, "Oz": 0.56, "y": -50.0}},
	"zig": {"cock": {"Lx": 110.0, "Ly": -200.0, "Lz": 1.12, "twist": -0.3, "crouch": 30.0, "y": 20.0, "x": 20.0},
		"contact": {"Lx": 0.0, "Ly": -400.0, "Lz": 0.72, "twist": 0.6, "lean": 0.08, "crouch": 26.0, "y": 10.0, "x": -50.0, "hip": 12.0},
		"follow": {"Lx": -6.0, "Ly": -395.0, "Lz": 0.72, "twist": 0.7}},
}


## The punch shape of blow i of a super (see tuning.super.levels).
static func super_kind(id: String, blow: int, hits: int) -> String:
	match id:
		"tornade": return "spin"
		"marteau": return "hammer"
		"comete": return "hook" if blow == 0 else "comet"
		"eternelle": return "comet" if blow == hits - 1 else ("jab" if blow % 2 == 0 else "hook")
		"toupie": return "spin"
		"volcan": return "comet"
		"tonnerre": return "hammer" if blow == hits - 1 else ("hook" if blow % 2 else "jab")
		"blizzard": return "hammer" if blow == hits - 1 else ("hook" if blow % 2 else "jab")
		"eclair": return "zig" if blow % 2 else "jab"
		"boomerang": return "arc"
		"meteore": return "dive"
		"phare": return "beam"
	return "upper" if blow == 0 else ("hook" if blow % 2 else "jab")


## Reach the defensive silhouette when the logical invulnerability starts and hold it
## to the last protected frame (not an arbitrary fraction of the clip).
static func defense_envelope(frame: int, duration: int, start: int, end: int) -> float:
	if frame < start: return curve("out3", float(frame) / maxf(1.0, start))
	if frame <= end: return 1.0
	return 1.0 - curve("inout", float(frame - end) / maxf(1.0, duration - end))


static func _guard_back() -> Dictionary:
	return base_pose("back")


static func player_target(p: Player, T: Dictionary, time: float, phase: String, memo: Dictionary, down_gauge: float) -> Dictionary:
	var P := _guard_back()
	var id := p.state
	var blend := 0.07
	var f := p.f
	match p.state:
		"idle", "block":
			if p.state == "block":
				P = lerp_pose(P, with(P, {"gLx": -30.0, "gLy": -350.0, "gRx": 30.0, "gRy": -350.0, "gLz": 1.15, "gRz": 1.15, "crouch": 12.0, "y": 10.0, "headY": 8.0}), curve("out3", clampf(float(f) / maxf(1.0, T.block.startup), 0.0, 1.0)))
				blend = 0.04
			_alive(P, time, 0.8 if p.state == "idle" else 0.3, {"sway": 0.8, "bounce": 5.0, "bounceRate": 1.6})
		"punch", "super":
			var sup := p.state == "super"
			var SL: Dictionary = T.super.levels[p.punch.level - 1] if sup else {}
			var su: int = int(SL.get("startup", T.super.startup) if sup else T.punch.startup)
			var ac: int = int(T.super.active if sup else T.punch.active)
			var hand: String = p.punch.hand
			var side := -1.0 if hand == "L" else 1.0
			var kind := super_kind(String(SL.id), 0, int(SL.hits)) if sup else ("jab" if p.punch.high else "hook")
			var K: Dictionary = PUNCHES[kind]
			var blow := 0
			var local_f := f
			if sup:
				var sp: int = int(SL.get("spacing", T.super.spacing))
				var hits: int = int(SL.hits)
				var k := f - su
				if k >= 0:
					blow = mini(hits - 1, int(k / sp))
					var since := k - blow * sp
					# Prepare the next hand in the latter half of the inter-blow gap.
					var prep := mini(su, maxi(1, sp - ac))
					if blow < hits - 1 and since >= sp - prep:
						blow += 1
						local_f = su - (sp - since)
					else: local_f = su + since
				hand = "R" if blow % 2 == 0 else "L"
				side = -1.0 if hand == "L" else 1.0
				kind = super_kind(String(SL.id), blow, hits)
				K = PUNCHES[kind]
			id = "%s:%s:%s:%d" % [p.state, kind, hand, blow]
			var start := _guard_back()
			var cock := resolve(K.cock, side, hand)
			var contact := resolve(K.contact, side, hand)
			if local_f < su:
				# anticipation: pull back, then explode toward the target, contact on the impact frame
				P = sample([{"u": 0.45, "p": cock, "e": "out"}, {"u": 1.0, "p": contact, "e": "in"}], float(local_f) / su, start)
				if sup and blow == 0 and kind != "hammer": P = sample([{"u": 0.7, "p": with(cock, {"crouch": 50.0, "y": 40.0}), "e": "out3"}, {"u": 1.0, "p": contact, "e": "in"}], float(local_f) / su, start)
				if kind == "spin": P.twist += sin(time * 40.0) * 0.1  # the whirl never stops
			elif local_f < su + ac:
				P = sample([{"u": 1.0, "p": resolve(K.follow, side, hand), "e": "out"}], float(local_f - su) / maxf(1, ac), with(start, contact))
			else:
				var rest := maxf(1.0, (p.dur if not sup else su + ac + int(T.super.recovery)) - su - ac)
				P = sample([{"u": 0.18, "p": with(contact, resolve(K.follow, side, hand)), "e": "out"}, {"u": 1.0, "p": start, "e": "out3"}], clampf(float(local_f - su - ac) / rest, 0.0, 1.0), with(with(start, contact), resolve(K.follow, side, hand)))
			blend = 0.02
		"dodge":
			var sd := -1.0 if p.dodge_dir == "L" else 1.0
			var u := float(f) / maxf(1, p.dur)
			var evade := defense_envelope(f, p.dur, int(T.dodge.invulnFrom), int(T.dodge.invulnTo))
			P = lerp_pose(_guard_back(), with(_guard_back(), {"x": sd * 245.0, "lean": sd * 0.30, "headX": sd * 28.0, "y": 25.0, "hip": sd * 30.0, "crouch": 18.0, "gLx": -74.0 + sd * 32.0, "gRx": 74.0 + sd * 32.0, "gLy": -320.0, "gRy": -320.0}), evade)
			blend = 0.02
			if T.get("soapOn", false):
				# on soap the dodge keeps going: further, arms out like a tightrope walker, and a slow,
				# wobbly way back
				var slide := sin(PI * clampf(u * 1.2, 0.0, 1.0))
				P.x += sd * 110.0 * slide
				P.lean += sd * 0.08 * slide + sin(time * 14.0) * 0.05 * slide
				P.gLx += -60.0 * slide
				P.gRx += 60.0 * slide
				P.gLy += 40.0 * sin(time * 16.0) * slide
				P.gRy += 40.0 * cos(time * 16.0) * slide
		"slip":
			# a skid out of control: shoots off to the side, arms windmilling, nearly falls, and
			# scrambles back
			var sd2 := -1.0 if p.dodge_dir == "L" else 1.0
			var u2 := float(f) / maxf(1, p.dur)
			var go := sin(PI * clampf(u2 * 1.1, 0.0, 1.0))
			var w := time * 18.0
			P = with(_guard_back(), {"x": sd2 * 380.0 * go, "y": 40.0 * go + absf(sin(time * 11.0)) * 16.0 * go, "lean": sd2 * (0.42 * go + sin(time * 9.0) * 0.1 * go),
				"headX": -sd2 * 30.0 * go, "headRot": -sd2 * 0.2 * go, "crouch": 26.0 * go,
				"gLx": -74.0 - 150.0 * go + 70.0 * cos(w) * go, "gLy": -300.0 - 120.0 * go + 90.0 * sin(w) * go,
				"gRx": 74.0 + 150.0 * go + 70.0 * cos(w + 2.0) * go, "gRy": -300.0 - 120.0 * go + 90.0 * sin(w + 2.0) * go})
			blend = 0.03
		"duck":
			var evade := defense_envelope(f, p.dur, int(T.duck.invulnFrom), int(T.duck.invulnTo))
			P = lerp_pose(_guard_back(), with(_guard_back(), {"y": 165.0, "crouch": 42.0, "gLx": -44.0, "gLy": -330.0, "gRx": 44.0, "gRy": -330.0, "headY": 18.0, "squash": 0.92}), evade)
			blend = 0.02
		"hit":
			var kind: String = memo.get("pHit", "head")
			var dir: float = memo.get("pHitDir", 1.0)
			id = "hit:" + kind + str(memo.get("pHitN", 0))
			match kind:
				"body": P = with(P, {"crouch": 34.0, "y": 30.0, "squash": 0.94, "gLx": -50.0, "gLy": -230.0, "gRx": 50.0, "gRy": -230.0, "headY": 16.0, "x": dir * 20.0})
				"jaw": P = with(P, {"y": -20.0, "headY": -26.0, "headRot": dir * 0.12, "lean": dir * 0.06, "gLx": -120.0, "gLy": -260.0, "gRx": 120.0, "gRy": -260.0})
				_: P = with(P, {"headX": dir * 34.0, "headRot": dir * 0.3, "lean": dir * 0.1, "x": dir * 40.0, "y": 16.0, "gLx": -110.0, "gLy": -270.0, "gRx": 110.0, "gRy": -270.0})
			P = lerp_pose(P, _guard_back(), curve("out", clampf((float(f) / maxf(1.0, p.dur) - 0.44) / 0.56, 0.0, 1.0)))
			blend = 0.02
		"recoil":
			var u := float(f) / maxf(1, p.dur)
			P = lerp_pose(with(_guard_back(), {"gLx": -118.0, "gLy": -240.0, "gRx": 118.0, "gRy": -240.0, "y": 26.0, "lean": 0.07, "headY": 10.0}), _guard_back(), curve("inout", u))
			P.x += sin(f * 1.3) * 10.0 * (1.0 - u)
			blend = 0.02
		"down", "ko":
			var u := clampf(f / 40.0, 0.0, 1.0)
			P = sample([{"u": 1.0, "p": {"y": 360.0, "lean": 0.2, "gLx": -120.0, "gLy": -200.0, "gRx": 120.0, "gRy": -200.0, "headY": 20.0}, "e": "in"}], u, _guard_back())
			if phase == "count" and down_gauge > 0.0:
				# struggling up: rises with the mashing gauge, shaking
				P.y = lerpf(360.0, 60.0, clampf(down_gauge, 0.0, 1.0))
				P.lean = 0.2 * (1.0 - down_gauge) + sin(time * 20.0) * 0.03 * down_gauge
		"victory":
			P = with(P, {"gLx": -90.0, "gLy": -450.0 + sin(time * 8.0) * 12.0, "gRx": 90.0, "gRy": -450.0 + cos(time * 8.0) * 12.0})
			P.y = -absf(sin(time * 6.0)) * 14.0
	if p.winded and p.state == "idle":
		P.gLy += 48.0
		P.gRy += 48.0
		P.crouch += 18.0
		P.sh -= 9.0
	if phase == "count" and p.state != "down" and p.state != "ko":
		# the opponent is on the floor: step aside so he stays in view, guard lowered
		P.x = -300.0
		P.y += 30.0
		P.lean = -0.06
		P.gLy = -240.0
		P.gRy = -240.0
	if phase == "roundBreak":
		P.gLy = -230.0
		P.gRy = -230.0
	# the arm lock: the dead arm hangs, the body sags to that side; in its last frames it shakes and
	# comes back up (the recovery)
	if p.lock > 0 and not p.state in ["down", "ko", "victory"]:
		var sd := -1.0 if p.lock_hand == "L" else 1.0
		var g := "gL" if p.lock_hand == "L" else "gR"
		var k := 1.0 if p.lock > 40 else float(p.lock) / 40.0
		P[g + "x"] = float(P.get(g + "x", 0.0)) + sd * 110.0 * k + sin(time * 50.0) * 20.0 * (1.0 - k) * (1.0 if p.lock < 40 else 0.0)
		P[g + "y"] = float(P.get(g + "y", 0.0)) + 150.0 * k + sin(time * 3.0) * 10.0 * k
		P[g + "z"] = lerpf(float(P.get(g + "z", 1.0)), 0.82, k)  # hanging back, away from the camera
		P.lean = float(P.get("lean", 0.0)) + sd * 0.08 * k
		P.headX = float(P.get("headX", 0.0)) + sd * 16.0 * k
		P.headRot = float(P.get("headRot", 0.0)) + sd * 0.06 * k
		if memo.get("lockShake", 0.0) > 0.0: P[g + "x"] += sin(time * 70.0) * 26.0 * float(memo.lockShake)
	return {"id": id, "pose": P, "blend": blend, "mood": "focus", "face": {}, "arcade": arcade_frame(p.state, p.f, p.state in ["punch", "super", "dodge", "duck", "block", "hit", "recoil"])}
