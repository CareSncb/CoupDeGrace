extends SceneTree
## Times frames with only one part visible, to find what is slow.

func _init() -> void:
	var fight = load("res://scenes/fight.tscn").instantiate()
	root.add_child(fight)
	for i in 3: await process_frame
	var parts := {"ring": fight.ring, "opp": fight.opp_view, "player": fight.pl_view, "fx": fight.fx, "hud": fight.hud}
	for k in parts.keys() + ["none"]:
		for q in parts: parts[q].visible = (q == k)
		for i in 3: await process_frame
		var t0 := Time.get_ticks_usec()
		for i in 30: await process_frame
		print(k, " ", (Time.get_ticks_usec() - t0) / 30000.0, " ms/frame")
	quit()
