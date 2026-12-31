class_name BoxerView
extends Node2D
## Draws one boxer, cartoon style, from a pose (see animator.gd) and a look (opponent JSON "look").
## view "front": the opponent facing the camera; view "back": the player seen from behind.
## Local units: origin at the waist, y up is negative; the node's scale sets the on-screen size.
##
## Each body part is a child node that keeps its drawing until its shape changes (a quantised key):
## the head, the gloves and the torso mostly just move, which costs nothing. Only the arms, whose
## shape follows the gloves every frame, are redrawn each frame.

## A cached drawing: repainted only when its key changes.
class Part extends Node2D:
	var paint: Callable
	var key = null

	func want(k) -> void:
		if k != key:
			key = k
			queue_redraw()

	func _draw() -> void:
		paint.call(self)


@export var view := "front"
var look: Dictionary = {}
var pose: Dictionary = {}
var glow = null  # {side: -1|0|1, color: Color, amount: 0..1} attack cue on a glove
var opacity := 1.0
## 0..1: the gloves burn (the Coup de grâce arrow is lit).
var fire := 0.0
var _fire_t := 0.0
## The element of the burning gloves (tuning.elements): feu, glace or foudre.
var element := "feu"
## 0..1 statuses drawn on the body: ice crust and slowness, electric jolts.
var frost := 0.0
var shock := 0.0
## The arm lock: which glove is cuffed and dead (-1 / 1 by screen side as _glove_of, 0: none), 0..1.
var cuff_side := 0.0
var cuff := 0.0
## 0..1 charred by the fire finish.
var soot := 0.0
var _fx_p: Part     # statuses, over everything
var rim := Color(0.55, 1.0, 0.85)  # arena rim light colour

var _skin: Dictionary
var _gloves: Dictionary
var _trim: Dictionary
var _shorts: Dictionary
var _hair: Dictionary
var _boots: Dictionary
var _cuff: Dictionary
var _top: Dictionary

var _legs_p: Part
var _body: Node2D
var _torso_p: Part
var _shorts_p: Part
var _neck_p: Part
var _head_p: Part
var _arm_p := {}    # side -> Part (redrawn every frame)
var _glove_p := {}  # side -> Part (unit glove, placed and scaled by depth)
var _flame_p := {}  # side -> [behind, front] Parts under the glove, redrawn while burning
var _kick_p: Part   # the kicking leg, in front of everything
var bitmap_id := ""
var bitmap_texture: Texture2D
var bitmap_frame := {"frame": 0, "flip": false}
var bitmap_state := "guard"
var _bitmap: Sprite2D
var _bitmap_fx: Part
var _bitmap_arm: Sprite2D
var _bitmap_arm2: Sprite2D
var _player_arms: PlayerArms
var _stance: StanceRig
var _stance_frames: Array = []
var _super_atlas: Texture2D
var _super_torso: Texture2D
var _dual_parts := {}
var _live_fists := {}
var _motion := {}
var combat_frame := 0
var combat_duration := 1
var combat_hand := "R"
var combat_family := "jab"
var combat_move := ""
var _cast_profile: Dictionary = {}
var _extra_atlas: Texture2D
var _extra_frames: Array = []
var combat_time := 0.0
var _hd_atlas: Texture2D
var _punch_parts := {}
var punch_visual := {}
var punch_target := Vector2.ZERO
var _fist_local := Vector2.ZERO
var _fist_side := 0.0
const HD_CELL := 320.0

func enable_bitmap(id: String) -> void:
	bitmap_id = id
	bitmap_texture = ArcadeSprite.texture_for(id)
	if id != "player" and not RetroStyle.pixelated:
		var all: Dictionary = GameData.load_json("res://data/stance_anchors.json")
		_stance_frames = all.get(id,[])
		_cast_profile=OpponentMotion.profile(id)
		_extra_frames=_cast_profile.get("extra_anchors",[])
		var extra_path := "res://assets/sprites_extra/%s.png" % id
		if ResourceLoader.exists(extra_path): _extra_atlas=load(extra_path)
	if id == "player" and not RetroStyle.pixelated and ResourceLoader.exists("res://assets/hd/player.webp"):
		_hd_atlas = load("res://assets/hd/player.webp")
		var anchors: Dictionary = GameData.load_json("res://assets/hd/punch_anchors.json")
		for kind in ["high","body"]:
			if anchors.has(kind) and ResourceLoader.exists("res://assets/hd/punch_%s_arm.webp" % kind):
				_punch_parts[kind] = {"body":load("res://assets/hd/punch_%s_torso.webp" % kind),"arm":load("res://assets/hd/punch_%s_arm.webp" % kind),"pivot":Vector2(anchors[kind].pivot[0],anchors[kind].pivot[1]),"fist":Vector2(anchors[kind].fist[0],anchors[kind].fist[1])}
		if ResourceLoader.exists("res://assets/hd/super_poses.webp"):
			_super_atlas = load("res://assets/hd/super_poses.webp")
			_super_torso = load("res://assets/hd/super_dual_torso.webp")
			var sd: Dictionary = GameData.load_json("res://assets/hd/super_anchors.json")
			for key in ["left","right"]:
				var a: Dictionary = sd[key]
				_dual_parts[key] = {"arm":load("res://assets/hd/super_%s_arm.webp" % key),"pivot":Vector2(a.pivot[0],a.pivot[1]),"fist":Vector2(a.fist[0],a.fist[1])}
	if _bitmap != null: _bitmap.texture = bitmap_texture


func _ready() -> void:
	_legs_p = _part(self, _paint_legs)
	_stance = StanceRig.new()
	_stance.configure(bitmap_id,look)
	_stance.visible = false
	add_child(_stance)
	_body = Node2D.new()
	add_child(_body)
	_torso_p = _part(_body, _paint_torso)
	_shorts_p = _part(_body, _paint_shorts)
	_neck_p = _part(_body, _paint_neck)
	_head_p = _part(_body, _paint_head)
	for sd in [-1.0, 1.0]:
		_arm_p[sd] = _part(_body, _paint_arm.bind(sd))
		_glove_p[sd] = _part(_body, _paint_glove.bind(sd))
		var back_f := _part(_glove_p[sd], _paint_flame.bind(sd, false))
		back_f.show_behind_parent = true
		_flame_p[sd] = [back_f, _part(_glove_p[sd], _paint_flame.bind(sd, true))]
	_kick_p = _part(self, _paint_kick)
	_fx_p = _part(self, _paint_status)
	_bitmap = Sprite2D.new()
	_bitmap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if RetroStyle.pixelated else CanvasItem.TEXTURE_FILTER_LINEAR
	_bitmap.region_filter_clip_enabled = true
	_bitmap.texture = bitmap_texture
	_bitmap.region_enabled = true
	_bitmap.visible = false
	add_child(_bitmap)
	_bitmap_arm = Sprite2D.new()
	_bitmap_arm.centered = false
	_bitmap_arm.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bitmap_arm.visible = false
	add_child(_bitmap_arm)
	_bitmap_arm2 = Sprite2D.new()
	_bitmap_arm2.centered = false
	_bitmap_arm2.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bitmap_arm2.visible = false
	add_child(_bitmap_arm2)
	_player_arms = PlayerArms.new()
	_player_arms.is_player = view=="back"
	_player_arms.visible = false
	add_child(_player_arms)
	_bitmap_fx = _part(self, _paint_bitmap_fx)
	_bitmap_fx.visible = false
	move_child(_fx_p, get_child_count() - 1)
	_order(false)


