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
	quit()
