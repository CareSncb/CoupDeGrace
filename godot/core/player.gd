class_name Player
extends RefCounted
## The player's fighter: a frame-based state machine with an input buffer. Port of src/core/player.js.
## States: idle, block, punch, super, dodge, duck, recoil (punch blocked), hit, down, ko, victory.

var t: Dictionary
var health: float
var stamina: float
var meter: float = 0.0
var knockdowns := 0

var state := "idle"
var f := 0
var dur := 0
var buffer = null  # Dictionary or null
var buf_age := 0
var punch = null  # Dictionary or null
var landed := false
var dodge_dir := "L"
var winded := 0
var rest_frames := 0
var riposte := 0
var chill := 0
var block_held := false
var up_held := false


func _init(tuning: Dictionary) -> void:
	t = tuning
	health = float(t.player.health)
	stamina = float(t.stamina.max)
	reset_state()


## Clears the action state, keeps health, stamina and meter.
func reset_state() -> void:
	state = "idle"; f = 0; dur = 0
	buffer = null; buf_age = 0
	punch = null; landed = false
	dodge_dir = "L"; winded = 0; rest_frames = 0; riposte = 0; chill = 0
	block_held = false; up_held = false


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


func spend_stamina(n: float, events: Array) -> void:
	stamina = maxf(0.0, stamina - n)
	if stamina == 0 and winded == 0:
		winded = int(t.stamina.windedFrames)
		events.append({"type": "winded"})


## Records this frame's input. Pressed actions go to the buffer (the latest wins).
## frozen: during hit-stop the buffer does not age.
func read_input(inp: Dictionary, frozen: bool = false) -> void:
	block_held = inp.get("down", false)
	up_held = inp.get("up", false)
	var a = null
	if inp.get("punchL", false): a = {"type": "punch", "hand": "L"}
	if inp.get("punchR", false): a = {"type": "punch", "hand": "R"}
	if inp.get("super", false): a = {"type": "super", "hand": "R"}
	if inp.get("duck", false): a = {"type": "duck"}
	if inp.get("left", false): a = {"type": "dodge", "dir": "L"}
	if inp.get("right", false): a = {"type": "dodge", "dir": "R"}
	if a != null:
		if a.type == "punch" or a.type == "super":
			a["high"] = up_held
		buffer = a
		buf_age = 0
	elif buffer != null and not frozen:
		buf_age += 1
		if buf_age > t.bufferFrames:
			buffer = null


## Whether the buffered action can start now.
func can_start(a: Dictionary) -> bool:
	var attack: bool = a.type == "punch" or a.type == "super"
	if attack and winded > 0: return false
	if a.type == "super" and charges() < 1: return false
	if state == "idle" or state == "block": return true
	if state == "punch":
		var rec: int = int(t.punch.startup + t.punch.active)
		if f < rec or not landed: return false
		return not attack or f >= rec + t.punch.chainFrom
	if state == "dodge": return attack and f >= t.dodge.punchCancelFrom
	if state == "duck": return attack and f >= t.duck.invulnTo
	return false


func start(a: Dictionary, events: Array) -> void:
	if a.type == "punch":
		set_state("punch", int(t.punch.startup + t.punch.active + t.punch.recovery + (t.punch.chillRecovery if chill > 0 else 0)))
		punch = {"hand": a.hand, "high": a.high, "super": false}
		landed = false
		events.append({"type": "punch", "hand": a.hand, "high": a.high})
	elif a.type == "super":
		var levels: Array = t.super.levels
		var level: int = mini(charges(), levels.size())
		meter -= level * t.meter.perCharge
		var hits: int = int(levels[level - 1].hits)
		set_state("super", int(t.super.startup + (hits - 1) * t.super.spacing + t.super.active + t.super.recovery))
		punch = {"hand": "R", "high": a.high, "super": true, "level": level}
		landed = false
		events.append({"type": "super", "high": a.high, "level": level, "name": levels[level - 1].name})
	elif a.type == "dodge":
		set_state("dodge", int(t.dodge.total))
		dodge_dir = a.dir
		events.append({"type": "move", "kind": "dodge" + a.dir})
	elif a.type == "duck":
		set_state("duck", int(t.duck.total))
		events.append({"type": "move", "kind": "duck"})


func to_idle() -> void:
	set_state("block" if block_held else "idle")


## Advances one frame. Returns the punch reaching its impact frame this frame, or null.
func tick(events: Array):
	f += 1
	if riposte > 0: riposte -= 1
	if chill > 0: chill -= 1
	if winded > 0:
		winded -= 1
		if winded == 0:
			stamina = maxf(stamina, t.stamina.windedRefill)
	var resting := not ["punch", "super", "recoil"].has(state)
	rest_frames = rest_frames + 1 if resting else 0
	if rest_frames > t.stamina.regenDelay and winded == 0:
		stamina = minf(t.stamina.max, stamina + t.stamina.regenPerFrame)
	var impact = null
	match state:
		"punch":
			if f == int(t.punch.startup): impact = punch
			if f >= dur: to_idle()
		"super":
			# each blow of the storm alternates hands
			var k: int = f - int(t.super.startup)
			var hits: int = int(t.super.levels[punch.level - 1].hits)
			var sp: int = int(t.super.spacing)
			if k >= 0 and k % sp == 0 and k / sp < hits:
				var i: int = k / sp
				impact = punch.duplicate()
				impact["hand"] = "L" if i % 2 else "R"
				impact["blow"] = i
			if f >= dur: to_idle()
		"dodge", "duck", "hit", "recoil":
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
	if state == "dodge" and f >= t.dodge.invulnFrom and f <= t.dodge.invulnTo: return "dodge" + dodge_dir
	if state == "duck" and f >= t.duck.invulnFrom and f <= t.duck.invulnTo: return "duck"
	if state == "block" and f >= t.block.startup: return "block"
	return ""


## True when caught mid-attack (takes extra damage).
func committed() -> bool:
	return state == "punch" or state == "super" or state == "recoil"
