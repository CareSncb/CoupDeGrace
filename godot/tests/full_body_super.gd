extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _init() -> void:call_deferred("_run")
func _run() -> void:
	var all: Dictionary = GameData.load_json("res://data/stance_anchors.json")
	check(all.size()==49,"all opponents")
	var t := GameData.tuning()
	for id in GameData.all_opponent_ids():
		var fs: Array=all[id]
		check(fs.size()==int(ArcadeSprite.atlas_info(id).rows)*4,id+" all frames")
		var v := BoxerView.new()
		v.set_look(GameData.opponent(id).look)
		v.enable_bitmap(id)
		root.add_child(v)
		v.pose=BoxAnimator.new("front").pose()
		v.pose.merge({"sx":960.0,"sy":535.0,"scale":.88},true)
		for f in fs.size():
			# Includes mirrored attacks, normal guard and every terminal drawing.
			v.bitmap_frame=ArcadeSprite.frame(f,f%2==1)
			v._process(0.016)
			check(v._stance.visible and v._stance.leg_data.size()==2,id+" leg geometry "+str(f))
			for d in v._stance.leg_data:
				check(d.radius>0 and d.top.is_finite() and d.knee.is_finite() and d.foot.is_finite(),id+" finite stance")
		v.free()
	var styles: Dictionary = {}
	for i in t.super.levels.size():
		var lv: Dictionary=t.super.levels[i]
		var p := Player.new(t)
		p.state="super"; p.punch={"hand":"R","high":true,"level":i+1,"super":true}
		var n := int(lv.hits)
		var start := p.super_startup(lv)
		var spacing := p.super_spacing(lv)
		for j in n:
			p.f=start+j*spacing
			var q := PunchMotion.sample(p,t)
			styles[q.style]=true
			check(q.blow==j and q.reach==1.0 and q.hand==("L" if j%2 else "R"),String(lv.id)+" contact "+str(j))
			check(PunchMotion.path(Vector2(50,90),Vector2(100,-80),1.0,q.style,1.0).is_equal_approx(Vector2(100,-80)),String(lv.id)+" target")
			check(PunchMotion.path(Vector2(50,90),Vector2(100,-80),0.0,q.style,1.0).is_equal_approx(Vector2(50,90)),String(lv.id)+" rest")
		p.f=start+(n-1)*spacing+40
		check(PunchMotion.sample(p,t).reach<.01,String(lv.id)+" recovery")
	check(styles.size()>=6,"six distinct attack trajectories")
	var v := BoxerView.new()
	v.view="back"
	v.set_look(GameData.player_look(GameData.load_save(),GameData.gear().gloves[0],{}))
	v.enable_bitmap("player")
	root.add_child(v)
	check(v._dual_parts.size()==2 and v._super_atlas!=null,"two separate illustrated arms and eight poses")
	v.pose=BoxAnimator.new("back").pose()
	v.pose.merge({"sx":960.0,"sy":1175.0,"scale":1.02},true)
	var p := Player.new(t)
	p.state="super";p.punch={"hand":"R","high":true,"level":3,"super":true}
	p.f=p.super_startup(t.super.levels[2])
	v.punch_visual=PunchMotion.sample(p,t)
	v.punch_target=Vector2(960,300)
	v._process(0.016)
	check(v._bitmap_arm.visible and v._bitmap_arm2.visible and v._live_fists.size()==2,"hammer draws both gloves")
	v.free()
	print("Full-body and super checks: %d; failures: %d"%[checks,failures])
	quit(1 if failures else 0)