func _part(parent: Node, f: Callable) -> Part:
	var p := Part.new()
	p.paint = f
	parent.add_child(p)
	return p


func set_look(l: Dictionary) -> void:
	look = l
	_skin = Vec.pal(Color.html(l.skin), rim)
	_skin.shade = Color.html(l.get("skinShade", l.skin)).lerp(_skin.shade, 0.35)
	_gloves = Vec.pal(Color.html(l.gloves), rim)
	_trim = Vec.pal(Color.html(l.get("trim", "#ffffff")), rim)
	_shorts = Vec.pal(Color.html(l.shorts), rim)
	_hair = Vec.pal(Color.html(l.get("hair", "#222222")), rim)
	_boots = Vec.pal(Color.html(l.get("boots", l.shorts)), rim)
	_cuff = Vec.pal(Color.html(l.get("gloveTrim", l.get("trim", "#ffffff"))), rim)
	_top = Vec.pal(Color.html(l.top), rim) if l.has("top") else {}
	for c in _all_parts(): c.key = null


func _all_parts() -> Array:
	var out: Array = [_legs_p, _torso_p, _shorts_p, _neck_p, _head_p]
	out.append_array(_arm_p.values())
	out.append_array(_glove_p.values())
	return out.filter(func(x): return x != null)


func L(k: String, d: float = 1.0) -> float:
	return float(look.get(k, d))


func P(k: String, d: float = 0.0) -> float:
	return float(pose.get(k, d))


## Child order sets the drawing order. Front: body, then the arms, the nearer glove last.
## Back: the arms go behind the back.
func _order(swap: bool) -> void:
	var seq: Array
	var arms: Array = []
	var sides := [1.0, -1.0] if swap else [-1.0, 1.0]
	for sd in sides: arms.append_array([_arm_p[sd], _glove_p[sd]])
	if view == "front": seq = [_torso_p, _shorts_p, _neck_p, _head_p] + arms
	else: seq = arms + [_torso_p, _shorts_p, _neck_p, _head_p]
	for i in seq.size(): _body.move_child(seq[i], i)


func _process(_dt: float) -> void:
	if look.is_empty() or pose.is_empty() or _body == null: return
	_fire_t += _dt
	# ice tints the whole body pale blue; a jolt flickers it white and black
	var tint := Color(1, 1, 1).lerp(Color(0.72, 0.9, 1.18), frost * 0.55).lerp(Color(0.42, 0.37, 0.35), soot * 0.7)
	if shock > 0.01:
		var fl := 0.5 + 0.5 * sin(_fire_t * 75.0)
		tint = tint.lerp(Color(1.35, 1.3, 0.85) if fl > 0.5 else Color(0.55, 0.55, 0.7), shock * 0.3)
	modulate = Color(tint.r, tint.g, tint.b, opacity)
	var jolt := Vector2(sin(_fire_t * 97.0), cos(_fire_t * 83.0)) * 7.0 * shock
	position = Vector2(P("sx") + P("x"), P("sy") + P("y")) + jolt
	rotation = P("lean") + P("rot")
	var s := P("scale", 1.0)
	# flipX: spinning on himself; sqX / sqY: the KO finishes squash and stretch the whole body
	scale = Vector2(s * P("flipX", 1.0) * P("sqX", 1.0), s * L("height", 1.0) * P("sqY", 1.0))
	if _update_bitmap(): return
	# Custom equipment uses the continuous original rig rather than the fixed atlas.
	if view == "back" and not punch_visual.is_empty() and float(punch_visual.reach) > 0.02:
		var hand: String = punch_visual.hand
		var goal := to_local(punch_target)
		var g: Dictionary = pose.gL if hand == "L" else pose.gR
		var reach: float = punch_visual.reach
		var v := PunchMotion.path(Vector2(g.x,g.y),goal,reach,String(punch_visual.get("style","jab")),-1.0 if hand=="L" else 1.0)
		g.x = v.x; g.y = v.y
		if punch_visual.get("dual",false):
			var other: Dictionary = pose.gR if hand=="L" else pose.gL
			var vv := PunchMotion.path(Vector2(other.x,other.y),goal+Vector2(45 if hand=="L" else -45,0),reach,String(punch_visual.style),1.0 if hand=="L" else -1.0)
			other.x=vv.x;other.y=vv.y
		var active_sd := -1.0 if hand == "L" else 1.0
		_body.move_child(_arm_p[active_sd], _body.get_child_count()-1)
		_body.move_child(_glove_p[active_sd], _body.get_child_count()-1)
	elif view == "back":
		_order(false)
	_body.scale = Vector2(1.0, P("squash", 1.0))
	_legs_p.want(Vector3i(roundi(P("crouch")), roundi(P("hip")), roundi(P("kick") * 8.0)))
	_kick_p.visible = absf(P("kick")) > 0.06
	if _kick_p.visible: _kick_p.queue_redraw()
	_torso_p.want(Vector2i(roundi(P("twist") * 60.0), roundi(P("sh") * 0.5)))
	_shorts_p.want(Vector2i(roundi(P("twist") * 60.0), roundi(P("hip"))))
	_neck_p.want(Vector2i(roundi(P("headX") * 0.3), roundi(P("crouch") * 0.5)))
	_head_p.transform = Head.xform(pose, look)
	_head_p.want(_face_key())
	if view == "front": _order(pose.gL.z < pose.gR.z)  # gL is on screen side +1
	for sd in [-1.0, 1.0]:
		var G := _glove_of(sd)
		var g: Part = _glove_p[sd]
		g.position = Vector2(G.x, G.y)
		g.scale = Vector2.ONE * maxf(0.3, G.z) * L("gloveScale", 1.0)
		g.want(0)
		for fp in _flame_p[sd]:
			fp.visible = fire > 0.01
			if fp.visible: fp.queue_redraw()
		_arm_p[sd].queue_redraw()
	_fx_p.scale = _body.scale
	_fx_p.visible = frost > 0.01 or shock > 0.01 or cuff > 0.01
	if _fx_p.visible: _fx_p.queue_redraw()


func _bitmap_size() -> float:
	return 550.0 if view == "back" else ArcadeSprite.size_for(bitmap_id)

func _bitmap_bottom() -> float:
	return 105.0 if view == "back" else 130.0

