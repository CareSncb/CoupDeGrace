class_name PlayerArms
extends Node2D
## Rear-view articulated painted character. Two constant-length bones per arm.
## The glove is a rigid third part, not deformed along the contact vector.
const UPPER := 128.0
const LOWER := 116.0
const FIST := 63.0
const REACH := UPPER + LOWER + FIST - 7.0
const SHOULDER := Vector2(102,-211)
const REST := Vector2(108,-310)
var art: Dictionary = {}
var leg_art: Dictionary = {}
var leg_anchors: Dictionary = {}
var anchors: Dictionary = {}
var arms: Dictionary = {}
var torso_alpha := 1.0
var turn := 0.0
var crouch := 0.0
var enabled := false
var is_player := true

func _ready() -> void:
	if not is_player:return
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var path := "res://assets/hd/articulated/anchors.json"
	if not FileAccess.file_exists(path): return
	anchors = GameData.load_json(path)
	for name in ["torso","upper","lower","glove","turned","impact"]:
		var p := "res://assets/hd/articulated/%s.webp" % name
		if ResourceLoader.exists(p): art[name] = load(p)
	enabled = art.size()==6
	if enabled:
		leg_anchors = GameData.load_json("res://assets/hd/leg_anchors.json")
		for n in ["thigh","calf","boot"]:
			leg_art[n]=load("res://assets/hd/leg_%s.webp"%n)

static func shoulder(side: float) -> Vector2:
	return Vector2(side*SHOULDER.x,SHOULDER.y)

## Closed-form two bone IK. Elbows bend outwards, never stretch.
static func solve(origin: Vector2, desired: Vector2, side: float, extension := 1.0) -> Dictionary:
	# Projection of a fixed 3D upper arm is shorter when the elbow points
	# toward the viewer in guard. The forearm and glove share the same axis.
	var upper := lerpf(78.0,UPPER,clampf(extension,0,1))
	var lower := LOWER+FIST
	var delta := desired-origin
	if delta.length_squared()<1:delta=Vector2(0,-1)
	var axis := delta.normalized()
	var dist := clampf(delta.length(),absf(upper-lower)+4.0,upper+lower-3.0)
	var contact := origin+axis*dist
	var along := (upper*upper-lower*lower+dist*dist)/(2.0*dist)
	var bend := sqrt(maxf(0.0,upper*upper-along*along))
	var pole := axis.orthogonal()
	if pole.x*side<0.0:pole=-pole
	var elbow := origin+axis*along+pole*bend
	var fore := (contact-elbow).normalized()
	var wrist := elbow+fore*LOWER
	return {"shoulder":origin,"elbow":elbow,"wrist":wrist,"fist":contact,"axis":fore}

func set_pose(motion: Dictionary, goal: Vector2, guard: String, clock: float, shift: float) -> void:
	arms.clear()
	turn = shift
	crouch = 0.0
	var reach := float(motion.get("reach",0.0))
	var charge := float(motion.get("charge",0.0))
	for side in [-1.0,1.0]:
		var origin := shoulder(side)
		var rest := Vector2(side*REST.x,REST.y)
		match guard:
			"block":rest+=Vector2(-side*13,-32)
			"duck":rest+=Vector2(-side*10,-14)
			"hit":rest+=Vector2(side*16,22)
			"slip":rest+=Vector2(side*38,4)
		rest += Vector2(sin(clock*4.8+side)*2,cos(clock*5.0+side)*4)
		var active: bool = not motion.is_empty() and (motion.get("dual",false) or (motion.get("hand","R")=="L" if side<0 else motion.get("hand","R")=="R"))
		var aim := rest
		if active:
			var style: String = motion.get("style","jab")
			# Short counter-movement preceding extension. The protecting hand remains up.
			var anticipation := sin(charge*PI)*(1.0-reach)
			var wind := Vector2(side*20,42)
			match style:
				"hook":wind=Vector2(side*100,35)
				"uppercut":wind=Vector2(side*25,135)
				"hammer":wind=Vector2(side*18,-95)
				"double":wind=Vector2(side*38,36)
				"body":wind=Vector2(side*28,59)
			rest+=wind*anticipation
			var target := goal+Vector2(side*43.0 if motion.get("dual",false) else 0.0,0.0)
			aim=rest.lerp(target,reach)
			var arc := sin(reach*PI)
			match style:
				"hook":aim+=Vector2(side*76,-8)*arc
				"uppercut":aim+=Vector2(side*28,66)*arc
				"hammer":aim+=Vector2(side*15,-76)*arc
				"double":aim+=Vector2(side*24,15)*arc
				"zigzag":aim+=Vector2(-side*40,-18)*arc
				"ice":aim+=Vector2(side*17,12)*arc
				"body":aim+=Vector2(side*24,18)*arc
		var bones := solve(origin,aim,side,reach if active else 0.0)
		bones["side"]=side
		bones["active"]=active
		bones["depth"]=reach if active else 0.0
		arms[side]=bones
	queue_redraw()

