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
					print("%s %d %d %s %.6f %.6f %s %s %.6f" % [id, seed_value, i, m.phase, m.player.health, m.opp.health, m.player.state, m.opp.state, m.player.meter])
				i += 1
			print("%s %d END %s %s %d %d" % [id, seed_value, m.result.winner, m.result.method, m.result.round, m.result.seconds])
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