func _update_bitmap() -> bool:
	var use_bitmap := bitmap_texture != null and RetroStyle.enabled
	_stance.visible = use_bitmap and view=="front" and not _stance_frames.is_empty() and not RetroStyle.pixelated
	_live_fists.clear()
	_player_arms.visible = false
	_bitmap_arm2.visible = false
	_bitmap.visible = use_bitmap
	_bitmap_fx.visible = use_bitmap
	_bitmap_arm.visible = false
	_body.visible = not use_bitmap
	_legs_p.visible = not use_bitmap
	_fist_side = 0.0
	if not use_bitmap: return false
	_kick_p.visible = false
	var n: int = int(bitmap_frame.get("frame", 0))
	var hd := _hd_atlas != null and not RetroStyle.pixelated
	var cell := HD_CELL if hd else float(ArcadeSprite.CELL)
	_bitmap.texture = _hd_atlas if hd else bitmap_texture
	_bitmap.region_enabled = true
	_bitmap.region_rect = Rect2((n % 4) * cell, int(n / 4) * cell, cell, cell)
	var extra_n := int(bitmap_frame.get("extra",-1))
	if extra_n>=0 and _extra_atlas!=null and extra_n<_extra_frames.size():
		_bitmap.texture=_extra_atlas
		_bitmap.region_rect=Rect2(extra_n*cell,0,cell,cell)
	else:extra_n=-1
	_bitmap.flip_h = bool(bitmap_frame.get("flip", false))
	var size := _bitmap_size()
	_bitmap.scale = Vector2.ONE * (size / cell)
	_bitmap.position = Vector2(0, _bitmap_bottom() - size / 2.0)
	var terminal := bitmap_state in ["down", "ko", "getup"] or absf(P("rot")) > 0.01
	position = Vector2(P("sx") + P("x") * (0.98 if view == "back" else 0.72), P("sy") + P("y") * (1.0 if terminal else 0.62))
	rotation = P("lean") * (1.5 if terminal else 0.34) + P("rot")
	if terminal: scale.y *= clampf(P("squash", 1.0), 0.52, 1.05)
	if _stance.visible:
		_motion = OpponentMotion.sample(bitmap_state,combat_frame,combat_duration,combat_hand,combat_time,combat_family,L("shoulders"),bitmap_id,combat_move)
		position += Vector2(_motion.shift)
		rotation += float(_motion.turn)
		scale *= Vector2(_motion.stretch)
		var joins: Array = _extra_frames[extra_n] if extra_n>=0 else _stance_frames[clampi(n,0,_stance_frames.size()-1)]
		var guard: Array = _stance_frames[0]
		var mid := Vector2((float(joins[0].x)+float(joins[1].x))*.5,(float(joins[0].y)+float(joins[1].y))*.5)
		var base := Vector2((float(guard[0].x)+float(guard[1].x))*.5,(float(guard[0].y)+float(guard[1].y))*.5)
		if _bitmap.flip_h: mid.x=144.0-mid.x
		var reg := (base-mid)*(size/144.0)
		if not terminal:
			reg.x=clampf(reg.x,-65,65)
			reg.y=clampf(reg.y,-32,32)
			_bitmap.position+=reg
		else:reg=Vector2.ZERO
		var skip := 0
		if n in [12,13] and extra_n<0:
			var limbs: Array = _cast_profile.get("kick_limb",[])
			if limbs.size()==2:
				var painted := int(limbs[n-12])
				if _bitmap.flip_h:painted=-painted
				skip=1 if painted<0 else (2 if painted>0 else 0)
			if bitmap_id=="amaru" and n==13:skip=3
		_stance.update_stance(joins,size,_bitmap_bottom(),_bitmap.flip_h,pose,bitmap_state,combat_frame,combat_duration,combat_time,position,scale,reg,guard,skip,float(_motion.lift),float(_motion.slide))
		if bitmap_state in ["down","ko"] and combat_frame>=21 and absf(P("rot"))<.01 and P("y")>65.0:
			var bottom_y:=-INF
			for d in _stance.leg_data:
				bottom_y=maxf(bottom_y,to_global(Vector2(d.foot)).y)
			# The resting foot plane must not cross the canvas. A cinematic rotation
			# stays untouched when a player finisher is still playing.
			position.y+=minf(0.0,StanceRig.FLOOR-8.0-bottom_y)*smoothstep(21.0,29.0,float(combat_frame))
	if hd and _player_arms.enabled and bitmap_state in ["idle","guard","block","punch","super","recoil","dodge","duck","slip","hit"]:
		_update_player_rig()
	elif hd and not punch_visual.is_empty() and punch_visual.get("super",false):
		_set_super_pose(size,float(punch_visual.reach))
	_bitmap_fx.queue_redraw()
	_fx_p.visible = frost > 0.01 or shock > 0.01 or cuff > 0.01
	if _fx_p.visible: _fx_p.queue_redraw()
	return true

## Move the shoulder toward contact before extending the forearm. The two
## rigid segments keep the same length at guard, contact and recovery.
func _update_player_rig() -> void:
	_bitmap.visible = false
	_player_arms.visible = true
	var motion := punch_visual
	var reach := float(motion.get("reach",0.0))
	var side := -1.0 if motion.get("hand","R")=="L" else 1.0
	var dual:bool=motion.get("dual",false)
	# Scale remains uniform, even if a procedural torso animation requested squash.
	scale=Vector2.ONE*P("scale",1.0)
	var shift := side*reach if not dual else 0.0
	rotation = P("lean")*0.60 - shift*0.055
	if motion.get("super",false):
		var charge:=float(motion.get("charge",0.0))
		match String(motion.get("style","jab")):
			"hammer","double":position.y+=sin(charge*PI)*22.0-reach*18.0
			"uppercut":position.y+=charge*20.0-reach*14.0
			"hook":rotation-=side*(charge*.045+reach*.04)
			"body":position.y+=reach*15.0
	if reach>0.0:
		var from := to_global(PlayerArms.shoulder(side if not dual else 0.0))
		var delta := punch_target-from
		var distance := delta.length()
		var range_world := PlayerArms.REACH*scale.x*(0.92 if dual else 1.0)
		var lean_in := maxf(0.0,distance-range_world)
		position += delta.normalized()*lean_in*smoothstep(0.0,1.0,reach)
	# Keep the rear silhouette legible without masking the opposing boxer's footwork.
	_player_arms.torso_alpha=1.0
	_player_arms.set_pose(motion,to_local(punch_target),bitmap_state,combat_time,shift)
	for sd in [-1.0,1.0]:
		if _player_arms.arms.has(sd):
			var a:Dictionary=_player_arms.arms[sd]
			if a.active or fire>0.01:_live_fists[sd]=a.fist

func _set_super_pose(size: float, reach: float) -> void:
	if _super_atlas == null: return
	var style: String = punch_visual.style
	var rel: int = punch_visual.rel
	if rel>3 and reach<0.035: return
	var k := float(punch_visual.charge)
	var frame_n := 0
	match style:
		"hammer":frame_n = 1 if k>0.28 else 0
		"double":frame_n = 1 if k>0.65 else 0
		"uppercut":frame_n = 4 if rel<=0 else 5
		"hook":frame_n = 6 if rel<=0 else 7
		_:frame_n = 0 if k<0.7 else 4
	if rel>0 and reach<0.12: frame_n = 4 if style=="uppercut" else 0
	_bitmap.texture = _super_atlas
	_bitmap.region_enabled = true
	_bitmap.region_rect = Rect2(frame_n%4*HD_CELL,int(frame_n/4)*HD_CELL,HD_CELL,HD_CELL)
	_bitmap.flip_h = punch_visual.hand=="L" and style not in ["hammer","double"]
	_bitmap.scale=Vector2.ONE*(size/HD_CELL)
	if rel<0 and style in ["uppercut","double","hammer"]:
		position.y += sin(k*PI)*34.0
		if style=="hammer": position.y -= 80*smoothstep(0.55,1.0,k)

