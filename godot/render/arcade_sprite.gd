class_name ArcadeSprite
extends RefCounted
## Original bitmap frames: the 60 Hz simulation chooses the action, never vice versa.
const CELL := 144
const MANIFEST := "res://data/boxer_atlases.json"
static var _portraits := {}

static func atlas_info(id: String) -> Dictionary:
	return GameData.load_json(MANIFEST).get(id, {})

static func ids() -> Array:
	return GameData.load_json(MANIFEST).keys()

static func size_for(id: String) -> float:
	# Stage scaling is handled by BoxerView independently of the art.
	return float(atlas_info(id).get("size", 525))

static func frame(n: int, flip := false) -> Dictionary:
	return {"frame": n, "flip": flip}

static func texture_for(id: String) -> Texture2D:
	if atlas_info(id).is_empty() or not RetroStyle.enabled: return null
	var p := "res://assets/sprites/%s.png" % id
	if not ResourceLoader.exists(p): return null
	return load(p) as Texture2D

## Extract a single 144×144 cell for menus: keeping every full combat atlas
## alive just to show a selection card would waste mobile graphics memory.
static func portrait_texture(id: String, n := 0) -> Texture2D:
	var info := atlas_info(id)
	if id == "player" or info.is_empty() or not RetroStyle.enabled: return null
	var frame_n := clampi(n, 0, int(info.rows) * 4 - 1)
	var key := "%s:%d" % [id, frame_n]
	if _portraits.has(key): return _portraits[key] as Texture2D
	var atlas := texture_for(id)
	if atlas == null: return null
	var img := atlas.get_image()
	if img == null or img.is_empty(): return null
	if img.is_compressed() and img.decompress() != OK: return null
	var cell := img.get_region(Rect2i(frame_n % 4 * CELL, int(frame_n / 4) * CELL, CELL, CELL))
	var tex := ImageTexture.create_from_image(cell)
	if tex != null: _portraits[key] = tex
	return tex

static func draw_portrait(ci: CanvasItem, id: String, center: Vector2, extent: float, dark := false, n := 0) -> bool:
	var tex := portrait_texture(id, n)
	if tex == null: return false
	ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if RetroStyle.pixelated else CanvasItem.TEXTURE_FILTER_LINEAR
	var col := Color(0.02, 0.02, 0.035, 0.95) if dark else Color.WHITE
	ci.draw_texture_rect(tex, Rect2(center - Vector2.ONE * extent / 2.0, Vector2.ONE * extent), false, col)
	return true

static func portrait_mood(id: String, mood: String) -> int:
	if mood in ["victory", "jolly", "smile", "triumph"]: return int(victory_frame(id).frame)
	if mood in ["dazed", "stunned", "sad", "lose"]: return 11
	if mood in ["hurt", "pain", "shock"]: return 8
	if mood in ["tired", "exhausted"]: return 10
	return 0

static func _mirror(id: String, n: int, hand: String) -> bool:
	var native := "L" if n in atlas_info(id).get("nativeLeft", []) else "R"
	return hand != native

static func attack_frames(id: String, mv: Dictionary) -> Vector2i:
	var c := atlas_info(id)
	var anim: String = mv.get("anim", "jab")
	var extended := int(c.get("rows", 3)) == 4
	var family: String = c.get("anim", "")
	var special: bool = extended and (mv.get("id", "") == c.get("signature", "-") or
		(anim in ["kick", "highkick"] and family in ["kick", "highkick"]) or
		(anim in ["overhead", "charge", "dive", "grab"] and anim == family))
	if special: return Vector2i(12, 13)
	if extended and anim == "throw": return Vector2i(2, 14)
	if extended and anim == "overhead": return Vector2i(14, 3)
	var wind := 4 if anim == "hook" else (6 if anim in ["uppercut", "body", "charge", "dive", "overhead", "grab"] else 2)
	var strike := 5 if anim in ["hook", "body"] else (7 if anim in ["uppercut", "dive", "overhead"] else 3)
	return Vector2i(wind, strike)

static func victory_frame(id: String) -> Dictionary:
	return frame(15 if int(atlas_info(id).get("rows", 3)) == 4 else 7)

static func _special_cel(id: String, n: int, hand: String, extra: int) -> Dictionary:
	var f := frame(n, _mirror(id,n,hand))
	if extra>=0:
		f.extra=extra
		# Additional cels are painted with the right fist on the screen left.
		f.flip=hand=="L"
	return f

