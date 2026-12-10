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
## The next fight's mode: "" (free fight), "fous" (free fight with crazy rules), "tour" or "daily";
## its crazy rules (ids in data/modes.json), extra mods (tour cards), seed (-1: random), and how
## it ended ("win" / "lose", read by the mode's scene).
static var mode := ""
static var rules: Array = []
static var extra_mods: Array = []
static var fight_seed := -1
static var mode_result := ""
static var start_hp := -1.0    # SURVIE: the share of health the player starts the fight with (-1: full)
static var end_hp := 1.0       # SURVIE: the share of health the player ended the fight with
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
## The story order before 2.0 (bronze, argent, or, platine, legendes): old saves count in it.
const OLD_STORY := ["metronome", "pia", "brioche", "ixchel", "volt", "mirela", "toro", "constance", "kazimir", "lulu", "notaire", "amaru",
	"hana", "titan", "vesper", "imperia", "sasha", "gus", "bjorn", "ada", "rafael", "tess", "kiro", "sam"]


## Moves a save made before 2.0 to the new story of all 49 boxers: it goes on from the first
## fight of the new order not yet won (in the old story, or in free fight).
static func _migrate_story(d: Dictionary) -> void:
	if int(d.storyV) >= 2: return
	var won := {}
	for i in mini(int(d.story), OLD_STORY.size()): won[OLD_STORY[i]] = true
	for k in d.beaten: won[k] = true
	var n := 0
	for f in load_json("res://data/story.json").FIGHTS:
		if not won.has(String(f.opp)): break
		n += 1
	d.story = n if int(d.story) > 0 else 0
	d.storyV = 2


## Where a boxer's fight is in the story (0-based), or -1.
static func story_index(opp: String) -> int:
	var F: Array = load_json("res://data/story.json").FIGHTS
	for i in F.size():
		if String(F[i].opp) == opp: return i
	return -1


static func load_save(i := 0) -> Dictionary:
	var path := slot_path(i if i > 0 else slot)
	slot_used(1)
	var d := {"story": 0, "tries": 0, "trophies": [], "beaten": {}, "wins": 0, "totals": {}, "gagsSeen": [], "superLevel": 1, "gloves": "classique", "item": "aucun", "coins": 0, "owned": [], "champ": {}, "tour": {}, "tourBest": 0, "dailyDone": "", "dailyStreak": 0, "survie": {}, "survieBest": 0, "miniBest": 0, "dodgeBest": 0, "getupBest": 0, "gold": {}, "difficulty": "normal", "mirror": false, "storyV": 0, "element": "feu", "finishes": []}
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			for k in d:
				if not parsed.has(k): continue
				if d[k] is int: d[k] = int(parsed[k])
				elif typeof(parsed[k]) == typeof(d[k]): d[k] = parsed[k]
	_migrate_story(d)
	return d


## Whether super punch lv (1-based) is unlocked in this save: the story reached its chapter.
static func super_unlocked(lv: int, save: Dictionary = {}) -> bool:
	var s := save if not save.is_empty() else load_save()
	var levels: Array = tuning().super.levels
	if lv < 1 or lv > levels.size(): return false
	var L: Dictionary = levels[lv - 1]
	if L.has("beat"): return (s.beaten as Dictionary).has(String(L.beat))  # won in free fight
	return int(s.story) >= int(L.get("unlock", 0))


## Whether an element of the lit arrow (tuning.elements) is unlocked: fire always, the others
## once their boxer is beaten (story or free fight).
static func element_unlocked(id: String, save: Dictionary = {}) -> bool:
	var s := save if not save.is_empty() else load_save()
	for e in tuning().get("elements", []):
		if String(e.id) == id: return not e.has("beat") or (s.beaten as Dictionary).has(String(e.beat))
	return false


## The element to fight with: the chosen one if unlocked, otherwise fire.
static func chosen_element(save: Dictionary = {}) -> String:
	var s := save if not save.is_empty() else load_save()
	var id := String(s.get("element", "feu"))
	return id if element_unlocked(id, s) else "feu"


## The super punch to use in a fight: the equipped one if unlocked, otherwise the first.
static func equipped_super() -> int:
	var s := load_save()
	return int(s.superLevel) if super_unlocked(int(s.superLevel), s) else 1


static func gear() -> Dictionary: return load_json("res://data/gear.json")


# ---------------------------------------------------------------- MON CHAMPION (src/data/champion.js)

static func champion() -> Dictionary: return load_json("res://data/champion.json")