func _paint_bitmap_fx(ci: CanvasItem) -> void:
	if bitmap_texture == null: return
	var size := _bitmap_size()
	var tl := _bitmap.position-Vector2.ONE*size*.5
	var n: int = int(bitmap_frame.get("frame", 0))
	if glow != null and bitmap_state not in ["active","recover"]:
		for sd in [-1.0, 1.0]:
			if glow.side != 0 and glow.side != sd: continue
			var at := tl + ArcadeSprite.glove_pos(n, sd) * size
			if glow.get("foot", false):
				at.y = tl.y + size * 0.73
			elif n==12 and combat_family=="overhead":at=tl+Vector2(.5+sd*.22,.20)*size
			var col: Color = glow.color
			var r := 24.0 + 10.0 * float(glow.amount)
			if view=="front":
				# Small directional flash (no false circular hit indicator). Keep the
				# original red/white/steel cue, and do not obscure the anticipation pose.
				var p:=tl+Vector2(.5+sd*.44,.44 if not glow.get("foot",false) else .76)*size
				var a:=.70*float(glow.amount)
				ci.draw_line(p+Vector2(sd*12,-r*.52),p,Color(col,a),3.0,true)
				ci.draw_line(p,p+Vector2(sd*12,r*.52),Color(col,a),3.0,true)
			else:
				ci.draw_circle(at, r * 1.3, Color(col.r, col.g, col.b, 0.20 * float(glow.amount)))
				ci.draw_arc(at, r, 0, TAU, 28, Color(col.r, col.g, col.b, 0.52 * float(glow.amount)), 3.0, false)
	if view=="front" and bitmap_state=="active" and combat_move==_cast_profile.get("signature","-"):
		var u:=clampf(float(combat_frame)/maxf(1.0,combat_duration-1),0,1)
		var strength:=1.0-smoothstep(.15,.94,u)
		var col:=Color(_cast_profile.get("accent","#f3d9b2"))
		var sd:=-1.0 if combat_hand=="R" else 1.0
		var at:=tl+Vector2(.5-sd*.12,.51)*size
		var mode:=String(_cast_profile.get("mode",""))
		var orient:=Vector2(sd*.8,-.4)
		if combat_family in ["uppercut","dive"]:orient=Vector2(sd*.25,1)
		elif combat_family in ["overhead","body","charge"]:orient=Vector2(sd*.35,-1)
		elif combat_family in ["kick","highkick"]:at.y=tl.y+size*.7
		for i in 3:
			var start:=at+orient*(48.0+i*16.0)+orient.orthogonal()*(i-1)*23
			ci.draw_line(start,start+orient*(38.0+i*10.0),Color(col,.44*strength),3.0-i*.55,true)
		if mode in ["pulse","charge","bolt","flare","crystal","freeze","avalanche","ghost","hover"]:
			ci.draw_arc(at,48.0+30*u,-.2,PI*1.35,20,Color(col,.33*strength),3.0,true)
	if punch_visual.get("super",false):
		var power := maxf(float(punch_visual.get("charge",0))*0.6,float(punch_visual.reach))
		var effect: String = punch_visual.fx
		for sd in [-1.0,1.0]:
			var at := Vector2(_live_fists.get(sd,tl+ArcadeSprite.glove_pos(n,sd)*size))
			var is_active := _live_fists.has(sd)
			if not is_active and not punch_visual.get("dual",false) and (float(punch_visual.reach)>0.05):continue
			match effect:
				"glace":ElementFx.ice_glove(ci,at,43.0,_fire_t,power,sd,true)
				"foudre":ElementFx.zap_glove(ci,at,43.0,_fire_t,power,sd,true)
				"lumiere":
					for j in 3:ci.draw_arc(at,35.0+j*11.0+sin(_fire_t*14+j)*5,0,TAU,32,Color(1.0,.79,.24,.68*power/(j+1)),4,true)
				_:Flame.sparks(ci,at,45.0,_fire_t,power,sd)
			if is_active and float(punch_visual.reach)>.25:
				var col := Color("#a2efff") if effect=="glace" else (Color("#d4c8ff") if effect=="foudre" else Color("#ffb75a"))
				var behind := Vector2(sd*65,100)
				for j in 3:
					var v := behind*float(j+1)*.52
					ci.draw_line(at+v,at+v*1.8,Color(col,.26*power),5-j,true)
	if fire > 0.01:
		for sd in [-1.0, 1.0]:
			var at := Vector2(_live_fists.get(sd,tl + ArcadeSprite.glove_pos(n, sd) * size))
			match element:
				"glace": ElementFx.ice_glove(ci, at, 36.0, _fire_t, fire, sd, true)
				"foudre": ElementFx.zap_glove(ci, at, 36.0, _fire_t, fire, sd, true)
				_: Flame.sparks(ci, at, 36.0, _fire_t, fire, sd)


func _face_key() -> String:
	var F: Dictionary = pose.get("face", {})
	var k := "%s|%s|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%s" % [F.get("eyes", ""), F.get("mouth", ""), roundi(F.get("lid", 0.0) * 20), roundi(F.get("brow", 0.0) * 20),
		roundi(F.get("browIn", 0.0) * 20), roundi(F.get("look", 0.0) * 8), roundi(F.get("sweat", 0.0) * 10), roundi(F.get("damage", 0.0) * 10),
		roundi(F.get("blush", 0.0) * 10), roundi(F.get("pupil", 1.0) * 10), roundi(P("flash") * 10), roundi(P("jaw") * 10), F.get("stars", false)]
	var moving: bool = F.get("eyes") == "dizzy" or F.get("mouth") in ["pant", "wobble"] or F.get("sweat", 0.0) > 0.05 or F.get("stars", false) or look.get("hairStyle") == "ponytail"
	if moving: k += "|%d" % int(P("time") * 30.0)
	return k


func _glove_of(side: float) -> Dictionary:
	if view == "back": return pose.gL if side < 0 else pose.gR
	return pose.gR if side < 0 else pose.gL


# ---------------------------------------------------------------- body parts

