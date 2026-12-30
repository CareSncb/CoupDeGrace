extends SceneTree
var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	RetroStyle.enabled = true
	check(ArcadeSprite.ids().size() == 50, "49 opponents and champion registered")
	var extended := 0
	for id in GameData.all_opponent_ids():
		check(not ArcadeSprite.atlas_info(id).is_empty(), String(id) + " registered")
	for id in ArcadeSprite.ids():
		var texture := ArcadeSprite.texture_for(id)
		var rows := int(ArcadeSprite.atlas_info(id).rows)
		check(texture != null and texture.get_size() == Vector2(576, rows * 144), id + " atlas")
		if id != "player":
			var portrait := ArcadeSprite.portrait_texture(id)
			check(portrait != null and portrait.get_size() == Vector2(144,144), id + " menu portrait")
			check(portrait == ArcadeSprite.portrait_texture(id), id + " cached cell")
		if rows == 4:
			extended += 1
			var def := GameData.opponent(id)
			var signature: String = ArcadeSprite.atlas_info(id).signature
			var mv: Dictionary = def.moves.get(signature, {})
			check(not mv.is_empty(), id + " signature exists")
			check(ArcadeSprite.attack_frames(id, mv) == Vector2i(12, 13), id + " signature frames")
			var o := OpponentAI.new(def, Rng.new(11), GameData.difficulty("normal"))
			o.move = mv
			o.set_state("telegraph", int(mv.telegraph))
			o.f = int(o.dur * 0.7)
			check(ArcadeSprite.opponent_frame(o, {}).frame == 12, id + " windup")
			o.set_state("active", int(mv.active))
			check(ArcadeSprite.opponent_frame(o, {}).frame == 13, id + " exact contact")
			check(ArcadeSprite.victory_frame(id).frame == 15, id + " victory")
	check(extended == 46, "46 signature atlases")
	check(ArcadeSprite.texture_for("missing") == null, "fallback")
	check(ArcadeSprite.portrait_texture("missing") == null, "portrait fallback")
	check(ArcadeSprite.portrait_texture("player") == null, "rear view not used as face")
	var v := BoxerView.new()
	v.enable_bitmap("toro")
	root.add_child(v)
	check(v.bitmap_texture != null, "node receives imported atlas")
	v.free()
	var g := GameData.gear()
	check(ArcadeSprite.default_champion({}, g.gloves[0], {}, []), "default player opts in")
	check(not ArcadeSprite.default_champion({}, g.gloves[1], {}, []), "custom glove falls back")
	var T := GameData.tuning()
	for hand in ["L", "R"]:
		for high in [true, false]:
			var p := Player.new(T)
			p.start({"type": "punch", "hand": hand, "high": high}, [])
			while p.f < int(T.punch.startup): p.tick([])
			var f := ArcadeSprite.player_frame(p, T, "fight", {})
			check(f.frame == (2 if high else 5) and f.flip == (hand == "L"), "exact player contact")
	print("Bitmap checks: %d; failures: %d" % [checks, failures])
	quit(1 if failures else 0)
