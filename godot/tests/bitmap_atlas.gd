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
	for id in ArcadeSprite.IDS:
		var texture := ArcadeSprite.texture_for(id)
		check(texture != null and texture.get_size() == Vector2(576, 432), id + " atlas")
	check(ArcadeSprite.texture_for("missing") == null, "fallback")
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