func _paint_legs(ci: CanvasItem) -> void:
	var crouch := P("crouch")
	var spread := 58.0 + P("hip") * 0.3
	var ksd := signf(P("kick")) if absf(P("kick")) > 0.06 else 0.0  # that leg is drawn by _paint_kick
	for sd in [-1.0, 1.0]:
		if sd == ksd: continue
		var hipj := Vector2(sd * 42 + P("hip") * 0.5, 40)
		var knee := Vector2(sd * (spread + 6) + P("hip") * 0.2, 170 + crouch * 0.4)
		var ankle := Vector2(sd * (spread + 2), 290)
		Vec.cel(ci, Vec.limb(knee, ankle, 30, 20, 7, 0.3), _skin, 5, 0.8)
		Vec.cel(ci, Vec.limb(hipj, knee, 44, 31, 6, 0.45), _skin, 5, 0.9)
		# boot with a sole and laces
		var b := Vec.path(ankle + Vector2(-26 * sd, -48)).line(ankle + Vector2(26 * sd, -48)).quad(ankle + Vector2(34 * sd, 10), ankle + Vector2(40 * sd, 30)).line(ankle + Vector2(-34 * sd, 30)).quad(ankle + Vector2(-30 * sd, 0), ankle + Vector2(-26 * sd, -48)).done()
		Vec.cel(ci, b, _boots, 5, 0.6)
		Vec.fill(ci, Vec.path(ankle + Vector2(-36, 24)).line(ankle + Vector2(42, 24)).line(ankle + Vector2(40, 34)).line(ankle + Vector2(-36, 34)).done(), Color(0.95, 0.95, 0.95))
		for i in 3:
			Vec.taper(ci, PackedVector2Array([ankle + Vector2(-10, -38 + i * 14), ankle + Vector2(10, -32 + i * 14)]), 3 * 1.4, _boots.line)


## A kick toward the camera: the thigh comes up, the shin points at the player and the boot sole
## grows as it nears (front view). ext 0..1; kickH lifts it from the body to the face.
func _paint_kick(ci: CanvasItem) -> void:
	var k := P("kick")
	var sd := signf(k)
	var ext := clampf(absf(k), 0.0, 1.1)
	var hi := P("kickH")
	var spread := 58.0 + P("hip") * 0.3
	var hipj := Vector2(sd * 42 + P("hip") * 0.5, 40)
	var stand_knee := Vector2(sd * (spread + 6), 170 + P("crouch") * 0.4)
	var chamber := minf(1.0, ext / 0.4)
	var knee := stand_knee.lerp(Vector2(sd * 70, -10 - 90 * hi), chamber)
	var foot := knee.lerp(Vector2(sd * 30, -80 - 230 * hi), clampf((ext - 0.3) / 0.7, 0.0, 1.0)) if ext > 0.3 else knee + Vector2(sd * 10, 120 * (1.0 - chamber))
	var fz := 1.0 + 1.5 * clampf((ext - 0.3) / 0.7, 0.0, 1.0)  # nearer = bigger
	if glow != null and glow.get("foot", false):  # the attack cue glows round the boot
		var col: Color = glow.color
		for i in 4:
			col.a = (0.16 + 0.3 * glow.amount) * (1.0 - i / 4.0)
			ci.draw_circle(foot, 60.0 * fz * (1.2 + i * 0.35 + glow.amount * 0.3), col, true, -1.0, true)
	Vec.cel(ci, Vec.limb(hipj, knee, 44, 34, 6, 0.45), _skin, 5, 0.9)
	Vec.cel(ci, Vec.limb(knee, foot, 32, 26 * fz, 6, 0.3), _skin, 5, 0.8)
	# the boot seen from under its sole: a big rubber sole with treads, the boot around it
	var sole := Vec.ellipse(foot, Vector2(40, 62) * fz, sd * 0.25)
	Vec.cel(ci, Vec.ellipse(foot, Vector2(48, 70) * fz, sd * 0.25), _boots, 5, 0.7)
	Vec.fill(ci, sole, Color(0.16, 0.15, 0.18))
	Vec.outline(ci, sole, Vec.INK, 4)
	for i in 4:
		var y := (-40.0 + i * 26.0) * fz
		ci.draw_line(foot + Vector2(-26 * fz, y).rotated(sd * 0.25), foot + Vector2(26 * fz, y).rotated(sd * 0.25), Color(0.32, 0.31, 0.36), 6 * fz)
	if ext > 0.85:  # whoosh lines
		for i in 3:
			var a := Vector2.from_angle(-PI / 2 + (i - 1) * 0.5)
			ci.draw_line(foot + a * 90 * fz, foot + a * 140 * fz, Color(1, 1, 1, 0.8), 5)


func _paint_shorts(ci: CanvasItem) -> void:
	var tw := P("twist") * 14
	var flap := P("hip") * 0.4
	var body := Vec.path(Vector2(-84 + tw, -18)).line(Vector2(84 + tw, -18)).quad(Vector2(100, 40), Vector2(104 + flap, 112)).line(Vector2(14, 122)).quad(Vector2(0, 92), Vector2(-14, 122)).line(Vector2(-104 + flap, 112)).quad(Vector2(-100, 40), Vector2(-84 + tw, -18)).done()
	Vec.cel(ci, body, _shorts, 6, 0.7)
	# side stripes and folds
	for sd in [-1.0, 1.0]:
		var st := Vec.path(Vector2(sd * 86 + tw * 0.5, -6)).quad(Vector2(sd * 96, 50), Vector2(sd * 100 + flap, 108)).line(Vector2(sd * 86 + flap, 110)).quad(Vector2(sd * 82, 50), Vector2(sd * 74 + tw * 0.5, -6)).done()
		Vec.fill(ci, st, _trim.base)
		Vec.taper(ci, PackedVector2Array([Vector2(sd * 34, 30), Vector2(sd * 42, 70), Vector2(sd * 38, 104)]), 3 * 1.4, _shorts.shade.darkened(0.2))
	# waistband
	var wb := Vec.path(Vector2(-88 + tw, -38)).quad(Vector2(tw, -46), Vector2(88 + tw, -38)).line(Vector2(86 + tw, -10)).quad(Vector2(tw, -16), Vector2(-86 + tw, -10)).done()
	Vec.cel(ci, wb, _trim, 5, 0.4)


func _torso_shape() -> PackedVector2Array:
	var W := 118.0 * L("shoulders")
	var tw := P("twist") * 18
	var b := L("belly", 0.0) * 34
	var lat := 132.0 * L("shoulders")
	return Vec.path(Vector2(-W + tw, -214)).quad(Vector2(tw, -240), Vector2(W + tw, -214)) \
		.cubic(Vector2(lat + tw, -170), Vector2(lat - 10, -110), Vector2(74 + b * 0.5, -66)) \
		.quad(Vector2(80 + b, -24), Vector2(70, -14)).line(Vector2(-70, -14)) \
		.quad(Vector2(-80 - b, -24), Vector2(-74 - b * 0.5, -66)) \
		.cubic(Vector2(-lat + 10, -110), Vector2(-lat + tw, -170), Vector2(-W + tw, -214)).done()


func _paint_torso(ci: CanvasItem) -> void:
	if view == "front": _torso_front(ci)
	else: _torso_back(ci)