func _draw() -> void:
	if not enabled or arms.size()!=2:return
	_draw_lower_body()
	# Limbs drawn behind the torso at their shoulder sockets; gloves above skin.
	for side in [-1.0,1.0]:
		var a:Dictionary=arms[side]
		_segment("lower",a.elbow,a.wrist,side,63.0,1.0)
		_segment("upper",a.shoulder,a.elbow,side,79.0,1.0)
	var torso_key := "torso"
	var tex:Texture2D=art[torso_key]
	var j:Dictionary=anchors[torso_key]
	var p:=Vector2(j.center[0],j.center[1])
	var factor:=208.0/float(j.shoulder_span)
	var flip:= -1.0 if torso_key=="turned" and turn<0 else 1.0
	draw_set_transform(Vector2(0,-211),0,Vector2(factor*flip,factor))
	draw_texture(tex,-p,Color(1,1,1,torso_alpha))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for side in [-1.0,1.0]:
		var a:Dictionary=arms[side]
		var key := "impact" if float(a.depth)>.78 else "glove"
		_segment(key,a.wrist,a.fist,side,94.0-4.0*float(a.depth),1.0)

## The player can step into range without displaying a floating cut-off
## waist. These portions of the lower body are hidden below the viewport in
## guard and become visible naturally as the champion advances.
func _draw_lower_body() -> void:
	if leg_art.size()!=3:return
	var skin := Color("#bc7e56")
	for sd in [-1.0,1.0]:
		var lead := maxf(0.0,turn*sd)
		var hip := Vector2(sd*65,57)
		var knee := Vector2(sd*(81+lead*8),203-lead*23)
		var ankle := Vector2(sd*(97+lead*8),336-lead*38)
		_leg_segment("calf",knee,ankle,sd,59,skin)
		_leg_segment("thigh",hip,knee,sd,100,skin)
		var shoe:Texture2D=leg_art.boot
		draw_texture_rect(shoe,Rect2(ankle+Vector2(-45,-42),Vector2(90,85)),false,Color("#294d4b"))

func _leg_segment(key:String,a:Vector2,b:Vector2,side:float,width:float,col:Color) -> void:
	var tex:Texture2D=leg_art[key]
	var j:Dictionary=leg_anchors[key]
	var p0:=Vector2(j.from[0],j.from[1])
	var p1:=Vector2(j.to[0],j.to[1])
	var axis:=(p1-p0).normalized()
	var ortho:=axis.orthogonal()
	var dir:=(b-a).normalized()
	var perp:=dir.orthogonal()*side
	var stretch:=(a.distance_to(b)+3.0)/p0.distance_to(p1)
	var cross:=width/tex.get_width()
	var bx:=dir*(axis.x*stretch)+perp*(ortho.x*cross)
	var by:=dir*(axis.y*stretch)+perp*(ortho.y*cross)
	draw_set_transform_matrix(Transform2D(bx,by,a-bx*p0.x-by*p0.y))
	draw_texture(tex,Vector2.ZERO,Color(col.r*1.35,col.g*1.35,col.b*1.35))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _segment(key:String,a:Vector2,b:Vector2,side:float,width:float,alpha:float) -> void:
	var tex:Texture2D=art[key]
	var j:Dictionary=anchors[key]
	var p0:=Vector2(j.from[0],j.from[1])
	var p1:=Vector2(j.to[0],j.to[1])
	var dir:=(b-a).normalized()
	var axis:=(p1-p0).normalized()
	var ortho:=axis.orthogonal()
	var perp:=dir.orthogonal()*side
	var stretch:=a.distance_to(b)/p0.distance_to(p1)
	var cross:=width/float(j.width)
	var bx:=dir*(axis.x*stretch)+perp*(ortho.x*cross)
	var by:=dir*(axis.y*stretch)+perp*(ortho.y*cross)
	draw_set_transform_matrix(Transform2D(bx,by,a-bx*p0.x-by*p0.y))
	draw_texture(tex,Vector2.ZERO,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
