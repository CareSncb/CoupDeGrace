extends SceneTree
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _init()->void:call_deferred("_run")
func _run()->void:
	var cast: Dictionary=GameData.load_json(OpponentMotion.CAST_FILE)
	check(cast.size()==49,"full cast")
	var extra_count:=0
	var modes:={}
	for id in GameData.all_opponent_ids():
		var p:=OpponentMotion.profile(id)
		var def:=GameData.opponent(id)
		check(def.moves.has(p.signature),id+" signature")
		check(p.family==def.moves[p.signature].anim,id+" family")
		modes[p.mode]=true
		var extra:bool=p.get("extra",false)
		if extra:
			extra_count+=1
			check(ResourceLoader.exists("res://assets/sprites_extra/%s.png"%id),id+" extra atlas")
			check(p.extra_anchors.size()==2,id+" anchors")
		var ai:=OpponentAI.new(def,Rng.new(7),GameData.difficulty("normal"))
		for mv in def.moves.values():
			ai.move=mv
			for st in ["telegraph","active","recover"]:
				var dur:=int(mv.telegraph if st=="telegraph" else (mv.active if st=="active" else mv.recovery))
				ai.set_state(st,dur)
				for f in maxi(1,dur):
					ai.f=f
					var m:=OpponentMotion.sample(st,f,dur,mv.hand,float(f)/60,mv.anim,float(def.look.get("shoulders",1.0)),id,mv.id)
					check(Vector2(m.shift).is_finite() and Vector2(m.stretch).is_finite() and is_finite(float(m.turn)),id+" finite")
					var cel:=ArcadeSprite.opponent_frame(ai,{})
					check(int(cel.frame)>=0 and int(cel.frame)<int(ArcadeSprite.atlas_info(id).rows)*4,id+" frame")
					if st=="active" and f==0 and mv.id==p.signature:
						check(not extra or cel.get("extra",-1)==1,id+" exact extra impact")
					if st=="recover" and f>=ceil(dur*.28) and f<dur:
						check(cel.frame==10,id+" visible opening")
	check(extra_count==5,"five new illustrated atlas pairs")
	check(modes.size()>=30,"distinct individual movement families")
	print("Cast animation checks: %d; failures: %d; authored modes: %d"%[checks,failures,modes.size()])
	quit(1 if failures else 0)
