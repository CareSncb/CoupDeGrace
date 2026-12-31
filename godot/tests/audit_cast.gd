extends SceneTree
## Actual game renderer, isolated stage. No screen captures of a mocked renderer.
## Usage: godot --path godot --script res://tests/audit_cast.gd -- /absolute/output [id]
const W := 236
const H := 300
const PHASES := ["guard","prewind","wind","ready","contact","follow","open","hit","down"]
var vp: SubViewport
var stage: Node2D
var dest: String
var specs: Array = []

func _init() -> void: call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	dest = args[0] if args.size()>0 else "/tmp/cdg-audit"
	DirAccess.make_dir_recursive_absolute(dest)
	vp = SubViewport.new()
	vp.size=Vector2i(W,H)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.canvas_transform=Transform2D(0.0,Vector2(.345,.345),0.0,Vector2(W*.5-960*.345,H-48-788*.345))
	stage=Node2D.new()
	vp.add_child(stage)
	RetroStyle.enabled=true
	RetroStyle.pixelated=false
	var ids: Array=[]
	for c in GameData.circuits(): ids.append_array(c.opponents)
	if args.size()>1:ids=[args[1]]
	for id in ids:
		await _capture(id)
	var f:=FileAccess.open(dest+"/index.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(specs,"  "))
	print("CAPTURED ",specs.size()," opponents / ",specs.size()*PHASES.size()," key poses")
	quit()

func _capture(id: String) -> void:
	var def:=GameData.opponent(id)
	var info:=ArcadeSprite.atlas_info(id)
	var sig:String=OpponentMotion.profile(id).get("signature",info.get("signature",""))
	if sig.is_empty():
		var weak: Array=def.get("weakSpot",{}).get("moves",[])
		sig=String(weak[0]) if not weak.is_empty() else String(def.moves.keys()[0])
	var mv:Dictionary=def.moves.get(sig,def.moves.values()[0])
	var v:=BoxerView.new()
	v.set_look(def.look)
	v.enable_bitmap(id)
	stage.add_child(v)
	v.set_process(false)
	var a:=BoxAnimator.new("front")
	var o:=OpponentAI.new(def,Rng.new(7),GameData.difficulty("normal"))
	var memo:={"hitN":1,"hitDir":1.0,"hitHigh":true,"hitBig":true,"fall":BoxAnimator.FALL_KINDS[(absi(id.hash())+1)%4]}
	var strip:=Image.create(W*PHASES.size(),H,false,Image.FORMAT_RGBA8)
	strip.fill(Color("#263748"))
	var ms: Array=[]
	var t:=0.0
	for i in PHASES.size():
		var phase:String=PHASES[i]
		var state:=phase
		var frame:=0
		var dur:=30
		match phase:
			"guard": state="guard";dur=50;frame=12
			"prewind": state="telegraph";dur=int(mv.telegraph);frame=roundi(dur*.20)
			"ready": state="telegraph";dur=int(mv.telegraph);frame=maxi(0,dur-1)
			"wind": state="telegraph";dur=int(mv.telegraph);frame=posmod(roundi(dur*.72),maxi(1,dur))
			"contact": state="active";dur=int(mv.active);frame=0
			"follow": state="active";dur=int(mv.active);frame=maxi(0,dur-1)
			"open": state="recover";dur=int(mv.get("recovery",24));frame=clampi(roundi(dur*.5),0,maxi(0,dur-1))
			"hit": state="hit";dur=18;frame=1
			"down": state="down";dur=90;frame=45
		o.move=mv
		o.set_state(state,dur)
		o.f=frame
		var to:=BoxAnimator.opponent_target(o,t,0.0,memo)
		a.update(1.0/60.0,to)
		var po:=a.pose()
		po.merge({"sx":960.0,"sy":535.0,"scale":.88},true)
		v.pose=po
		v.bitmap_frame=ArcadeSprite.opponent_frame(o,memo)
		v.bitmap_state=state
		v.combat_frame=frame
		v.combat_duration=dur
		v.combat_hand=String(mv.get("hand","R"))
		v.combat_family=String(mv.get("anim","jab"))
		v.combat_move=String(mv.get("id",""))
		v.combat_time=t
		v.glow=to.get("glow")
		v.opacity=float(to.get("alpha",1.0))
		v._process(0.016)
		await process_frame
		await RenderingServer.frame_post_draw
		var img:=vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		# A stable floor line makes planted feet and sliding easy to compare.
		for x in W: strip.set_pixel(i*W+x,H-48,Color("#4f6979"))
		strip.blend_rect(img,Rect2i(0,0,W,H),Vector2i(i*W,0))
		ms.append({"phase":phase,"state":state,"frame":frame,"duration":dur,"sprite":v.bitmap_frame.duplicate()})
		t+=.2
	strip.save_png(dest+"/"+id+".png")
	specs.append({"id":id,"name":def.nickname,"signature":sig,"label":mv.get("label",sig),"family":mv.get("anim","jab"),"poses":ms})
	v.queue_free()
	await process_frame
	print("rendered ",id," ",sig)
