extends SceneTree
## Story flow check: pages built from the save and the last fight result. Run: godot -s tests/story_flow.gd

func _pages(n: int, tries: int, result: String) -> Array:
	GameData.write_save({"story": n, "tries": tries})
	GameData.story_result = result
	var s: Node2D = load("res://scenes/story.gd").new()
	s.story = GameData.load_json("res://data/story.json")
	s.save = GameData.load_save()
	s._build()
	var out: Array = []
	for p in s.pages: out.append(p.kind + ":" + String(p.get("opp", p.get("who", p.get("title", "")))))
	s.free()
	return out

func _init() -> void:
	var a := _pages(0, 0, "")
	print("start  ", a[0], " ", a[-1], " ", a.size())
	var b := _pages(0, 0, "win")
	print("win1   ", b, " save=", GameData.load_save())
	var c := _pages(1, 0, "lose")
	print("lose   ", c, " save=", GameData.load_save())
	var d := _pages(15, 0, "win")
	print("final  ", d.slice(-2), " save=", GameData.load_save())
	var e := _pages(4, 0, "")
	print("ch2    ", e.slice(0, 2), " ", e[-1])
	GameData.write_save({"story": 0, "tries": 0})
	quit()