static func opponent_frame(o: OpponentAI, memo: Dictionary) -> Dictionary:
	var mv = o.move
	var hand: String = mv.get("hand", "L") if mv != null else "L"
	var t := float(o.f) / maxf(1.0, o.dur)
	var id: String = o.def.id
	var prof := OpponentMotion.profile(id)
	var signature: bool=mv!=null and mv.get("id","")==prof.get("signature","-")
	var extra: bool=signature and prof.get("extra",false) and not RetroStyle.pixelated
	var attack := attack_frames(id, mv if mv != null else {})
	var wind := attack.x
	var strike := attack.y
	match o.state:
		"telegraph", "feint":
			if t < 0.12: return frame(0)
			if mv != null and mv.has("thrown") and t >= 1.0 - float(mv.thrown.flight) / float(mv.telegraph):
				return _special_cel(id,strike,hand,1 if extra else -1)
			if signature and wind==12 and t<.24:
				var early := 4 if mv.get("anim","")=="hook" else (6 if mv.get("anim","") in ["body","uppercut","charge","overhead","dive"] else 2)
				return frame(early,_mirror(id,early,hand))
			return _special_cel(id,wind,hand,0 if extra and (wind!=12 or t>=.84) else -1)
		"active": return _special_cel(id,strike,hand,1 if extra else -1)
		"recover":
			if o.crashed: return frame(11)
			if o.f < clampi(roundi(o.dur*.07),1,3): return _special_cel(id,strike,hand,1 if extra else -1)
			if t < .26: return _special_cel(id,wind,hand,0 if extra else -1)
			return frame(10)
		"hit":
			return frame(10 if t > 0.72 else (8 if memo.get("hitHigh", true) else 9), float(memo.get("hitDir", 1.0)) < 0.0)
		"stunned", "down", "ko": return frame(11)
		"getup": return frame(9 if t < 0.4 else (1 if t < 0.75 else 0))
		"victory": return victory_frame(id)
		"taunt":
			if int(atlas_info(id).get("rows", 3)) == 4: return frame(15 if o.f % 30 < 22 else 10)
			return frame(2 if o.f % 24 < 12 else 10)
		"parry", "block", "cover": return frame(0)
	var zone := o.guard_zone()
	return frame(1 if zone == "low" else (10 if zone == "none" else 0))

static func player_frame(p: Player, T: Dictionary, phase: String, memo: Dictionary) -> Dictionary:
	var f := p.f
	match p.state:
		"block": return frame(1)
		"dodge": return frame(7 if p.dodge_dir == "L" else 6)
		"duck": return frame(8)
		"slip": return frame(9, p.dodge_dir == "R")
		"hit", "recoil", "down", "ko": return frame(9, float(memo.get("pHitDir", 1.0)) > 0.0)
		"victory": return frame(11)
		"punch":
			var flip: bool = p.punch.hand == "L"
			var start: int = int(T.punch.startup)
			var active: int = int(T.punch.active)
			if f < start: return frame(0 if f == 0 else 10, flip)
			if f < start + active + 2: return frame(2 if p.punch.high else 5, flip)
			return frame(1 if f < start + active + 5 else 0)
		"super":
			var lv: Dictionary = T.super.levels[p.punch.level - 1]
			var start: int = int(lv.get("startup", T.super.startup))
			var sp: int = int(lv.get("spacing", T.super.spacing))
			var k := f - start
			if k < 0: return frame(10)
			var blow := mini(int(lv.hits) - 1, int(k / sp))
			var since := k - blow * sp
			if since < int(T.super.active) + 1: return frame(11, blow % 2 == 1)
			if blow < int(lv.hits) - 1: return frame(10, (blow + 1) % 2 == 1)
			return frame(0)
	return frame(8 if phase == "count" else 0)

## Preserve a customised player avatar instead of silently substituting fixed art.
static func default_champion(save: Dictionary, glove: Dictionary, item: Dictionary, rules: Array) -> bool:
	var base: Dictionary = GameData.champion().champ
	var current := GameData.champ_of(save)
	for key in ["skin", "hair", "hairStyle", "eyes", "shorts", "trim", "face", "hat"]:
		if current.get(key) != base.get(key): return false
	# Gear IDs and special cosmetic modifiers remain visually correct through the original rig.
	if String(glove.get("id", "")) != "classique": return false
	if glove.get("pattern", "") != "" or item.get("wire", false): return false
	if Color.html(String(glove.get("color", "#16b59a"))).h < 0.36 or Color.html(String(glove.get("color", "#16b59a"))).h > 0.59: return false
	return not rules.has("bighead") and not rules.has("biggloves")

static func glove_pos(f: int, side: float) -> Vector2:
	var points := [Vector2(0.22,0.33),Vector2(0.16,0.64),Vector2(0.29,0.34),Vector2(0.21,0.48),Vector2(0.35,0.42),Vector2(-0.16,0.45),Vector2(0.19,0.76),Vector2(0.29,0.18)]
	if f == 12: return Vector2(0.5 + side * 0.26, 0.40)
	if f == 13: return Vector2(0.5 + side * 0.20, 0.50)
	if f == 14: return Vector2(0.5 + side * 0.26, 0.18)
	if f == 15: return Vector2(0.5 + side * 0.26, 0.26)
	var p := Vector2(0.22,0.5) if f >= points.size() else points[f] as Vector2
	return Vector2(0.5 + side * p.x, p.y)
