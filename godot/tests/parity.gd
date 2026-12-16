extends SceneTree
## Runs scripted bot fights and prints a trace that tools/parity.mjs prints identically from the
## web version. Run: godot --headless --path godot --script res://tests/parity.gd

func _init() -> void:
	var T := GameData.tuning()
	for id in GameData.all_opponent_ids():
		for seed_value in [11, 12345]:
			var m := Match.new(T, GameData.opponent(id), GameData.difficulty("normal"), seed_value)
			var i := 0
			while i < 60 * 60 * 10 and m.phase != "over":
				m.step(Bot.input(m, i)); m.drain_events()
				if i % 60 == 0:
					print("%s %d %d %s %.6f %.6f %s %s %.6f %.6f %d %d %d" % [id, seed_value, i, m.phase, m.player.health, m.opp.health, m.player.state, m.opp.state, m.player.meter, m.player.stamina, int(m.player.winded), m.stats.thrown, m.stats.landed])
				i += 1
			print("%s %d END %s %s %d %d" % [id, seed_value, m.result.winner, m.result.method, m.result.round, m.result.seconds])
	# the Légende level, with the ice and lightning elements and every super
	var els := ["glace", "foudre", "feu"]
	var kk := 0
	for id in GameData.all_opponent_ids():
		var level := GameData.difficulty("legende")
		var expert := Modes.apply_mods(T, level, level.mods)
		var m := Match.new(expert[0], GameData.opponent(id), expert[1], 7, 1 + (kk % (T.super.levels as Array).size()), els[kk % 3])
		var i := 0
		while i < 60 * 60 * 10 and m.phase != "over":
			m.step(Bot.input(m, i)); m.drain_events()
			if i % 60 == 0:
				print("leg %d %d %s %.6f %.6f %s %s %.6f %d %d" % [kk, i, m.phase, m.player.health, m.opp.health, m.player.state, m.opp.state, m.player.meter, m.opp.frost, m.player.lock])
			i += 1
		print("leg %d END %s %s %d %d %s" % [kk, m.result.winner, m.result.method, m.result.round, m.result.seconds, m.down.finish if m.down != null else ""])
		kk += 1
	# the soap ring: slides, slips (a bot that dodges left over and over) and his falls
	var sm := Modes.apply_mods(T, GameData.difficulty("normal"), Modes.rule("savon").mods)
	kk = 0
	for id in GameData.all_opponent_ids():
		if kk % 4 == 0:
			var m := Match.new(sm[0], GameData.opponent(id), sm[1], 3)
			var i := 0
			var slips := 0
			while i < 60 * 60 * 10 and m.phase != "over":
				var inp: Dictionary = Bot.input(m, i)
				if i % 29 == 0: inp["left"] = true
				m.step(inp)
				for e in m.drain_events():
					if e.type == "slip" or e.type == "oppSlip": slips += 1
				if i % 60 == 0:
					print("soap %d %d %s %.6f %.6f %s %s %d" % [kk, i, m.phase, m.player.health, m.opp.health, m.player.state, m.opp.state, slips])
				i += 1
			print("soap %d END %s %s %d %d" % [kk, m.result.winner, m.result.method, m.result.round, m.result.seconds])
		kk += 1
	# duels between two scripted friends
	for k in [1, 2, 3]:
		var d := Duel.new(T, [k, 6 - k])
		var i := 0
		while i < 60 * 60 * 8 and d.phase != "over":
			var a := {}
			if i % (17 + k) == 0: a = {"punchL": true, "up": i % 2 == 0}
			elif i % 41 == 0: a = {"left": true}
			elif i % 97 == 0: a = {"super": true}
			var b := {}
			if i % (23 + k) == 0: b = {"punchR": true, "up": i % 3 == 0}
			elif i % 37 == 0: b = {"down": true}
			elif i % 53 == 0: b = {"duck": true}
			d.step(a, b); d.drain_events()
			if i % 60 == 0:
				print("duel %d %d %s %.6f %.6f %s %s %.6f %d" % [k, i, d.phase, d.p[0].health, d.p[1].health, d.p[0].state, d.p[1].state, d.p[0].meter, d.hash_state()])
			i += 1
		print("duel %d END %s %s %d" % [k, d.result.winner if d.result != null else "undefined", d.result.method if d.result != null else "undefined", d.round])
	quit()
