extends SceneTree
## Average frame time of the whole fight scene, everything visible (CPU side, no vsync).

func _init() -> void:
	var fight = load("res://scenes/fight.tscn").instantiate()
	root.add_child(fight)
	for i in 20: await process_frame
	var t0 := Time.get_ticks_usec()
	for i in 120: await process_frame
	print("all ", (Time.get_ticks_usec() - t0) / 120000.0, " ms/frame")
	quit()
