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
	GameData.write_save(keep)
	get_tree().quit()
