class_name RetroStage
extends Node2D
## Original pixel-tile venue. Drawn on a 480×270 coordinate lattice, independent of the
## high-resolution simulation and of the boxers' existing original rigs.
const PALETTES := {
	"bronze": ["#14263a","#223b4e","#36586a","#b5ddc8","#6b9b9f","#447780","#d99851","#ffda86"],
	"argent": ["#101d39","#1c3159","#304e79","#b4d7ed","#6798bd","#426b92","#6484bd","#e4f0e2"],
	"or": ["#321e32","#513040","#70464a","#f0d7a2","#bd9c70","#8d694a","#bf893e","#ffe4a0"],
	"platine": ["#191632","#30234d","#423768","#bac5ef","#7f89b6","#555b96","#9d63c9","#f9b9ec"],
	"foraine": ["#34243e","#58314c","#865069","#eac3b4","#c48b87","#925f72","#cb6b65","#ffdb93"],
	"sauvage": ["#172d33","#284741","#466850","#cedcaf","#8eac80","#5b8468","#b88955","#e9d998"],
	"frisson": ["#201b32","#322744","#50405b","#c4bed4","#89809f","#665975","#97698d","#efb6da"],
	"aventure": ["#162b40","#213f58","#3c5a70","#c2dbd3","#82aeb0","#557d91","#ca905b","#ffdfab"],
	"maison": ["#2b2839","#454052","#635c68","#e3d3bb","#ad9b89","#796f77","#c48268","#ffe4b2"],
	"bizarre": ["#211c39","#3a2f5c","#5b4677","#d6d3ec","#9b8cbf","#6b5b95","#df93a5","#f8cbec"],
	"legendes": ["#122d36","#1f4750","#356974","#c4dedf","#7c9fa7","#416b78","#c99751","#fff0b0"],
	"secret": ["#141d2a","#253046","#3c465c","#c9d5de","#8b9caf","#5a6c85","#bc7c62","#f4be8a"],
}
const INK := Color("#172234")
const SHIRTS := ["#47617c","#895350","#57786e","#847454","#61577c","#7d6859","#484e64","#9d7965"]
const SKINS := ["#dcb08a","#bc886a","#936748","#765140"]

var circuit := "bronze"
var hype := 0.0
var frame := 0
var clock := 0.0
var colors: Array[Color] = []
var audience: BoxerView.Part


func _ready() -> void:
	scale = Vector2(4,4)
	for c in PALETTES.get(circuit, PALETTES.bronze): colors.append(Color(c))
	_make_part(_back)
	audience = _make_part(_crowd)
	_make_part(_ring)


func _make_part(paint: Callable) -> BoxerView.Part:
	var part := BoxerView.Part.new()
	part.paint = paint
	add_child(part)
	return part


func _process(dt: float) -> void:
	clock += dt
	var f := int(clock * 8.0)
	if f == frame: return
	frame = f
	audience.queue_redraw()


static func _hash(x: int, y: int) -> int:
	return (((x + 29) * 374761393) ^ ((y + 17) * 668265263)) & 0xFFFFFFFF


static func _rect(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), c)


static func _poly(ci: CanvasItem, color: Color, pts: Array) -> void:
	var p := PackedVector2Array()
	for q in pts: p.append(Vector2(q[0], q[1]))
	ci.draw_colored_polygon(p, color)


