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
## stats), gagsSeen (incident ids met).
static func load_save(i := 0) -> Dictionary:
	var path := slot_path(i if i > 0 else slot)
	slot_used(1)
	var d := {"story": 0, "tries": 0, "trophies": [], "beaten": {}, "wins": 0, "totals": {}, "gagsSeen": []}
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			for k in d:
				if not parsed.has(k): continue
				if d[k] is int: d[k] = int(parsed[k])
				elif typeof(parsed[k]) == typeof(d[k]): d[k] = parsed[k]
	return d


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