func _torso_front(ci: CanvasItem) -> void:
	var tw := P("twist") * 18
	var br := P("sh") * 0.4
	Vec.cel(ci, _torso_shape(), _skin, 6, 0.55)
	if not _top.is_empty():
		_top_front(ci, tw, br)
	# pecs: two heavy plates
	for sd in ([] if not _top.is_empty() else [-1.0, 1.0]):
		var x0 := tw
		var pec := Vec.path(Vector2(x0 + sd * 4, -206 - br)).quad(Vector2(x0 + sd * 70, -224 - br), Vector2(x0 + sd * 112 * L("shoulders"), -196 - br)) \
			.quad(Vector2(x0 + sd * 108, -124), Vector2(x0 + sd * 56, -118)).quad(Vector2(x0 + sd * 18, -120), Vector2(x0 + sd * 4, -138)).done()
		Vec.cel(ci, pec, _skin, 4, 0.8, 0.6)
	if L("belly", 0.0) < 0.35:
		# abs: soft shaded blocks separated by tendon lines
		var ab_line: Color = Vec.INK.lerp(_skin.deep, 0.4)
		var sc: Color = _skin.shade
		sc.a = 0.55
		for row in 3:
			for sd in [-1.0, 1.0]:
				var c := Vector2(tw * 0.6 + sd * 19, -100 + row * 27)
				var blk := Vec.ellipse(c, Vector2(16, 11 - row), 0.0, 18)
				Vec.fill_all(ci, Geometry2D.clip_polygons(blk, Vec.translated(blk, Vector2(-3, -5))), sc)
			Vec.taper(ci, Vec.path(Vector2(tw * 0.6 - 34, -88 + row * 27)).quad(Vector2(tw * 0.6, -84 + row * 27), Vector2(tw * 0.6 + 34, -88 + row * 27)).done(), 2.5 * 1.4, ab_line)
		Vec.taper(ci, Vec.path(Vector2(tw * 0.7, -126)).quad(Vector2(tw * 0.5, -80), Vector2(tw * 0.3, -40)).done(), 3 * 1.4, ab_line)
	else:
		var bel := Vec.ellipse(Vector2(tw * 0.5, -66), Vector2(70 + L("belly") * 30, 52 + L("belly") * 18), 0.0)
		Vec.cel(ci, bel, _skin, 4, 0.9, 0.5)
	Vec.fill(ci, Vec.ellipse(Vector2(tw * 0.4, -30), Vector2(4, 6)), _skin.deep)
	# obliques
	for sd in [-1.0, 1.0]:
		Vec.taper(ci, PackedVector2Array([Vector2(sd * 66, -122), Vector2(sd * 62, -90), Vector2(sd * 54, -50)]), 3 * 1.4, Vec.INK.lerp(_skin.deep, 0.45))


func _torso_back(ci: CanvasItem) -> void:
	var tw := P("twist") * 18
	Vec.cel(ci, _torso_shape(), _skin, 6, 0.55)
	# shoulder blades and lats
	for sd in [-1.0, 1.0]:
		var blade := Vec.path(Vector2(tw + sd * 14, -204)).quad(Vector2(tw + sd * 96, -214), Vector2(tw + sd * 112, -170)) \
			.quad(Vector2(sd * 100, -120), Vector2(sd * 46, -128)).quad(Vector2(sd * 18, -150), Vector2(tw + sd * 14, -204)).done()
		Vec.cel(ci, blade, _skin, 3.5, 0.8, 0.7)
		var lat := Vec.path(Vector2(sd * 104, -132)).quad(Vector2(sd * 92, -86), Vector2(sd * 60, -40)).quad(Vector2(sd * 46, -84), Vector2(sd * 50, -118)).done()
		Vec.cel(ci, lat, _skin, 3, 0.6, 0.6)
	if not _top.is_empty():
		var band := Vec.path(Vector2(-112 + tw, -186)).quad(Vector2(tw, -194), Vector2(112 + tw, -186)).line(Vector2(104, -140)).quad(Vector2(tw * 0.5, -134), Vector2(-104, -140)).done()
		Vec.cel(ci, band, _top, 5, 0.5)
		for sd in [-1.0, 1.0]:
			Vec.cel(ci, Vec.path(Vector2(sd * 40 + tw, -230)).line(Vector2(sd * 62 + tw, -232)).line(Vector2(sd * 74 + tw, -186)).line(Vector2(sd * 50 + tw, -186)).done(), _top, 4, 0.4)
	# spine groove and lower back
	Vec.taper(ci, Vec.path(Vector2(tw, -208)).quad(Vector2(tw * 0.5, -110), Vector2(0, -22)).done(), 4 * 1.4, Vec.INK.lerp(_skin.deep, 0.35))
	for sd in [-1.0, 1.0]:
		Vec.taper(ci, PackedVector2Array([Vector2(sd * 22, -70), Vector2(sd * 14, -36)]), 3 * 1.4, Vec.INK.lerp(_skin.deep, 0.45))


func _paint_neck(ci: CanvasItem) -> void:
	var back := view == "back"
	var nk := L("neck")
	var hx := P("headX") * 0.3
	var top := -268.0 + P("crouch") * 0.5
	# trapezius slopes, then the neck column
	var traps := Vec.path(Vector2(-98 * L("shoulders"), -210)).quad(Vector2(-46 * nk + hx, -236), Vector2(-30 * nk + hx, top)).line(Vector2(30 * nk + hx, top)).quad(Vector2(46 * nk + hx, -236), Vector2(98 * L("shoulders"), -210)).quad(Vector2(0, -222), Vector2(-98 * L("shoulders"), -210)).done()
	Vec.cel(ci, traps, _skin, 5, 0.6, 0.7)
	if not back:
		for sd in [-1.0, 1.0]:
			Vec.taper(ci, PackedVector2Array([Vector2(sd * 16 * nk + hx, top + 6), Vector2(sd * 6 + hx * 0.5, -214)]), 3 * 1.4, _skin.shade.darkened(0.15))
	if look.get("acc", []).has("bowtie") and not back:
		var c := Vector2(hx * 0.5, -222 + P("crouch") * 0.5)
		for sd in [-1.0, 1.0]:
			var wing := Vec.path(c).quad(c + Vector2(sd * 16, -22), c + Vector2(sd * 34, -16)).quad(c + Vector2(sd * 38, 0), c + Vector2(sd * 34, 16)).quad(c + Vector2(sd * 16, 22), c).done()
			Vec.cel(ci, wing, _trim, 4, 0.6)
		Vec.cel(ci, Vec.ellipse(c, Vector2(9, 11)), _trim, 3.5, 0.5)


func _paint_head(ci: CanvasItem) -> void:
	Head.draw(ci, pose, look, _skin, _hair, view == "back")


## The lit gloves, by element: fire (blaze behind, embers in front), ice (a crystal crown and cold
## mist), lightning (a crackling ball of arcs).
func _paint_flame(ci: CanvasItem, side: float, front: bool) -> void:
	var up := Vector2.UP.rotated(-rotation)
	match element:
		"glace": ElementFx.ice_glove(ci, Vector2(0, -6), 46.0, _fire_t, fire, side, front)
		"foudre": ElementFx.zap_glove(ci, Vector2(0, -6), 46.0, _fire_t, fire, side, front)
		_:
			if front:
				Flame.sparks(ci, Vector2(0, -20), 46.0, _fire_t, fire, side)
			else:
				Flame.draw(ci, Vector2(0, -6), 46.0, _fire_t, fire, side * 1.3, up)


