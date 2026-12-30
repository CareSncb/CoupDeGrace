class_name ModernUI
extends RefCounted
## High-definition arena UI. Art never changes the logical coordinates.
const INK := Color("#101b27")
const PANEL := Color("#152333")
const MUTED := Color("#a5bac9")
const GOLD := Color("#ffc964")
const BLUE := Color("#38dfc5")
const RED := Color("#ff785c")
static var _font: Font
static var _display: Font
static func regular() -> Font:
	if _font == null and ResourceLoader.exists("res://assets/fonts/arena_text.ttf"): _font = load("res://assets/fonts/arena_text.ttf")
	return _font if _font != null else ThemeDB.fallback_font
static func display() -> Font:
	if _display == null and ResourceLoader.exists("res://assets/fonts/arena_bold.ttf"): _display = load("res://assets/fonts/arena_bold.ttf")
	return _display if _display != null else ThemeDB.fallback_font
static func panel(ci: CanvasItem, r: Rect2, color: Color, border := Color.TRANSPARENT, rad := 14, bw := 2) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(rad)
	box.set_border_width_all(bw if border.a > 0 else 0)
	box.border_color = border
	box.anti_aliasing = true
	box.anti_aliasing_size = 1.0
	ci.draw_style_box(box, r)
static func text(ci: CanvasItem, value: String, r: Rect2, px: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, bold := true) -> void:
	var f := display() if bold else regular()
	var sz := mini(px, maxi(12, floori(px * (r.size.x - 4.0) / maxf(1.0, f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x))))
	var baseline := r.position.y + (r.size.y - f.get_height(sz)) / 2.0 + f.get_ascent(sz)
	ci.draw_string(f, Vector2(r.position.x, baseline), value, align, r.size.x, sz, color)
static func bg(ci: CanvasItem, top: Color, bottom: Color, r := Rect2(0,0,1920,1080)) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),PackedColorArray([top,top,bottom,bottom]))
static func cover(ci: CanvasItem, tex: Texture2D, r: Rect2, color := Color.WHITE) -> void:
	if tex == null: return
	var ratio := maxf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
	var size := r.size / ratio
	ci.draw_texture_rect_region(tex,r,Rect2((tex.get_size()-size)/2.0,size),color)
