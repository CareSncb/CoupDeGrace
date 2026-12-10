class_name GameData
extends RefCounted
## Loads the game data (JSON in res://data, exported from the web version by tools/export-data.mjs).

static var _cache := {}
## The opponent chosen in the menu for the next fight, and the last one fought (menu cursor).
static var next_opp := ""
static var last_opp := ""
## Story mode: whether the next fight belongs to the story, and how it ended ("win" / "lose").
static var story_fight := false
static var story_result := ""
## Last input was a finger (no keyboard or pad hints then). Phones and tablets always count as touch.
static var touched := false


static func touch_ui() -> bool:
	return touched or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") or "--touch" in OS.get_cmdline_user_args()

## Save slot in use, 1..SLOTS; 0 until the player picks one at launch (scenes/slots.gd).
static var slot := 0
const SLOTS := 3
const OLD_SAVE := "user://save.json"   # the single save of versions before the slots


static func slot_path(i: int) -> String:
	return "user://save_%d.json" % maxi(i, 1)


## Whether slot i holds a game; the old single save moves into slot 1.
static func slot_used(i: int) -> bool:
	if i == 1 and FileAccess.file_exists(OLD_SAVE) and not FileAccess.file_exists(slot_path(1)):
		DirAccess.rename_absolute(OLD_SAVE, slot_path(1))
	return FileAccess.file_exists(slot_path(i))


static func erase_slot(i: int) -> void:
	if FileAccess.file_exists(slot_path(i)): DirAccess.remove_absolute(slot_path(i))


## Saved progress: story (story fights won), tries (losses on the current one), trophies (ids
## unlocked), beaten (opponent id -> wins against them), wins, totals (career sums of fight
## stats), gagsSeen (incident ids met), superLevel (the super punch equipped, 1-based), gloves and
## item (the locker: data/gear.json).
static func load_save(i := 0) -> Dictionary:
	var path := slot_path(i if i > 0 else slot)
	slot_used(1)
	var d := {"story": 0, "tries": 0, "trophies": [], "beaten": {}, "wins": 0, "totals": {}, "gagsSeen": [], "superLevel": 1, "gloves": "classique", "item": "aucun"}
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			for k in d:
				if not parsed.has(k): continue
				if d[k] is int: d[k] = int(parsed[k])
				elif typeof(parsed[k]) == typeof(d[k]): d[k] = parsed[k]
	return d


## Whether super punch lv (1-based) is unlocked in this save: the story reached its chapter.
static func super_unlocked(lv: int, save: Dictionary = {}) -> bool:
	var s := save if not save.is_empty() else load_save()
	var levels: Array = tuning().super.levels
	if lv < 1 or lv > levels.size(): return false
	var L: Dictionary = levels[lv - 1]
	if L.has("beat"): return (s.beaten as Dictionary).has(String(L.beat))  # won in free fight
	return int(s.story) >= int(L.get("unlock", 0))


## The super punch to use in a fight: the equipped one if unlocked, otherwise the first.
static func equipped_super() -> int:
	var s := load_save()
	return int(s.superLevel) if super_unlocked(int(s.superLevel), s) else 1


static func gear() -> Dictionary: return load_json("res://data/gear.json")


## Whether a glove or item (data/gear.json) is open in this save (mirrors gearUnlocked in gear.js).
static func gear_unlocked(g: Dictionary, save: Dictionary) -> bool:
	if not g.has("unlock"): return true
	var u: Dictionary = g.unlock
	if u.has("wins"): return int(save.wins) >= int(u.wins)
	if u.has("trophy"): return (save.trophies as Array).has(u.trophy)
	if u.has("beat"): return (save.beaten as Dictionary).has(u.beat)
	return false


## The glove or item with this id in a gear list ("gloves" or "items"); the first if unknown or locked.
static func gear_pick(what: String, id: String, save: Dictionary) -> Dictionary:
	var list: Array = gear()[what]
	for g in list:
		if g.id == id and gear_unlocked(g, save): return g
	return list[0]


## Copies of the tuning and difficulty with the item's mods (mirrors applyItem in gear.js).
static func apply_item(T: Dictionary, D: Dictionary, item: Dictionary) -> Array:
	var t := T.duplicate(true)
	var d := D.duplicate(true)
	var m: Dictionary = item.get("mods", {})
	if m.has("playerDamage"): d.playerDamage = float(d.playerDamage) * float(m.playerDamage)
	if m.has("meterMult"):
		for k in ["onHit", "onCounter", "onDodge", "onPerfectDodge"]: t.meter[k] = float(t.meter[k]) * float(m.meterMult)
	if m.has("punchRecovery"): t.punch.recovery = maxf(2.0, float(t.punch.recovery) + float(m.punchRecovery))
	if m.has("perfectWithin"): t.dodge.perfectWithin = float(t.dodge.perfectWithin) + float(m.perfectWithin)
	if m.has("dodgeInvuln"):
		t.dodge.invulnTo = float(t.dodge.invulnTo) + float(m.dodgeInvuln)
		t.dodge.total = float(t.dodge.total) + float(m.dodgeInvuln)
	if m.has("oneCountKO"): t.oneCountKO.base = float(t.oneCountKO.base) + float(m.oneCountKO)
	return [t, d]


static func write_save(d: Dictionary) -> void:
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))


static func load_json(path: String):
	if _cache.has(path): return _cache[path]
	var text := FileAccess.get_file_as_string(path)
	assert(text != "", "Missing data file " + path)
	var data = JSON.parse_string(text)
	_cache[path] = data
	return data


static func tuning() -> Dictionary: return load_json("res://data/tuning.json")
static func difficulty(id: String) -> Dictionary: return load_json("res://data/difficulty.json").levels[id]
static func difficulty_order() -> Array: return load_json("res://data/difficulty.json").order
static func circuits() -> Array: return load_json("res://data/circuits.json")
static func opponent(id: String) -> Dictionary: return load_json("res://data/opponents/%s.json" % id)


## Every opponent id, in circuit order.
static func all_opponent_ids() -> Array:
	var ids := []
	for c in circuits(): ids.append_array(c.opponents)
	return ids