## Statuses over the whole body: ice crust and icicles, electric arcs, the arm-lock cuff.
func _paint_status(ci: CanvasItem) -> void:
	if pose.is_empty() or (frost <= 0.01 and shock <= 0.01 and cuff <= 0.01): return
	var hp: Vector2 = Head.xform(pose, look).origin
	var gl := {}
	for sd in [-1.0, 1.0]:
		var G := _glove_of(sd)
		gl[sd] = Vector2(G.x, G.y)
	if frost > 0.01: ElementFx.frost_body(ci, hp, gl[-1.0], gl[1.0], frost, _fire_t, view == "back")
	if shock > 0.01: ElementFx.shock_body(ci, hp, gl[-1.0], gl[1.0], shock, _fire_t)
	if cuff > 0.01 and cuff_side != 0.0:
		var G2 := _glove_of(cuff_side)
		ElementFx.cuff(ci, Vector2(G2.x, G2.y), maxf(0.3, G2.z) * L("gloveScale", 1.0), cuff, _fire_t)


## A unit glove (radius 46) at the origin; its node is moved and scaled by depth, so it never
## needs repainting. Closer gloves get thicker outlines, a classic depth cue.
func _paint_glove(ci: CanvasItem, side: float) -> void:
	var back := view == "back"
	var r := 46.0
	var c := Vector2.ZERO
	var thumb_x := -0.66 if back else 0.66
	thumb_x *= -side if view == "front" else side
	Vec.cel(ci, Vec.ellipse(c, Vector2(r * 1.02, r * 1.1), 0.0), _gloves, 6, 1.0)
	var thumb := Vec.ellipse(c + Vector2(thumb_x * r, r * 0.05), Vector2(r * 0.32, r * 0.55), thumb_x * 0.4)
	Vec.cel(ci, thumb, _gloves, 4, 0.7, 0.5)
	# knuckle seam
	Vec.taper(ci, Vec.path(c + Vector2(-r * 0.6, -r * 0.2)).quad(c + Vector2(0, -r * 0.42), c + Vector2(r * 0.6, -r * 0.2)).done(), 3 * 1.4, _gloves.shade.darkened(0.25))
	# glossy streak
	var gl := Vec.path(c + Vector2(-r * 0.62, -r * 0.42)).quad(c + Vector2(-r * 0.3, -r * 0.86), c + Vector2(r * 0.22, -r * 0.82)).quad(c + Vector2(-r * 0.22, -r * 0.62), c + Vector2(-r * 0.62, -r * 0.42)).done()
	Vec.fill(ci, gl, Color(1, 1, 1, 0.85))
	ci.draw_circle(c + Vector2(r * 0.42, -r * 0.62), r * 0.08, Color(1, 1, 1, 0.9), true, -1.0, true)
	glove_pattern(ci, c, r, String(look.get("glovePattern", "")), Color.html(String(look.get("glovePatternColor", "#ffffff"))))
	if look.get("gloveWire", false): glove_wire(ci, c, r)
	# cuff with laces
	var cuff := Vec.path(c + Vector2(-r * 0.66, r * 0.72)).line(c + Vector2(r * 0.66, r * 0.72)).line(c + Vector2(r * 0.6, r * 1.22)).line(c + Vector2(-r * 0.6, r * 1.22)).done()
	Vec.cel(ci, cuff, _cuff, 4, 0.4, 0.4)
	for i in 3:
		Vec.taper(ci, PackedVector2Array([c + Vector2(-r * 0.2, r * (0.84 + i * 0.12)), c + Vector2(r * 0.2, r * (0.9 + i * 0.12))]), 2.5 * 1.4, _cuff.line)


## The glove's print (look.glovePattern): stars, leopard spots, flames, stripes, polka dots, lightning.
static func glove_pattern(ci: CanvasItem, c: Vector2, r: float, pat: String, col: Color) -> void:
	match pat:
		"stars":
			for p in [Vector2(-0.35, 0.1), Vector2(0.3, 0.3), Vector2(0.05, -0.25)]:
				ci.draw_colored_polygon(Fx.star(c + p * r, r * 0.2, r * 0.09, 5, 0.3), col)
		"leopard":
			for p in [Vector2(-0.45, 0.05), Vector2(0.25, 0.35), Vector2(0.0, -0.2), Vector2(0.45, -0.1), Vector2(-0.2, 0.5)]:
				ci.draw_circle(c + p * r, r * 0.13, col.darkened(0.6), true, -1.0, true)
				ci.draw_circle(c + p * r, r * 0.07, col, true, -1.0, true)
		"flames":
			var pts := PackedVector2Array([c + Vector2(-0.7, 0.6) * r])
			for i in 7: pts.append(c + Vector2(-0.7 + i * 0.23, (0.05 if i % 2 else -0.35) + 0.0) * r)
			pts.append(c + Vector2(0.75, 0.6) * r)
			ci.draw_colored_polygon(pts, col)
		"stripes":
			for i in 3: ci.draw_line(c + Vector2(-0.8, -0.3 + i * 0.35) * r, c + Vector2(0.8, -0.1 + i * 0.35) * r, col, r * 0.14)
		"dots":
			for p in [Vector2(-0.4, -0.1), Vector2(0.35, 0.05), Vector2(-0.05, 0.4), Vector2(0.1, -0.35), Vector2(-0.45, 0.45)]:
				ci.draw_circle(c + p * r, r * 0.12, col, true, -1.0, true)
		"bolt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.1, -0.7) * r, c + Vector2(-0.3, 0.05) * r, c + Vector2(0.02, 0.05) * r, c + Vector2(-0.15, 0.65) * r, c + Vector2(0.35, -0.12) * r, c + Vector2(0.05, -0.12) * r]), col)


## A glove for menus (the locker): body, thumb, cuff, its print and the optional wire.
static func glove_icon(ci: CanvasItem, c: Vector2, r: float, g: Dictionary, wire := false) -> void:
	var p := Vec.pal(Color.html(String(g.color)))
	Vec.cel(ci, Vec.ellipse(c, Vector2(r * 1.02, r * 1.1), 0.0), p, 6, 1.0)
	Vec.cel(ci, Vec.ellipse(c + Vector2(-0.66 * r, r * 0.05), Vector2(r * 0.32, r * 0.55), -0.26), p, 4, 0.7, 0.5)
	glove_pattern(ci, c, r, String(g.get("pattern", "")), Color.html(String(g.get("patternColor", "#ffffff"))))
	var gl := Vec.path(c + Vector2(-r * 0.62, -r * 0.42)).quad(c + Vector2(-r * 0.3, -r * 0.86), c + Vector2(r * 0.22, -r * 0.82)).quad(c + Vector2(-r * 0.22, -r * 0.62), c + Vector2(-r * 0.62, -r * 0.42)).done()
	Vec.fill(ci, gl, Color(1, 1, 1, 0.7))
	var cuff := Vec.path(c + Vector2(-r * 0.66, r * 0.72)).line(c + Vector2(r * 0.66, r * 0.72)).line(c + Vector2(r * 0.6, r * 1.22)).line(c + Vector2(-r * 0.6, r * 1.22)).done()
	Vec.cel(ci, cuff, Vec.pal(Color.html(String(g.get("trim", "#ffffff")))), 4, 0.4, 0.4)
	if wire: glove_wire(ci, c, r)


