class_name StanceRig
extends Node2D
## Two jointed lower limbs attached to the measured bottom of each original sprite cell.
## Feet use the arena floor, not the upper sprite's animated origin. All of these
## values are presentation only: the simulation, including kick timing, stays intact.
const FLOOR := 788.0
const CAST := {
	"robot":"metal","rouille":"metal","scaphandre":"suit","cosmo":"suit",
	"momie":"wrap","yeti":"fur","nounours":"fur","rex":"suit","bzzz":"suit",
	"kiki":"fur","boo":"ghost","notaire":"suit","mime":"suit","abraca":"suit",
	"capitaine":"suit","electron":"suit","dracoule":"suit","flambe":"suit"
}
var leg_data: Array = []
var style: String = "skin"
var skin := Color("#d6a181")
var boots := Color("#343c4a")
var trim := Color("#f0e2c4")
var _feet: Array = []
var terminal := false
var actual_floor := FLOOR
var size := 525.0
static var _art: Dictionary = {}
static var _art_checked := false
static var _art_joints: Dictionary = {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if _art_checked: return
	_art_checked=true
	for n in ["thigh","calf","boot","cloth","metal","fur"]:
		var path := "res://assets/hd/leg_%s.webp"%n
		if ResourceLoader.exists(path): _art[n]=load(path)
	if _art.size()==6: _art_joints = GameData.load_json("res://assets/hd/leg_anchors.json")

func configure(id: String, look: Dictionary) -> void:
	style = CAST.get(id,"skin")
	skin = Color(look.get("skin","#d6a181"))
	boots = Color(look.get("boots",look.get("shorts","#29374a"))).darkened(0.10)
	trim = Color(look.get("trim","#f0e2c4"))

func update_stance(joins: Array, frame_size: float, bottom: float, flipped: bool, p: Dictionary, state: String, frame: int, duration: int, clock: float, body_position: Vector2, body_scale: Vector2, registration := Vector2.ZERO, reference: Array = []) -> void:
	if joins.size() != 2: return
	size = frame_size
	terminal = state in ["down","ko","getup"] or absf(float(p.get("rot",0)))>0.08
	var u := clampf(float(frame)/maxf(1.0,duration),0,1)
	var motion := sin(u*PI)
	var weight := clampf(float(p.get("hip",0))/65.0,-1.0,1.0)
	var kick := float(p.get("kick",0))
	var push := 0.0
	if state in ["telegraph","feint"]: push = -motion*24
	elif state == "active": push = 36.0*maxf(0.25,1.0-u)
	elif state == "recover": push = 18.0*(1.0-u)
	elif state == "hit": push = -28.0*motion
	elif state == "taunt": push = sin(clock*6.0)*18.0
	var breathing := sin(clock*4.4)*3.0
	var top_scale := frame_size/144.0
	leg_data.clear()
	_feet.clear()
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var j: Dictionary = joins[1-i if flipped else i]
		var x := 144.0-float(j.x) if flipped else float(j.x)
		var top := Vector2((x-72.0)*top_scale,bottom+(float(j.y)-144.0)*top_scale)+registration
		var rw := clampf(float(j.w)*top_scale*0.49,23.0,84.0)
		var length := clampf(frame_size*0.37,150.0,212.0)
		# A wider stance keeps the two boots separate instead of intersecting.
		var foot := Vector2(top.x+side*(rw*0.55+12.0),top.y+length)
		if not terminal:
			# Guard landmarks define the two permanent floor contacts. The upper
			# body can turn, bob and swap art without dragging the boots along.
			var ref: Dictionary = reference[i] if reference.size()==2 else j
			var base_x := (float(ref.x)-72.0)*top_scale
			var spread := side*(clampf(float(ref.w)*top_scale*.27,13.0,41.0)+12.0)
			var foot_world := Vector2(float(p.get("sx",body_position.x))+(base_x+spread)*absf(body_scale.x),actual_floor-14.0*absf(body_scale.y))
			# The lead foot pivots a limited amount; the rear foot is planted.
			var lead := signf(float(p.get("hip",0)))==side
			if lead:
				foot_world.x+=side*push*.3
			foot=to_local(foot_world)
		else: foot += Vector2(side*17,8)
		var knee := top.lerp(foot,0.53) + Vector2(side*(5.0+rw*0.035)+weight*9.0, float(p.get("crouch",0))*0.09)
		var raised := absf(kick)>0.08 and signf(kick)==side and not terminal
		if raised:
			var amt := clampf(absf(kick),0,1)
			knee = knee.lerp(Vector2(top.x+side*35,top.y-85),amt)
			foot = foot.lerp(knee+Vector2(-side*40,-55-float(p.get("kickH",0))*100),amt)
		_feet.append(foot)
		leg_data.append({"top":top,"knee":knee,"foot":foot,"radius":rw,"seam":Color(String(j.color)), "side":side,"raised":raised})
	queue_redraw()

func _draw() -> void:
	if leg_data.size()!=2: return
	if not terminal:
		for d in leg_data:
			if d.raised: continue
			for i in 3:
				draw_colored_polygon(Vec.ellipse(Vector2(d.foot.x+9,d.foot.y+22),Vector2(d.radius*1.30-i*5,12.0-i*2)),Color(0.10,0.08,0.10,0.10))
	for d in leg_data:
		if _art.size()==6: _illustrated_limb(d)
		else: _limb(d)

func _tint(col: Color) -> Color:
	# Gray illustration contains its own highlights and shadows; brighten the
	# multiplier so the original character's material remains saturated.
	return Color(col.r*1.35,col.g*1.35,col.b*1.35,1.0)

func _segment(key: String,a: Vector2,b: Vector2,w: float,overlap: float,colour: Color,side: float) -> void:
	var direction := b-a
	if direction.length()<1: return
	var tex: Texture2D = _art[key]
	var j: Dictionary = _art_joints[key]
	var p0 := Vector2(j.from[0],j.from[1])
	var p1 := Vector2(j.to[0],j.to[1])
	var ax := (p1-p0).normalized()
	var ort := ax.orthogonal()
	var aim := direction.normalized()
	var per := aim.orthogonal()*(-1.0 if side>0 else 1.0)
	var st := (direction.length()+overlap)/maxf(1.0,(p1-p0).length())
	var sw := w/tex.get_width()
	var bx := aim*(ax.x*st)+per*(ort.x*sw)
	var by := aim*(ax.y*st)+per*(ort.y*sw)
	draw_set_transform_matrix(Transform2D(bx,by,a-aim*overlap*.5-bx*p0.x-by*p0.y))
	draw_texture(tex,Vector2.ZERO,_tint(colour))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _illustrated_limb(d: Dictionary) -> void:
	var a: Vector2=d.top
	var k: Vector2=d.knee
	var b: Vector2=d.foot
	var r: float=d.radius
	var side: float=d.side
	var seam: Color=d.seam
	var fabric := style!="skin"
	var pants := fabric or absf(seam.h-skin.h)>.10 or seam.v<skin.v*.52
	# The top of every texture is overlapped by 8 px beneath the measured sprite
	# seam. The calf and thigh share a rounded knee with no exposed gap.
	var material := skin.lerp(Color("#ce8d5f"),.18) if pants and not fabric else seam.lerp(skin,.16) if not fabric else seam
	var calf_key := "metal" if style=="metal" else ("fur" if style=="fur" else ("cloth" if style in ["suit","wrap","ghost"] else "calf"))
	var thigh_key := "metal" if style=="metal" else ("fur" if style=="fur" else ("cloth" if fabric else "thigh"))
	_segment(calf_key,k,b,r*1.18,2.0,material,side)
	_segment(thigh_key,a,k,r*1.78,4.0,material,side)
	if pants and not fabric:
		var hem := a.lerp(k,.42)
		_segment("cloth",a,hem,r*1.83,5.0,seam,side)
	# Remaining skin at the knee uses the sampled colour if the atlas already
	# shows bare thighs. Shoes use the character's own declared costume palette.
	var shoe_col := boots if style!="metal" else material.darkened(.16)
	if style=="ghost":shoe_col=material.lightened(.10)
	var shoe_w := maxf(58.0,r*1.74)
	var shoe_h := maxf(46.0,r*1.05)
	draw_set_transform(b,side*.08,Vector2(1 if side<0 else -1,1))
	draw_texture_rect(_art.boot,Rect2(-shoe_w*.54,-shoe_h*.70,shoe_w,shoe_h),false,_tint(shoe_col))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _limb(d: Dictionary) -> void:
	var a: Vector2 = d.top
	var k: Vector2 = d.knee
	var b: Vector2 = d.foot
	var r: float = d.radius
	var side: float = d.side
	var seam: Color = d.seam
	var flesh := seam.lerp(skin,0.66)
	var fabric := style!="skin"
	# A seam of fabric is continued a little over the thigh; warm exposed skin
	# uses the source sprite colour instead, producing a continuous silhouette.
	var pants := fabric or absf(seam.h-skin.h)>0.10 or (seam.v<skin.v*0.52)
	var material := seam if fabric else (flesh if pants else seam.lerp(skin,0.24))
	var calf_r := r*0.53
	var ankle_r := maxf(13.0,r*0.34)
	var n := (b-a).normalized().orthogonal()
	if n.x<0: n=-n
	var outline := Vec.path(a-n*r).quad(k-n*r*0.85,k-n*r*0.63).quad(b-n*calf_r,b-n*ankle_r).line(b+n*ankle_r).quad(b+n*calf_r,k+n*r*0.63).quad(k+n*r*0.85,a+n*r).done()
	var pal := Vec.pal(material)
	# Paint a real lower limb with shaded calves, knees and a stronger inner edge.
	Vec.cel(self,outline,pal,3.8,0.84,0.40)
	var shine := Vec.path(a-n*r*0.25).quad(k-n*r*0.30,b-n*ankle_r*0.38).quad(k+n*r*0.18,a+n*r*0.14).done()
	Vec.fill(self,shine,Color(material.lightened(0.32),0.50))
	var knee_r := Vector2(r*0.45,r*0.18)
	Vec.fill(self,Vec.ellipse(k,knee_r),Color(material.lightened(0.25),0.5))
	var contour := PackedVector2Array([k+Vector2(side*r*.24,-10),k+Vector2(side*r*.40,13),b+Vector2(side*ankle_r*.43,-7)])
	draw_polyline(contour,Color(material.darkened(0.40),0.75),maxf(2.0,r*.045),true)
	# Blend the join under the original sprite. The top has the exact sampled colour.
	var hem := a.lerp(k,0.42 if pants else 0.19)
	var hr := r*0.80
	var join := PackedVector2Array([a-n*r,a+n*r,hem+n*hr,hem-n*hr])
	draw_polygon(join,PackedColorArray([seam,seam,material,material]))
	if pants and not fabric:
		var cloth := Vec.path(a-n*r).quad(hem-n*hr,hem-n*hr).line(hem+n*hr).line(a+n*r).done()
		Vec.cel(self,cloth,Vec.pal(seam),2.6,0.75,0.3)
		draw_line(hem-n*hr,hem+n*hr,trim.darkened(0.12),3.0,true)
	if style=="wrap" or style=="metal" or style=="suit":
		var steps := 3 if style=="suit" else 5
		for i in range(1,steps):
			var q := a.lerp(b,float(i)/steps)
			var rr := lerpf(r*.78,ankle_r*1.12,float(i)/steps)
			draw_line(q-n*rr,q+n*rr,Color(material.darkened(0.38),0.8),3.4,true)
			draw_line(q-n*rr+Vector2(0,4),q+n*rr+Vector2(0,4),Color(material.lightened(0.31),0.8),2.4,true)
	if style=="fur":
		for i in 8:
			var q := a.lerp(b,(i+1.0)/10)
			draw_line(q+Vector2(-r*.30,-3),q+Vector2(-r*.12,5),Color(material.darkened(0.22),0.65),2.2,true)
	_boot(b,r,side,material,d.raised)

func _boot(b: Vector2, r: float, side: float, material: Color, raised: bool) -> void:
	var width := maxf(28.0,r*0.92)
	var ankle := maxf(15.0,r*.42)
	var h := clampf(r*0.85,33.0,60.0)
	var shoe := boots if style!="metal" else material.darkened(0.18)
	if style=="ghost": shoe=material.darkened(0.12)
	var toe := side*width*0.34
	var shape := Vec.path(b+Vector2(-ankle,-h)).line(b+Vector2(ankle,-h)).quad(b+Vector2(ankle+3,-2),b+Vector2(toe+width,9)).quad(b+Vector2(toe+width+4,18),b+Vector2(toe+width-6,23)).line(b+Vector2(toe-width+2,23)).quad(b+Vector2(toe-width-5,10),b+Vector2(-ankle,-h)).done()
	Vec.cel(self,shape,Vec.pal(shoe),4.3,0.92,0.42)
	var sole := PackedVector2Array([b+Vector2(toe-width+5,16),b+Vector2(toe+width-4,16),b+Vector2(toe+width-8,24),b+Vector2(toe-width+5,24)])
	Vec.fill(self,sole,trim.lerp(Color("#dad6ca"),0.45))
	draw_line(b+Vector2(toe-width+7,24),b+Vector2(toe+width-8,24),Color("#181721"),3,true)
	draw_line(b+Vector2(-ankle,-h+6),b+Vector2(ankle,-h+6),trim,4,true)
	for i in 3:
		var yy := -h+13+i*8.0
		draw_line(b+Vector2(-ankle*.55,yy),b+Vector2(ankle*.55,yy+3),Color(trim,0.88),2.6,true)
	if raised: draw_colored_polygon(Vec.ellipse(b+Vector2(0,5),Vector2(width*.70,14)),Color("#33343d"))
