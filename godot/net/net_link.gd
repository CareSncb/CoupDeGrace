class_name NetLink
extends Node
## The link to a friend for an online duel, through the relay (server/relay.mjs or server/worker.js).
##
## Lockstep with input delay: the duel (core/duel.gd) has no randomness, so both machines only
## exchange their buttons. The input read on frame f is played on frame f + delay on both sides;
## a frame is simulated only once both inputs for it are known (a slow link briefly stalls the
## fight instead of letting the two machines drift apart). Every 120 frames each side sends a
## fingerprint of its state, to catch a desync.
##
## States: idle, connecting, waiting (alone in the room), ready (both here, playing), closed, error.

signal started              # the friend is here: index is known, the duel can begin
signal message(msg: Dictionary)  # anything that is not an input or a fingerprint (hello, rematch...)
signal ended(reason: String)    # left, full, lost, desync, error

const BITS := {"left": 1, "right": 2, "down": 4, "up": 8, "duck": 16, "punchL": 32, "punchR": 64, "super": 128}
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"  # no 0/O or 1/I to misread

var relay := ""
var code := ""
var state := "idle"
var index := 0              # 0 or 1: which boxer is ours in the Duel
var delay := 3
var local := {}             # frame -> input bits
var remote := {}            # frame -> input bits
var hashes := {}            # frame -> our fingerprint, waiting for theirs
var stalled := 0.0          # seconds the fight has waited for the friend's inputs
var _ws := WebSocketPeer.new()


## A fresh room code.
static func new_code() -> String:
	var s := ""
	for i in 4: s += CODE_CHARS[randi() % CODE_CHARS.length()]
	return s


static func pack(inp: Dictionary) -> int:
	var b := 0
	for k in BITS:
		if inp.get(k, false): b |= int(BITS[k])
	return b


static func unpack(b: int) -> Dictionary:
	var inp := {}
	for k in BITS:
		if b & int(BITS[k]): inp[k] = true
	return inp


## Opens the room code on the relay.
func open(relay_url: String, room: String) -> void:
	relay = relay_url
	code = room.to_upper()
	local = {}; remote = {}; hashes = {}
	stalled = 0.0
	_ws = WebSocketPeer.new()
	var err := _ws.connect_to_url(relay.trim_suffix("/") + "/room/" + code)
	state = "connecting" if err == OK else "error"
	if err != OK: ended.emit("error")


func close() -> void:
	if state != "closed": _ws.close()
	state = "closed"


func send(msg: Dictionary) -> void:
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN: _ws.send_text(JSON.stringify(msg))


## Records our input for frame f (played there on both machines) and sends it.
func push_local(f: int, inp: Dictionary) -> void:
	var b := pack(inp)
	local[f] = b
	send({"t": "i", "f": f, "b": b})


## Whether both inputs for frame f are known (the first delay frames are empty on both sides).
func ready_for(f: int) -> bool:
	return f < delay or (local.has(f) and remote.has(f))


## The two inputs of frame f, in boxer order [0, 1], then forgets them.
func inputs_for(f: int) -> Array:
	var mine := unpack(int(local.get(f, 0)))
	var theirs := unpack(int(remote.get(f, 0)))
	local.erase(f); remote.erase(f)
	return [mine, theirs] if index == 0 else [theirs, mine]


## Sends our fingerprint for frame f; a different one from the friend ends the duel.
func check(f: int, h: int) -> void:
	if remote.has("h%d" % f):
		if int(remote["h%d" % f]) != h: _end("desync")
		remote.erase("h%d" % f)
	else:
		hashes[f] = h
	send({"t": "h", "f": f, "h": h})


func _process(_dt: float) -> void:
	if state == "idle" or state == "closed": return
	_ws.poll()
	var st := _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN and state == "connecting": state = "waiting"
	while _ws.get_available_packet_count() > 0:
		var txt := _ws.get_packet().get_string_from_utf8()
		var msg = JSON.parse_string(txt)
		if typeof(msg) != TYPE_DICTIONARY: continue
		_on_message(msg)
	if st == WebSocketPeer.STATE_CLOSED and state != "closed":
		# the relay names the reason in its close frame (left, full)
		var why := _ws.get_close_reason()
		if why == "left" or why == "full": _end(why)
		else: _end("lost" if state == "ready" else "error")


func _on_message(msg: Dictionary) -> void:
	match String(msg.get("t", "")):
		"start":
			index = int(msg.you)
			state = "ready"
			started.emit()
		"i":
			remote[int(msg.f)] = int(msg.b)
		"h":
			var f := int(msg.f)
			if hashes.has(f):
				if int(hashes[f]) != int(msg.h): _end("desync")
				hashes.erase(f)
			else:
				remote["h%d" % f] = int(msg.h)
		"left": _end("left")
		"full": _end("full")
		_: message.emit(msg)


func _end(reason: String) -> void:
	if state == "closed": return
	state = "closed"
	_ws.close()
	ended.emit(reason)
