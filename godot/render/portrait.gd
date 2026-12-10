class_name Portrait
extends RefCounted
## A bust for the story dialogues: shoulders, neck and a big head with a mood, manga style.
## Origin at the base of the neck; draw it with a transform for its size and side.

## Looks of the story cast that are not opponents (src/data/story.js CAST), plus the player.
static func look_of(who: String) -> Dictionary:
	var story: Dictionary = GameData.load_json("res://data/story.json")
	if who == "nino":
		var l: Dictionary = (GameData.load_json("res://data/player.json") as Dictionary).duplicate(true)
		l["jaw"] = "round"
		l["nose"] = "button"
		l["coat"] = "#1f6f62"
		return l
	if story.CAST.has(who) and story.CAST[who].has("look"):
		var r: Dictionary = (story.CAST[who].look as Dictionary).duplicate(true)
		r["coat"] = "#2b3f6a"
		return r
	var def := GameData.opponent(who)
	var o: Dictionary = def.look.duplicate(true)
	o["jaw"] = Styles.of(who).get("jaw", "square")
	o["nose"] = Styles.of(who).get("nose", "")
	return o


static func name_of(who: String) -> String:
	var story: Dictionary = GameData.load_json("res://data/story.json")
	if story.CAST.has(who): return String(story.CAST[who].name)
	var def := GameData.opponent(who)
	return String(def.get("nickname", def.name)).to_upper()


static func draw(ci: CanvasItem, look: Dictionary, mood: String, time: float) -> void:
	if look.is_empty(): return
	var skin := Vec.pal(Color.html(look.skin))
	skin.shade = Color.html(look.get("skinShade", look.skin)).lerp(skin.shade, 0.35)
	var hair := Vec.pal(Color.html(look.get("hair", "#222222")))
	var sh := 150.0 * float(look.get("shoulders", 1.0))
	# shoulders and chest
	var chest := Vec.path(Vector2(-sh, 260)).line(Vector2(-sh, 120)).quad(Vector2(-sh + 10, 40), Vector2(-50, 20)).line(Vector2(50, 20)).quad(Vector2(sh - 10, 40), Vector2(sh, 120)).line(Vector2(sh, 260)).done()
	if look.has("coat"):
		var coat := Vec.pal(Color.html(look.coat))
		Vec.cel(ci, Vec.path(Vector2(-34, 0)).line(Vector2(34, 0)).line(Vector2(40, 60)).line(Vector2(-40, 60)).done(), skin, 4, 0.5)
		Vec.cel(ci, chest, coat, 6, 0.7)
		for sd in [-1.0, 1.0]:
			Vec.cel(ci, PackedVector2Array([Vector2(sd * 46, 18), Vector2(sd * 8, 90), Vector2(sd * 30, 110), Vector2(sd * 74, 30)]), Vec.pal(Color.html(look.coat).lightened(0.15)), 4, 0.4)
	else:
		var top: Dictionary = Vec.pal(Color.html(look.top)) if look.has("top") else {}
		Vec.cel(ci, Vec.path(Vector2(-40, -10)).line(Vector2(40, -10)).line(Vector2(46, 50)).line(Vector2(-46, 50)).done(), skin, 4, 0.5)
		Vec.cel(ci, chest, skin, 6, 0.6)
		for sd in [-1.0, 1.0]:
			Vec.taper(ci, Vec.path(Vector2(sd * 8, 120)).quad(Vector2(sd * 60, 140), Vector2(sd * 110, 110)).done(), 5, Vec.INK.lerp(skin.deep, 0.4))
			Vec.taper(ci, PackedVector2Array([Vector2(sd * 30, 30), Vector2(sd * 12, 70)]), 4, Vec.INK.lerp(skin.deep, 0.4))
		if not top.is_empty():
			Vec.cel(ci, Vec.path(Vector2(-sh + 20, 260)).line(Vector2(-sh + 24, 120)).quad(Vector2(0, 100), Vector2(sh - 24, 120)).line(Vector2(sh - 20, 260)).done(), top, 6, 0.6)
	var t := Transform2D(0.0, Vector2(2.6, 2.6) * float(look.get("headScale", 1.0)), 0.0, Vector2(0, -130))
	ci.draw_set_transform_matrix(t)
	var face: Dictionary = (BoxAnimator.MOODS.get(mood, {}) as Dictionary).duplicate()
	Head.draw(ci, {"face": face, "time": time}, look, skin, hair, false)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
