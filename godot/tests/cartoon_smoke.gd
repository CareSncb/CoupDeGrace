extends Node

# Run as a scene so Sound and the other autoloads are available.
func _ready() -> void:
	var fight := preload("res://scenes/fight.tscn").instantiate()
	add_child(fight)
	await get_tree().process_frame
	var signatures := {}
	for id in GameData.all_opponent_ids():
		var look: Dictionary = GameData.opponent(id).look.duplicate()
		Styles.dress(id, look)
		assert(look.has("glovePattern") and look.has("glovePatternColor"))
		var pose := BoxAnimator.base_pose("front")
		Styles.gesture(id, pose, 0.37, 1.0)
		signatures[hash(pose)] = true
	assert(signatures.size() == 49)
	var ring = fight.ring
	var far := {"sx": 960.0, "sy": 520.0, "x": 0.0, "y": 0.0, "scale": 1.0}
	var near := {"sx": 960.0, "sy": 1150.0, "x": 0.0, "y": 0.0, "scale": 1.0}
	ring.contacts(far, near)
	assert(ring.active_ropes == ring.BACK)
	ring.rope_age = 0.3
	ring.contacts(far, near)
	assert(ring.rope_age == 0.3)
	far.sx = 300.0
	ring.contacts(far, near)
	assert(ring.active_ropes == ring.LEFT)
	far.sx = 1600.0
	ring.contacts(far, near)
	assert(ring.active_ropes == ring.RIGHT)
	print("49 signatures and three ropes OK")
	for i in 30:
		fight.fx.add("spray", Vector2(960, 400), 1.0)
	assert(fight.fx.items.size() == Fx.LIMIT)
	for i in 60:
		await get_tree().process_frame
	var start := Time.get_ticks_usec()
	for i in 360:
		await get_tree().process_frame
	print("Fight: ", (Time.get_ticks_usec() - start) / 360000.0, " ms/frame")
	assert(fight.fx.items.size() + fight.fx.spare.size() == Fx.LIMIT)
	for child in Sound.get_children():
		if child is AudioStreamPlayer:
			child.stop()
	fight.queue_free()
	for i in 15:
		await get_tree().process_frame
	get_tree().quit()

