class_name Player
extends RefCounted
## The player's fighter: a frame-based state machine with an input buffer. Port of src/core/player.js.
## States: idle, block, punch, super, dodge, duck, recoil (punch blocked), hit, down, ko, victory.

var t: Dictionary
var rhythm_mode := false
var health: float
var stamina: float
var winded := false
var rest := 0
var last_high = null
var meter: float = 0.0
## The super punch equipped (1-based index in tuning.super.levels).
var super_level := 1
var knockdowns := 0
## The soap ring: dodges the same way in a row, their side, frames since the last one.
var soap_run := 0
var soap_dir := ""
var soap_gap := 0
## Punches blocked in a row (duel: the guard breaks after tuning.duel.guardCrush).
var blocks := 0

var state := "idle"
var f := 0
var dur := 0
var buffer = null  # Dictionary or null
var buf_age := 0
var punch = null  # Dictionary or null
var landed := false
var dodge_dir := "L"
var riposte := 0
var chill := 0
var lock := 0           # a paralysed arm (the final boss's arm lock): frames left
var lock_hand := "L"
var element := "feu"    # the lit arrow's element (tuning.elements)
var block_held := false
var up_held := false


func _init(tuning: Dictionary) -> void:
	t = tuning
	health = float(t.player.health)
	reset_state()


## Clears the action state, keeps health and meter.
func reset_state() -> void:
	reset_pace()
	state = "idle"; f = 0; dur = 0
	buffer = null; buf_age = 0
	punch = null; landed = false
	dodge_dir = "L"; riposte = 0; chill = 0
	lock = 0; lock_hand = "L"
	block_held = false; up_held = false


func reset_pace() -> void:
	stamina = float(t.stamina.max)
	winded = false; rest = 0; last_high = null


## Solo matches only. Use active steps, never display time or hit-stop.
func pace(events: Array) -> void:
	var S: Dictionary = t.stamina
	if state == "punch" and f == 0:
		var cost := float(S.punch) + (float(S.repeat) if last_high == punch.high else 0.0)
		last_high = punch.high
		rest = int(S.delay)
		if not winded and stamina < cost:
			winded = true
			events.append({"type": "winded"})
		punch["tired"] = winded
		stamina = maxf(0.0, stamina - cost)
	elif rest > 0:
		rest -= 1
	else:
		last_high = null
		stamina = minf(float(S.max), stamina + float(S.regen))
		if stamina >= float(S.recoverAt): winded = false


func set_state(s: String, d: int = 0) -> void:
	state = s; f = 0; dur = d


## Full super charges available.
func charges() -> int:
	return int(floor(meter / t.meter.perCharge))


## The arrow is full: gloves on fire, punches hit harder.
func on_fire() -> bool:
	return meter >= float(t.meter.perCharge) * float(t.meter.charges)


func add_meter(n: float) -> void:
	meter = maxf(0.0, minf(t.meter.perCharge * t.meter.charges, meter + n))


## Records this frame's input. Pressed actions go to the buffer (the latest wins).
## frozen: during hit-stop the buffer does not age.
func read_input(inp: Dictionary, frozen: bool = false) -> void:
	block_held = inp.get("down", false)
	up_held = inp.get("up", false)
	var a = null
	if inp.get("punchL", false): a = {"type": "punch", "hand": "L"}
	if inp.get("punchR", false): a = {"type": "punch", "hand": "R"}
	if a != null and lock > 0 and a.hand == lock_hand:
		# the paralysed arm does not answer; hammering its button shakes it free sooner
		lock = maxi(1, lock - int(t.lock.shake)); a = null
	if inp.get("super", false) and charges() >= 1: a = {"type": "super", "hand": "R"}
	if inp.get("duck", false): a = {"type": "duck"}
	if inp.get("left", false): a = {"type": "dodge", "dir": "L"}
	if inp.get("right", false): a = {"type": "dodge", "dir": "R"}
	if buffer != null and buffer.type in ["duck", "dodge"] and a != null and a.type in ["punch", "super"]:
		a = null
	if a != null:
		if a.type == "punch" or a.type == "super":
			a["high"] = up_held
		buffer = a
		buf_age = 0
	elif buffer != null and not frozen:
		buf_age += 1
		if buf_age > t.bufferFrames:
			buffer = null


## Earliest attack cancel after a confirmed evade; soap still lengthens the slide.
func attack_cancel_frame() -> int:
	if state == "dodge":
		return (mini(int(t.dodge.punchCancelFrom), int(t.counter.quickDodge)) if rhythm_mode and riposte > 0 else int(t.dodge.punchCancelFrom)) + (int(t.soap.slide) if t.get("soapOn", false) else 0)
	if state == "duck":
		return mini(int(t.duck.invulnTo), int(t.counter.quickDuck)) if rhythm_mode and riposte > 0 else int(t.duck.invulnTo)
	return dur if state == "slip" else 0


