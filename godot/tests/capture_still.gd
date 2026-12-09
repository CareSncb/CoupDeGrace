extends SceneTree
## Renders still poses of the reference boxer and the player to a PNG, for visual checks.
## Run (not headless): godot --path godot --script res://tests/capture_still.gd -- out.png

func _init() -> void:
	var out := "user://still.png"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	var root_node := Node2D.new()
	root.add_child(root_node)
	var bg := ColorRect.new()
	bg.color = Color(0.13, 0.11, 0.2)
	bg.size = Vector2(1920, 1080)
	root_node.add_child(bg)
	var def: Dictionary = GameData.opponent("metronome")
	var face := {"eyes": "open", "lid": 0.3, "brow": 0.2, "mouth": "smirk", "look": 0.0}
	var opp := BoxerView.new()
	opp.view = "front"
	opp.set_look(def.look)
	opp.pose = {"sx": 960, "sy": 640, "scale": 1.55, "gL": {"x": 70, "y": -205, "z": 1.0}, "gR": {"x": -70, "y": -205, "z": 1.0}, "face": face, "squash": 1.0}
	root_node.add_child(opp)
	var pl := BoxerView.new()
	pl.view = "back"
	var plook := {"skin": "#c98a62", "skinShade": "#93603f", "hair": "#2a1c14", "hairStyle": "short", "shorts": "#0f8f7a", "trim": "#f4f1e8", "gloves": "#16b59a", "shoulders": 1.1, "neck": 1.1, "headScale": 1.0}
	pl.set_look(plook)
	pl.pose = {"sx": 960, "sy": 1190, "scale": 1.35, "gL": {"x": -70, "y": -300, "z": 1.0}, "gR": {"x": 70, "y": -300, "z": 1.0}, "face": {}, "squash": 1.0}
	root_node.add_child(pl)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out)
	print("saved ", out, " ", img.get_size())
	quit()
