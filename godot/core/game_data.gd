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

const SAVE_PATH := "user://save.json"


## Saved progress: {"story": number of story fights won, "tries": losses on the current one}.
static func load_save() -> Dictionary:
	var d := {"story": 0, "tries": 0}
	if FileAccess.file_exists(SAVE_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if parsed is Dictionary:
			for k in d: d[k] = int(parsed.get(k, d[k]))
	return d


static func write_save(d: Dictionary) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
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