static func _line(ci: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	ci.draw_line(a, b, color, width, false)


func _back(ci: CanvasItem) -> void:
	var wall := colors[0]; var middle := colors[1]; var rail := colors[2]
	var accent := colors[6]; var lamp := colors[7]
	_rect(ci,-60,-35,600,220,wall)
	for x in range(-24,520,49):
		_rect(ci,x,0,3,148,middle); _rect(ci,x+3,0,1,148,rail)
		_rect(ci,x+7,16,31,4,Color("#0f1825")); _rect(ci,x+9,17,27,2,lamp)
		_rect(ci,x+12,19,21,1,accent)
	_rect(ci,-60,33,600,4,middle); _rect(ci,-60,37,600,1,rail)


func _person(ci: CanvasItem, x: int, y: int, h: int, cheer: bool) -> void:
	var shirt := Color(SHIRTS[h % SHIRTS.size()])
	var skin := Color(SKINS[(h >> 5) % SKINS.size()])
	var cap := (h >> 10) % 4 == 0
	_rect(ci,x-6,y+7,12,14,INK); _rect(ci,x-5,y+8,10,12,shirt)
	_rect(ci,x-4,y+7,8,2,Color("#9b9c9b"))
	if (h >> 14) % 3 == 0: _rect(ci,x-4,y+11,8,2,Color("#b29d81"))
	if (h >> 16) % 4 == 0: _rect(ci,x-1,y+9,2,9,INK)
	_rect(ci,x-5,y+18,10,2,INK); _rect(ci,x-4,y,8,9,INK)
	_rect(ci,x-3,y+1,6,6,skin); _rect(ci,x-3,y+1,6,2,shirt if cap else Color("#30283a"))
	if (h >> 12) % 5 == 0: _rect(ci,x-4,y+2,2,6,Color("#33283a"))
	_rect(ci,x-2,y+4,1,1,INK); _rect(ci,x+1,y+4,1,1,INK)
	if cap: _rect(ci,x-4,y+2,9,1,shirt)
	if cheer:
		_rect(ci,x-8,y+1,3,10,skin); _rect(ci,x+5,y+2,3,10,skin)
		_rect(ci,x-8,y,3,3,Color("#f2d1aa")); _rect(ci,x+5,y+1,3,3,Color("#f2d1aa"))
	else:
		_rect(ci,x-7,y+11,3,7,shirt); _rect(ci,x+4,y+11,3,7,shirt)


func _crowd(ci: CanvasItem) -> void:
	for row in 5:
		var y := 44 + row * 22
		_rect(ci,-60,y+17,600,7,colors[1]); _rect(ci,-60,y+17,600,2,colors[2])
		var spacing := 12 + row
		for col in range(-5,ceili(530.0/spacing)):
			var h := _hash(col,row)
			var tick := frame + h % 7
			var cheer := hype > 0.28 and h % 5 == 0 and tick % 5 < 3
			var bob := -2 if cheer else (-1 if tick % 11 == 0 else 0)
			var pos := Vector2(col*spacing+(row%2)*6+h%3-1,y+bob+((h>>11)%3)-1)
			var sz := 0.8 + row * 0.05
			ci.draw_set_transform(pos, 0.0, Vector2(sz,sz))
			_person(ci,0,0,h,cheer)
			ci.draw_set_transform(Vector2.ZERO)


func _ring(ci: CanvasItem) -> void:
	var rail := colors[2]; var mat_light := colors[3]; var mat := colors[4]
	var mat_dark := colors[5]; var accent := colors[6]; var lamp := colors[7]
	_rect(ci,-60,148,600,16,INK); _rect(ci,-60,153,600,3,rail)
	_poly(ci,mat_dark,[[58,150],[422,150],[560,280],[-80,280]])
	_poly(ci,mat,[[63,158],[417,158],[560,280],[-80,280]])
	_poly(ci,mat_light,[[63,158],[417,158],[451,185],[29,185]])
	_poly(ci,mat,[[29,185],[451,185],[496,225],[-16,225]])
	_poly(ci,mat_dark,[[-16,225],[496,225],[560,280],[-80,280]])
	for y in [168,200,242]: _line(ci,Vector2(-35,y),Vector2(515,y),mat_dark,1)
	for i in 72:
		var h := _hash(i,15)
		_rect(ci,h%460+10,167+((h>>12)%96),2+h%3,1,mat_light if i%3==0 else mat_dark)
	# Original double-chevron floor device.
	_poly(ci,mat_dark,[[240,184],[306,210],[240,236],[174,210]])
	_poly(ci,mat_light,[[240,189],[292,210],[240,231],[188,210]])
	_poly(ci,mat,[[240,193],[282,210],[240,227],[198,210]])
	_poly(ci,mat_dark,[[219,204],[240,196],[261,204],[240,217]])
	_poly(ci,accent,[[224,204],[240,198],[256,204],[240,214]])
	_poly(ci,mat_dark,[[218,211],[240,220],[262,211],[240,224]])
	_rect(ci,59,148,362,7,INK); _rect(ci,61,148,358,3,accent)
	for x in [62,418]:
		_rect(ci,x-4,80,8,79,INK); _rect(ci,x-3,81,6,75,rail)
		_rect(ci,x-2,82,2,73,mat_light); _rect(ci,x-6,78,12,5,INK)
		_rect(ci,x-5,78,10,3,lamp)
		for y in [100,119,138]:
			_rect(ci,x-7,y-5,14,10,INK); _rect(ci,x-6,y-4,12,8,accent)
			_rect(ci,x-5,y-3,10,2,lamp)
	var ropes := [lamp,accent,mat_light]
	for i in 3:
		var y := 100+i*19; var c: Color = ropes[i]
		_line(ci,Vector2(69,y),Vector2(411,y),INK,5)
		_line(ci,Vector2(69,y),Vector2(411,y),c,3)
		_line(ci,Vector2(69,y-1),Vector2(411,y-1),Color("#f4eed0"),1)
		for side in [-1,1]:
			var x := 62 if side<0 else 418; var end := -65 if side<0 else 545
			_line(ci,Vector2(x,y),Vector2(end,y+46),INK,5)
			_line(ci,Vector2(x,y),Vector2(end,y+46),c,3)
	for x in [143,337]:
		_rect(ci,x,99,3,41,INK); _rect(ci,x,100,2,39,rail)
