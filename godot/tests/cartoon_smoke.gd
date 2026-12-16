extends Node

# Run as a scene so Sound and the other autoloads are available.
func _ready() -> void:
	var fight := preload("res://scenes/fight.tscn").instantiate()
	add_child(fight)
	await get_tree().process_frame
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
