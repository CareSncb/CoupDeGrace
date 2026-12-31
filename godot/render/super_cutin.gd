class_name SuperCutin
extends Node2D
## Short, unobtrusive anticipation banner. The two fighters remain visible;
## the actual charge and strike are performed by the fight animation, not this card.
const DURATION := 0.42
var t := 0.0
var active := false
var title := "COUP DE GRÂCE !"
var element := "feu"
var hits := 1
var _linger := 0.0
var _color := ModernUI.GOLD

func _ready() -> void: visible=false

func start() -> void:
	t=0.0
	_linger=0.75
	active=true
	visible=true
	match element:
		"glace":_color=Color("#83eaff")
		"foudre":_color=Color("#c1cbff")
		"lumiere":_color=Color("#ffe087")
		_:_color=Color("#ffb260")
	queue_redraw()

func _process(dt: float) -> void:
	if not visible:return
	t+=dt
	if t>=DURATION:active=false
	if t>=DURATION+_linger:
		visible=false
		return
	queue_redraw()

func _draw() -> void:
	var w := smoothstep(0.0,0.12,t)
	var a := w*(1.0-smoothstep(DURATION+0.38,DURATION+_linger,t))
	var r := Rect2(48.0-(1.0-w)*430.0,324,530,151)
	# No opaque full-screen flash; highlights frame the ring instead.
	draw_line(Vector2(0,177),Vector2(1920,177),Color(_color,a*.26),3,true)
	ModernUI.panel(self,r,Color(.045,.075,.12,.93*a),Color(_color,a),16,2)
	draw_rect(Rect2(r.position+Vector2(12,10),Vector2(6,131)),Color(_color,a))
	ModernUI.text(self,"TECHNIQUE SPÉCIALE",Rect2(r.position+Vector2(32,12),Vector2(476,35)),25,Color(_color,a))
	ModernUI.text(self,title,Rect2(r.position+Vector2(32,49),Vector2(476,56)),52,Color(Color.WHITE,a))
	ModernUI.text(self,"%d IMPACT%s" % [hits,"S" if hits>1 else ""],Rect2(r.position+Vector2(32,107),Vector2(476,32)),25,Color(ModernUI.MUTED,a))
