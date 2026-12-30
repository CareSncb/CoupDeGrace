extends SceneTree
## Frame time with one element hidden at a time, to find what costs.

func _ms() -> float:
	for i in 5: await process_frame
	var t0 := Time.get_ticks_usec()
	for i in 60: await process_frame
	return (Time.get_ticks_usec() - t0) / 60000.0

func _init() -> void:
	var fight = load("res://scenes/fight.tscn").instantiate()
	root.add_child(fight)
	for i in 20: await process_frame
	print("all ", await _ms())
	var crowd: CanvasItem = fight.ring.crowd
	if fight.ring.retro_stage != null:
		crowd = fight.ring.retro_stage.audience
		crowd.visible = false
		print("no retro crowd ", await _ms())
		crowd.visible = true
	elif crowd != null:
		for l in (crowd as Crowd)._live: l.visible = false
		print("no crowd live ", await _ms())
		for l in (crowd as Crowd)._live: l.visible = true
		crowd.visible = false
		print("no crowd ", await _ms())
		crowd.visible = true
	fight.hud.visible = false
	print("no hud ", await _ms())
	fight.hud.visible = true
	for k in fight.hud._portraits: fight.hud._portraits[k].get_parent().visible = false
	print("no portraits ", await _ms())
	quit()