## The save's champion, every field filled in (the defaults for missing ones).
static func champ_of(save: Dictionary) -> Dictionary:
	var c: Dictionary = (champion().champ as Dictionary).duplicate()
	c.merge(save.get("champ", {}), true)
	return c


## Option `id` of `kind`, or the first one (mirrors option in champion.js).
static func champ_option(kind: String, id: String) -> Dictionary:
	var opts: Array = champion().options[kind]
	for o in opts:
		if String(o.id) == id: return o
	return opts[0]


static func champ_owned(kind: String, opt: Dictionary, save: Dictionary) -> bool:
	return not opt.has("price") or (save.get("owned", []) as Array).has("%s:%s" % [kind, opt.id])


## Buys an option in place; false when free, already owned or too dear (mirrors buy).
static func champ_buy(save: Dictionary, kind: String, opt: Dictionary) -> bool:
	if not opt.has("price") or champ_owned(kind, opt, save) or int(save.get("coins", 0)) < int(opt.price): return false
	save["coins"] = int(save.coins) - int(opt.price)
	(save["owned"] as Array).append("%s:%s" % [kind, opt.id])
	return true


## Coins for a finished fight (mirrors fightCoins). r: won, ko, perfect, knockdowns, firstWin.
static func fight_coins(r: Dictionary) -> int:
	var C: Dictionary = champion().coins
	var kd := int(C.knockdown) * int(r.get("knockdowns", 0))
	if not r.get("won", false): return int(C.loss) + kd
	return int(C.win) + (int(C.ko) if r.get("ko", false) else 0) + (int(C.perfect) if r.get("perfect", false) else 0) \
		+ (int(C.firstWin) if r.get("firstWin", false) else 0) + kd


## The champion's look for BoxerView, gloves aside (mirrors champLook).
static func champ_look(champ: Dictionary) -> Dictionary:
	var sk := champ_option("skin", String(champ.skin))
	var face := champ_option("face", String(champ.face))
	var hat := champ_option("hat", String(champ.hat))
	var acc: Array = []
	acc.append_array(face.get("acc", []))
	acc.append_array(hat.get("acc", []))
	var paint: Array = face.get("paint", [sk.skin, sk.shade])  # a face paint covers the skin
	return {"skin": paint[0], "skinShade": paint[1], "hair": champ_option("hair", String(champ.hair)).color,
		"hairStyle": hat.get("hairStyle", champ_option("hairStyle", String(champ.hairStyle)).id), "eyes": champ_option("eyes", String(champ.eyes)).color,
		"shorts": champ_option("shorts", String(champ.shorts)).color, "trim": champ_option("trim", String(champ.trim)).color,
		"moustache": face.get("moustache", false), "acc": acc, "jaw": "square", "nose": "button"}


## The player's full look in a fight: the champion plus the locker's gloves and item.
static func player_look(save: Dictionary, glove: Dictionary = {}, item: Dictionary = {}) -> Dictionary:
	var g := glove if not glove.is_empty() else gear_pick("gloves", String(save.gloves), save)
	var it := item if not item.is_empty() else gear_pick("items", String(save.item), save)
	var l := champ_look(champ_of(save))
	l.merge({"gloves": g.color, "gloveTrim": g.trim, "glovePattern": g.get("pattern", ""), "glovePatternColor": g.get("patternColor", "#ffffff"),
		"gloveWire": it.get("wire", false), "shoulders": 1.1, "neck": 1.1, "headScale": 1.0, "arms": 1.05}, true)
	return l


## The name on the player's plate: the champion's, or TOI.
static func champ_name(save: Dictionary) -> String:
	var n := String(champ_of(save).name).strip_edges()
	return n.to_upper() if n != "" else "TOI"


## A random nickname ("La Tornade en Pyjama").
static func random_nickname() -> String:
	var N: Dictionary = champion().nick
	var n: Array = (N.nouns as Array).pick_random()
	return "%s %s %s" % [n[0], n[1], (N.tails as Array).pick_random()]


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
	return Modes.apply_mods(T, D, item.get("mods", {}))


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
## Every boxer id, circuit after circuit (the album order).
static func all_opponents() -> Array:
	var out: Array = []
	for c in circuits(): out.append_array(c.opponents)
	return out


static func opponent(id: String) -> Dictionary: return load_json("res://data/opponents/%s.json" % id)


## Every opponent id, in circuit order.
static func all_opponent_ids() -> Array:
	var ids := []
	for c in circuits(): ids.append_array(c.opponents)
	return ids
