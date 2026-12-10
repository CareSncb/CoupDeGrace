extends Node
## Music, sound effects and the crowd (autoload "Sound"). Every sound is original, synthesised
## by tools/make-audio.mjs into res://audio (sfx/*.wav, music/*.wav with loop points).
## Render-only: it reads fight events and never changes the fight.

const SFX_DIR := "res://audio/sfx/"
const MUSIC_DIR := "res://audio/music/"
const VOICES := 14

var _sfx := {}            # id -> AudioStream
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_old: AudioStreamPlayer
var _music_id := ""
var _crowd: AudioStreamPlayer
var _crowd_target := -80.0
var _duck := 0.0          # music ducked (pause, cut-in)
var music_db := -4.0
var sfx_db := 0.0
var _last := {}           # id -> time played (avoids stacking the same sound in one frame)


## Tracks whether the player uses touch or keys / pad, for the on-screen hints (GameData.touch_ui).
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch: GameData.touched = true
	elif (e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed(): GameData.touched = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music_old = AudioStreamPlayer.new()
	_crowd = AudioStreamPlayer.new()
	for p in [_music, _music_old, _crowd]: add_child(p)
	var c := _load(SFX_DIR + "crowd.wav")
	if c:
		_crowd.stream = c
		_crowd.volume_db = -80.0


func _load(path: String) -> AudioStream:
	return load(path) as AudioStream if ResourceLoader.exists(path) else null


## Plays a sound effect. vol in dB, pitch as a ratio; a little random pitch keeps repeats alive.
func play(id: String, vol := 0.0, pitch := 1.0, vary := 0.05) -> void:
	var now := Time.get_ticks_msec()
	if _last.get(id, -1000) > now - 25: return
	_last[id] = now
	if not _sfx.has(id): _sfx[id] = _load(SFX_DIR + id + ".wav")
	var s: AudioStream = _sfx[id]
	if s == null: return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = s
	p.volume_db = vol + sfx_db
	p.pitch_scale = pitch * (1.0 + randf_range(-vary, vary))
	p.play()


## Starts a music (title, story, fight, victory, defeat, champion); crossfades from the current one.
func music(id: String) -> void:
	if id == _music_id: return
	_music_id = id
	var s := _load(MUSIC_DIR + id + ".wav")
	var old := _music
	_music = _music_old
	_music_old = old
	_music.stream = s
	_music.volume_db = -30.0
	if s: _music.play()


## The fight theme for an opponent: the bosses share an epic one, the others their circuit's
## (fight_<circuit>), and the first theme when a circuit has none.
func fight_theme(d: Dictionary) -> String:
	if d.get("champion", false) or d.get("legend", false) or d.get("boss", false) or String(d.get("id", "")) == "rex": return "fight_boss"
	var id := "fight_" + String(d.get("circuit", ""))
	return id if ResourceLoader.exists(MUSIC_DIR + id + ".wav") else "fight"


func stop_music() -> void:
	_music_id = ""
	var old := _music
	_music = _music_old
	_music_old = old
	_music.stop()


## Crowd bed loudness, 0 (calm) .. 1 (roaring); -1 silences it.
func crowd(level: float) -> void:
	if _crowd.stream == null: return
	if level < 0.0:
		_crowd_target = -80.0
		return
	if not _crowd.playing: _crowd.play()
	_crowd_target = lerpf(-24.0, -8.0, clampf(level, 0.0, 1.0))


func pause_fight(on: bool) -> void:
	_duck = 1.0 if on else 0.0
	if on: crowd(-1.0)


func _process(dt: float) -> void:
	var target := music_db - 14.0 * _duck
	_music.volume_db = move_toward(_music.volume_db, target, dt * 40.0)
	if _music_old.playing:
		_music_old.volume_db = move_toward(_music_old.volume_db, -60.0, dt * 50.0)
		if _music_old.volume_db <= -59.0: _music_old.stop()
	_crowd.volume_db = move_toward(_crowd.volume_db, _crowd_target, dt * 20.0)
	if _crowd_target <= -79.0 and _crowd.volume_db <= -79.0 and _crowd.playing: _crowd.stop()


# ---------------------------------------------------------------- fight events

## Each fight event gets its sound. m: the Match (for the opponent's cue sounds).
func fight_event(e: Dictionary, m) -> void:
	match e.type:
		"punch":
			play("whoosh", -6.0, 1.1)
			if m.player.on_fire(): play({"glace": "ice_freeze", "foudre": "cue_zap"}.get(m.player.element, "fire_whoosh"), -6.0)
		"move": play("step", -9.0)
		"super":
			play({"glace": "super_ice", "foudre": "super_zap"}.get(m.player.element, "super_cutin"), 0.0, 1.0, 0.0)
			play("voice_effort", -4.0)
		"oppSlide": play("slide_long", -7.0)
		"oppSlip": play("slip", -3.0); play("splash", -5.0); play("crowd_laugh", -6.0)
		"hit":
			if e.by == "player":
				if e.super: play("super_hit", 0.0, 1.0, 0.0); play("crowd_roar", -2.0)
				elif e.get("counter", false): play("punch_counter", 0.0); play("crowd_ooh", -6.0)
				elif e.get("armor", false): play("clank", -4.0)
				elif e.get("fire", false): play({"glace": "punch_ice", "foudre": "punch_zap"}.get(m.player.element, "punch_fire"), -1.0)
				elif e.get("riposte", false) or int(e.get("combo", 0)) >= 3: play("punch_heavy", -2.0)
				elif e.high: play("punch_face", -3.0)
				else: play("punch_body", -3.0)
				if e.get("weak", false): play("weak_spot", -3.0)
			else:
				play("punch_heavy" if float(e.dmg) > 12.0 else "punch_hurt", -1.0, 0.85)
				play("grunt", -6.0)
		"blocked": play("block", -3.0)
		"whiff": play("whoosh", -9.0, 0.8)
		"dodge":
			play("whoosh_big", -5.0, 0.9)
			if e.get("perfect", false): play("perfect", -4.0, 1.0, 0.0)
		"taunt": play("crowd_laugh", -10.0)
		"frost": play("ice_freeze", -7.0)
		"shock": play("zap_shock", -2.0); play("crowd_ooh", -7.0)
		"armLock": play("arm_lock", 0.0, 1.0, 0.0); play("crowd_ooh", -4.0)
		"armFree": play("arm_free", -3.0, 1.0, 0.0)
		"armShake": play("arm_shake", -8.0)
		"rage": play("rage", -2.0, 1.0, 0.0)
		"combo": play("whoosh_big", -6.0, 1.2)
		"readYou": play("whistle", -6.0, 1.15)
		"slip": play("slip", -3.0); play("windmill", -5.0); play("voice_oops", -6.0)
		"slide": play("slide_long", -8.0)
		"intro": play("crowd_cheer", -6.0)
		"stunned": play("dizzy", -5.0)
		"weakSpot": play("crowd_ooh", -4.0)
		"parried": play("parry", -3.0)
		"parryStance": play("cue_glass", -8.0)
		"armor": play("clank", -4.0); play("voice_effort", -5.0)
		"armorBroken": play("glass_break", -2.0); play("crowd_roar", -5.0)
		"drain": play("drain", -4.0)
		"lightsOut": play("lights_out", -3.0)
		"lightsOn": play("lights_on", -4.0)
		"knockdown": play("knockdown", 0.0); play("crowd_roar", -1.0)
		"count": play("count", -4.0)
		"getup": play("crowd_cheer", -6.0)
		"recover": play("heal", -8.0, 1.0 + float(e.get("total", 0)) / 40.0, 0.0)
		"bell": play("bell" if e.get("start", false) else "bell3", -2.0, 1.0, 0.0)
		"matchEnd": play("crowd_roar", -2.0); play("voice_win" if String(e.get("winner", "")) == "player" else "voice_lose", -3.0, 1.0, 0.0)
		"gag": play("gag_" + String(e.get("id", "")), -2.0, 1.0, 0.0); play("crowd_laugh", -6.0)
		"gagEnd": play("whistle", -5.0)
		"healBroken", "crash": play("crowd_ooh", -5.0)
		"telegraph":
			if e.get("feint", false) and m.def.get("feintsSilent", false): return
			var mv: Dictionary = {}
			for x in m.def.moves:
				if x is Dictionary and x.get("id") == e.get("move"): mv = x
			if m.def.moves is Dictionary: mv = m.def.moves.get(e.get("move"), {})
			play("cue_" + String(mv.get("sound", "tick")), -5.0, 1.0, 0.0)
