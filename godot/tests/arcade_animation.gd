extends SceneTree
## Render-only animation regression tests. Run with:
## godot --headless --path godot --script res://tests/arcade_animation.gd

var failures := 0
var checks := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _init() -> void:
	RetroStyle.enabled = true
	var T := GameData.tuning()
	var memo := {"hitN": 1, "hitDir": 1.0, "hitHigh": true}
	var moves := 0
	for id in GameData.all_opponent_ids():
		var def := GameData.opponent(id)
		var o := OpponentAI.new(def, Rng.new(11), GameData.difficulty("normal"))
		var a := BoxAnimator.new("front")
		for mv in def.moves.values():
			o.move = mv
			moves += 1
			for st in ["telegraph", "active", "recover", "feint"]:
				o.set_state(st, int(mv.telegraph) if st in ["telegraph", "feint"] else (int(mv.active) if st == "active" else 14))
				for f in [0, int(o.dur / 2), maxi(0, o.dur - 1)]:
					o.f = f
					var t := BoxAnimator.opponent_target(o, 1.0, 0.0, memo)
					for c in BoxAnimator.CHANNELS:
						check(is_finite(float(t.pose[c])), "%s/%s/%s/%s" % [id, mv.id, st, c])
					a.update(0.0 if f == 0 else 1.0 / 60.0, t)
					if st == "active" and f == 0:
						check(is_equal_approx(a.value("g" + String(mv.hand) + "y"), float(t.pose["g" + String(mv.hand) + "y"])), "contact on frame 0 " + String(mv.id))
					if st == "recover" and f == o.dur - 1:
						check(t.pose.gLy >= -155.0 and t.pose.gRy >= -155.0, "visible opening " + String(mv.id))
		o.set_state("hit", 18)
		var hit := BoxAnimator.opponent_target(o, 0.0, 0.0, memo)
		a.update(0.0, hit)
		check(a.value("headX") > 30.0, "hitstop facial recoil " + String(id))
	var p := Player.new(T)
	var a := BoxAnimator.new("back")
	for hand in ["L", "R"]:
		for high in [true, false]:
			p.start({"type": "punch", "hand": hand, "high": high}, [])
			while p.f < int(T.punch.startup):
				a.update(1.0 / 60.0, BoxAnimator.player_target(p, T, 0.0, "fight", {}, 0.0))
				p.tick([])
			var t := BoxAnimator.player_target(p, T, 0.0, "fight", {}, 0.0)
			a.update(0.0, t)
			check(is_equal_approx(a.value("g" + hand + "y"), float(t.pose["g" + hand + "y"])), "player exact contact")
			check(a.value("g" + hand + "y") < (-590.0 if high else -450.0), "head/body silhouette")
	for action in ["dodge", "duck"]:
		p.start({"type": action, "dir": "L"}, [])
		for f in range(p.dur):
			p.f = f
			var t := BoxAnimator.player_target(p, T, 0.0, "fight", {}, 0.0)
			a.update(1.0 / 60.0, t)
			var cfg: Dictionary = T[action]
			if f >= int(cfg.invulnFrom) and f <= int(cfg.invulnTo):
				check(absf(a.value("x")) >= 244.0 if action == "dodge" else a.value("crouch") >= 42.0, "protected pose " + action)
	for level in range(1, T.super.levels.size() + 1):
		p.super_level = level
		p.meter = T.meter.perCharge
		p.start({"type": "super", "hand": "R", "high": true}, [])
		var blows := 0
		while p.state == "super":
			var impact = p.tick([])
			if p.state != "super": break
			var t := BoxAnimator.player_target(p, T, 0.0, "fight", {}, 0.0)
			var d := DuelAnim.front_target(p, T, 0.0, "fight", {})
			a.update(0.0 if impact != null else 1.0 / 60.0, t)
			if impact != null:
				blows += 1
				var hand: String = impact.hand
				check(t.id.contains(":" + hand + ":") and d.id.contains(":" + hand + ":"), "super alternates same logical hand")
				check(is_equal_approx(a.value("g" + hand + "y"), float(t.pose["g" + hand + "y"])), "super exact contact")
		check(blows == int(T.super.levels[level - 1].hits), "super blow count")
	check(GameData.all_opponent_ids().size() == 49, "roster intact")
	print("Animation checks: %d; moves: %d; failures: %d" % [checks, moves, failures])
	quit(1 if failures else 0)
