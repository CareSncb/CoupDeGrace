class_name PauseMenu
extends Node2D
## The pause button (under the clock) and the pause screen: RESUME or MAIN MENU.
## fight.gd owns the pause state; this node draws it and reports the choice through `chosen`.

const INK := Color(0.05, 0.02, 0.06)
const BUTTON := Rect2(918, 150, 84, 56)

var open := false
var sel := 0
var items := ["REPRENDRE", "MENU PRINCIPAL"]
var chosen: Callable  # chosen.call(index), -1 for the pause button
var show_button := true
var time := 0.0
var _font: FontVariation


func _ready() -> void:
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 1.0
	_font.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)


func item_rect(i: int) -> Rect2:
	return Rect2(660, 470 + i * 140, 600, 110)


## Handles a tap or click; returns true when it used it.
func tap(pos: Vector2) -> bool:
	if not open:
		if show_button and BUTTON.grow(16).has_point(pos):
			chosen.call(-1)
			return true
		return false
	for i in items.size():
		if item_rect(i).has_point(pos):
			sel = i
			chosen.call(i)
			return true
	return true


func move(d: int) -> void:
	sel = (sel + d + items.size()) % items.size()


func _process(dt: float) -> void:
	time += dt
	queue_redraw()


func _draw() -> void:
	if not open:
		if not show_button: return
		var r := BUTTON
		draw_rect(r.grow(3), Color(INK, 0.75))
		draw_rect(r, Color(0.12, 0.08, 0.16, 0.85))
		draw_rect(Rect2(r.position + Vector2(29, 13), Vector2(9, 30)), Color(1, 1, 1, 0.85))
		draw_rect(Rect2(r.position + Vector2(46, 13), Vector2(9, 30)), Color(1, 1, 1, 0.85))
		return
	draw_rect(Rect2(0, 0, 1920, 1080), Color(INK, 0.72))
	for i in 40:
		var x := fmod(i * 97.0 + time * 40.0, 2400.0) - 240.0
		draw_line(Vector2(x, 0), Vector2(x - 300, 1080), Color(1, 1, 1, 0.03), 14)
	var w := 1400.0
	draw_string_outline(_font, Vector2(960 - w / 2, 380), "PAUSE", HORIZONTAL_ALIGNMENT_CENTER, w, 140, 24, INK)
	draw_string(_font, Vector2(960 - w / 2, 380), "PAUSE", HORIZONTAL_ALIGNMENT_CENTER, w, 140, Color("#ffd23a"))
	for i in items.size():
		var r := item_rect(i)
		var on := i == sel
		var poly := PackedVector2Array([r.position + Vector2(24, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(24, 0), Vector2(r.position.x, r.end.y)])
		draw_colored_polygon(poly, Color("#ffd23a") if on else Color(0.08, 0.05, 0.12, 0.95))
		Vec.outline(self, poly, INK if on else Color(1, 1, 1, 0.4), 6 if on else 3)
		var tx := Vector2(r.position.x, r.position.y + 72)
		if not on: draw_string_outline(_font, tx, items[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 52, 8, INK)
		draw_string(_font, tx, items[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 52, INK if on else Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(0, 820), "Le combat en cours sera perdu si tu quittes.", HORIZONTAL_ALIGNMENT_CENTER, 1920, 26, Color(1, 1, 1, 0.55))