## Whether the buffered action can start now.
func can_start(a: Dictionary) -> bool:
	var attack: bool = a.type == "punch" or a.type == "super"
	if a.type == "super" and charges() < 1: return false
	if state == "idle" or state == "block": return true
	if state == "punch":
		var rec: int = int(t.punch.startup + t.punch.active)
		if f < rec: return false
		if not attack: return true  # a dodge always cancels the recovery, landed or not
		return landed and f >= rec + t.punch.chainFrom
	if state == "dodge": return f >= (attack_cancel_frame() if attack else int(t.dodge.chainFrom) + (int(t.soap.slide) if t.get("soapOn", false) else 0))
	if state == "duck": return f >= (attack_cancel_frame() if attack else int(t.duck.chainFrom))
	if state == "recoil": return not attack and f >= int(t.punch.recoilDodgeFrom)
	return false


func start(a: Dictionary, events: Array) -> void:
	if a.type == "punch":
		set_state("punch", int(t.punch.startup + t.punch.active + t.punch.recovery + (t.punch.chillRecovery if chill > 0 else 0)))
		punch = {"hand": a.hand, "high": a.high, "super": false}
		landed = false
		events.append({"type": "punch", "hand": a.hand, "high": a.high})
	elif a.type == "super":
		var levels: Array = t.super.levels
		var level: int = clampi(super_level, 1, levels.size())
		var L: Dictionary = levels[level - 1]
		meter -= t.meter.perCharge
		if rhythm_mode: riposte = 0
		var hits: int = int(L.hits)
		set_state("super", int(super_startup(L) + (hits - 1) * super_spacing(L) + t.super.active + t.super.recovery))
		punch = {"hand": "R", "high": a.high, "super": true, "level": level}
		landed = false
		events.append({"type": "super", "high": a.high, "level": level, "id": L.id, "name": L.name})
	elif a.type == "dodge":
		if rhythm_mode: riposte = 0
		set_state("dodge", int(t.dodge.total) + (int(t.soap.slide) if t.get("soapOn", false) else 0))
		dodge_dir = a.dir
		events.append({"type": "move", "kind": "dodge" + a.dir})
		if t.get("soapOn", false): soap_dodge(a.dir, events)
	elif a.type == "duck":
		if rhythm_mode: riposte = 0
		set_state("duck", int(t.duck.total))
		events.append({"type": "move", "kind": "duck"})


## Frames before the first blow and between blows of a super (its own, or the defaults).
func super_startup(L: Dictionary) -> int:
	return int(L.get("startup", t.super.startup))


func super_spacing(L: Dictionary) -> int:
	return int(L.get("spacing", t.super.spacing))


## The soap ring: the same dodge again and again builds up speed. The second one in a row warns,
## the third skids: the attack is still avoided, but you flail for a while.
func soap_dodge(dir: String, events: Array) -> void:
	var S: Dictionary = t.soap
	soap_run = soap_run + 1 if dir == soap_dir and soap_gap <= int(S.window) else 1
	soap_dir = dir; soap_gap = 0
	if soap_run >= int(S.slipAt):
		set_state("slip", int(S.slipFrames)); soap_run = 0
		events.append({"type": "slip", "dir": dir})
	else:
		events.append({"type": "slide", "dir": dir, "warn": soap_run == int(S.warnAt)})


func to_idle() -> void:
	set_state("block" if block_held else "idle")


## Advances one frame. Returns the punch reaching its impact frame this frame, or null.
func tick(events: Array):
	f += 1
	if riposte > 0: riposte -= 1
	if chill > 0: chill -= 1
	if lock > 0: lock -= 1
	if t.get("soapOn", false) and state != "dodge" and state != "slip": soap_gap += 1
	var impact = null
	match state:
		"punch":
			if f == int(t.punch.startup): impact = punch
			if f >= dur: to_idle()
		"super":
			# each blow of the storm alternates hands
			var L: Dictionary = t.super.levels[punch.level - 1]
			var k: int = f - super_startup(L)
			var hits: int = int(L.hits)
			var sp: int = super_spacing(L)
			if k >= 0 and k % sp == 0 and k / sp < hits:
				var i: int = k / sp
				impact = punch.duplicate()
				impact["hand"] = "L" if i % 2 else "R"
				impact["blow"] = i
			if f >= dur: to_idle()
		"dodge", "duck", "hit", "recoil", "slip":
			if f >= dur: to_idle()
		"block":
			if not block_held: to_idle()
		"idle":
			if block_held: set_state("block")
	if buffer != null and can_start(buffer):
		start(buffer, events)
		buffer = null
	return impact


## The defense active this frame ("" = none).
func defense() -> String:
	if (state == "dodge" or state == "slip") and f >= t.dodge.invulnFrom and f <= t.dodge.invulnTo: return "dodge" + dodge_dir
	if state == "duck" and f >= t.duck.invulnFrom and f <= t.duck.invulnTo: return "duck"
	if state == "block" and f >= t.block.startup: return "block"
	return ""


## True when caught mid-attack (takes extra damage).
func committed() -> bool:
	return state == "punch" or state == "super" or state == "recoil"
