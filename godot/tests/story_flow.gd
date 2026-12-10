extends Node
## Story flow check: pages built from the save and the last fight result.
## Run as a scene, so the autoloads (Sound) exist: godot --headless --path . res://tests/story_flow.tscn

func _pages(n: int, tries: int, result: String) -> Array:
	var sv := GameData.load_save(); sv.story = n; sv.tries = tries; GameData.write_save(sv)
	GameData.story_result = result
	var s: Node2D = load("res://scenes/story.gd").new()
	s.story = GameData.load_json("res://data/story.json")
	s.save = GameData.load_save()
	s._build()
	var out: Array = []
	for p in s.pages: out.append(p.kind + ":" + String(p.get("opp", p.get("who", p.get("title", "")))))
	s.free()
	return out

func _ready() -> void:
	var keep := GameData.load_save()
	var a := _pages(0, 0, "")
	print("start  ", a[0], " ", a[-1], " ", a.size())
	var b := _pages(0, 0, "win")
	print("win1   ", b, " save=", GameData.load_save())
	var c := _pages(1, 0, "lose")
	print("lose   ", c, " save=", GameData.load_save())
	var d := _pages(15, 0, "win")
	print("ch5    ", d, " save=", GameData.load_save())
	var f := _pages(23, 0, "win")
	print("final  ", f.slice(-2), " save=", GameData.load_save())
	var e := _pages(4, 0, "")
	print("ch2    ", e.slice(0, 2), " ", e[-1])
	var g := _pages(16, 0, "win")  # Kazimir beaten: the ice
	print("ice    ", g.slice(0, 6))
	var h := _pages(48, 0, "win")  # the Referee beaten: the ending
	print("ending ", h.slice(-3), " ", h.size())
	var j := _pages(47, 0, "win")  # Sam beaten: the last super, then the boss's chapter
	print("boss   ", j.slice(0, 8))
	# a save from before 2.0: 16 fights of the old story (up to the Empress) and Kiki beaten in free fight
	var old := GameData.load_save(); old.story = 16; old.storyV = 0; old.beaten = {"kiki": 1}
	GameData.write_save(old)
	print("migrate story=", GameData.load_save().story)
	GameData.write_save(keep)
	get_tree().quit()