## Barbed wire wrapped round the glove (the special item): a grey strand with little spikes.
static func glove_wire(ci: CanvasItem, c: Vector2, r: float) -> void:
	var wire := Color(0.62, 0.64, 0.68)
	for row in [-0.25, 0.25]:
		var pts := PackedVector2Array()
		for i in 13:
			var u := -1.0 + i / 6.0
			pts.append(c + Vector2(u * r * 0.95, row * r + sin(i * 1.7) * r * 0.06 + u * row * r * 0.2))
		ci.draw_polyline(pts, Vec.INK, 7, true)
		ci.draw_polyline(pts, wire, 3.5, true)
		for i in range(1, 12, 3):
			var p := pts[i]
			ci.draw_line(p + Vector2(-8, -10), p + Vector2(8, 10), Vec.INK, 4)
			ci.draw_line(p + Vector2(8, -10), p + Vector2(-8, 10), Vec.INK, 4)
			ci.draw_line(p + Vector2(-7, -9), p + Vector2(7, 9), wire, 2)
			ci.draw_line(p + Vector2(7, -9), p + Vector2(-7, 9), wire, 2)


## The arm follows its glove every frame: upper arm, deltoid, forearm, plus the glove's aura
## (attack cue) and speed smear, which sit behind the glove.
func _paint_arm(ci: CanvasItem, side: float) -> void:
	if pose.is_empty(): return
	var back := view == "back"
	var sh := L("shoulders")
	var sx := side * 112 * sh + P("twist") * 18
	var sy := -206.0 - P("sh") * (0.6 if side > 0 else 0.4)
	var G := _glove_of(side)
	var z: float = maxf(0.3, G.z)
	var gc := Vector2(G.x, G.y)
	var gpos := Vector2(G.x, G.y + 46.0 * z * 0.95)
	# a full extension stretches the bones a little: reads as an arm reaching into depth
	var reach := Vector2(sx, sy).distance_to(gpos)
	var e := _elbow(Vector2(sx, sy), gpos, maxf(92.0, reach * 0.53), maxf(88.0, reach * 0.5), side)
	var arm_k := L("arms", 1.0)
	Vec.cel(ci, Vec.limb(Vector2(sx, sy), e, 33 * arm_k, 25 * arm_k, 9 * arm_k, 0.45), _skin, 5, 0.9)
	# deltoid cap over the top of the upper arm
	var dl := Vec.ellipse(Vector2(sx + side * 4, sy + 4), Vector2(44 * sh * arm_k, 38 * arm_k), (e - Vector2(sx, sy)).angle() - PI / 2)
	Vec.cel(ci, dl, _skin, 5, 1.0, 0.8)
	Vec.cel(ci, Vec.limb(e, gpos, 25 * arm_k, 19 * arm_k * minf(1.3, z), 5 * arm_k, 0.35), _skin, 5, 0.8)
	# muscle separations: a bicep curve on the upper arm, a short one on the forearm
	var ua := (e - Vector2(sx, sy))
	var un := Vector2(-ua.y, ua.x).normalized() * side
	Vec.taper(ci, PackedVector2Array([Vector2(sx, sy) + ua * 0.35 + un * 10, Vector2(sx, sy) + ua * 0.6 + un * 14, Vector2(sx, sy) + ua * 0.85 + un * 8]), 4.0, Vec.INK.lerp(_skin.deep, 0.4))
	var fa := gpos - e
	var fn := Vector2(-fa.y, fa.x).normalized() * side
	Vec.taper(ci, PackedVector2Array([e + fa * 0.15 - fn * 8, e + fa * 0.35 - fn * 11, e + fa * 0.5 - fn * 7]), 3.5, Vec.INK.lerp(_skin.deep, 0.4))
	var r := 46.0 * z
	if look.get("glowGloves", false):
		var gcol: Color = _gloves.base
		for i in 3:
			gcol.a = 0.14 * (1.0 - i / 3.0)
			ci.draw_circle(gc, r * (1.25 + i * 0.3), gcol, true, -1.0, true)
	if glow != null and not glow.get("foot", false) and (glow.side == side or glow.side == 0):
		var col: Color = glow.color
		for i in 4:
			col.a = (0.16 + 0.3 * glow.amount) * (1.0 - i / 4.0)
			ci.draw_circle(gc, r * (1.3 + i * 0.35 + glow.amount * 0.3), col, true, -1.0, true)
	var vel := Vector2(G.get("vx", 0.0), G.get("vy", 0.0))
	if vel.length() > 2600:
		for i in range(2, 0, -1):
			var sc: Color = _gloves.base
			sc.a = 0.16 / i
			ci.draw_circle(gc - vel * 0.008 * i, r * (1.0 - 0.08 * i), sc, true, -1.0, true)


## Two-bone IK: of the two elbow solutions, keeps the one that hangs lower and outward (a boxer
## keeps his elbows down). side: +1 when the shoulder is on the right of the screen.
func _elbow(s: Vector2, g: Vector2, a: float, b: float, side: float) -> Vector2:
	var d := minf(s.distance_to(g), a + b - 0.01)
	var ang := (g - s).angle()
	var c := (a * a + d * d - b * b) / (2.0 * a * maxf(d, 0.01))
	var off := acos(clampf(c, -1.0, 1.0))
	var e1 := s + Vector2(cos(ang + off), sin(ang + off)) * a
	var e2 := s + Vector2(cos(ang - off), sin(ang - off)) * a
	var s1 := e1.y + (e1.x - s.x) * side * 0.6
	var s2 := e2.y + (e2.x - s.x) * side * 0.6
	return e1 if s1 > s2 else e2


## A sports top over the chest (fighters who wear one): straps, a cup seam, a trimmed lower band.
func _top_front(ci: CanvasItem, tw: float, br: float) -> void:
	var W := 108.0 * L("shoulders")
	var top := Vec.path(Vector2(-W + tw, -200 - br)).quad(Vector2(-40 + tw, -214 - br), Vector2(tw, -194 - br)).quad(Vector2(40 + tw, -214 - br), Vector2(W + tw, -200 - br)) \
		.quad(Vector2(W - 4, -150), Vector2(W - 10, -128)).quad(Vector2(tw * 0.5, -120), Vector2(-W + 10, -128)).quad(Vector2(-W + 4, -150), Vector2(-W + tw, -200 - br)).done()
	Vec.cel(ci, top, _top, 5, 0.8, 0.7)
	for sd in [-1.0, 1.0]:
		Vec.taper(ci, Vec.path(Vector2(sd * 8 + tw, -192 - br)).quad(Vector2(sd * 50 + tw, -150), Vector2(sd * 96, -146)).done(), 3 * 1.4, _top.shade.darkened(0.2))
		Vec.cel(ci, Vec.path(Vector2(sd * 54 + tw, -244)).line(Vector2(sd * 74 + tw, -244)).line(Vector2(sd * 86 + tw, -200)).line(Vector2(sd * 62 + tw, -202)).done(), _top, 4, 0.4)
	var band := Vec.path(Vector2(-W + 10, -140)).quad(Vector2(tw * 0.5, -132), Vector2(W - 10, -140)).line(Vector2(W - 12, -124)).quad(Vector2(tw * 0.5, -116), Vector2(-W + 12, -124)).done()
	Vec.cel(ci, band, _trim, 4, 0.4)
