extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",label)
func _init() -> void: call_deferred("_run")
func _run() -> void:
	check(not RetroStyle.pixelated,"HD default")
	check(load("res://assets/hd/player.webp").get_size() == Vector2(1280,960),"HD player")
	check(load("res://assets/hd/referee.webp").get_size() == Vector2(1600,800),"HD referee")
	check(load("res://assets/hd/phare.webp").get_width() > 1600,"menu key art")
	var t := GameData.tuning()
	for hand in ["L","R"]:
		for high in [true,false]:
			var p := Player.new(t)
			p.start({"type":"punch","hand":hand,"high":high},[])
			var a := PunchMotion.sample(p,t)
			check(a.hand == hand and a.high == high and a.reach == 0.0,"initial punch")
			p.f = int(t.punch.startup)
			var b := PunchMotion.sample(p,t)
			check(is_equal_approx(b.reach,1.0),"contact envelope")
			p.f += int(t.punch.active)+7
			check(PunchMotion.sample(p,t).reach < 0.01,"return guard")
	var p := Player.new(t)
	p.state = "super"; p.punch = {"hand":"R","high":true,"level":1,"super":true}
	var lv: Dictionary = t.super.levels[0]
	p.f = p.super_startup(lv)
	check(PunchMotion.sample(p,t).hand == "R" and PunchMotion.sample(p,t).reach == 1.0,"super first contact")
	if lv.hits > 1:
		p.f += p.super_spacing(lv)
		check(PunchMotion.sample(p,t).hand == "L" and PunchMotion.sample(p,t).reach == 1.0,"super second contact")
	check(Referee.pose_frame("out",false,9,0,-1)==0,"referee present at guard")
	check(Referee.pose_frame("count",true,0,1,-1)==1,"referee walking")
	check(Referee.pose_frame("count",false,0,4,-1)==3,"referee counting")
	check(Referee.pose_frame("count",false,0,9,0.5)==6,"referee kick")
	check(Referee.pose_frame("stop",false,0,0,-1)==7,"referee stop")
	var story: Dictionary = GameData.load_json("res://data/story.json")
	check(story.FIGHTS.size()==49 and story.CHAPTERS.size()==12,"full campaign")
	for f in story.FIGHTS:
		check(not GameData.opponent(f.opp).is_empty() and not f.before.is_empty() and not f.win.is_empty(),f.opp)
	var v := BoxerView.new()
	v.view = "back"
	v.enable_bitmap("player")
	root.add_child(v)
	check(v._punch_parts.size()==2,"both separated punch assets")
	v.free()
	print("HD presentation checks: %d; failures: %d" % [checks,failures])
	quit(1 if failures else 0)
