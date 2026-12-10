extends Node2D
## The trophy room: every trophy as a medal, gold when unlocked, dark with a padlock when not; the
## selected one shows what it asks for. Touch: tap a medal; keys / pad: arrows; Escape / B: back.

const INK := Color(0.05, 0.02, 0.06)
const COLS := 8
const TILE := Vector2(206, 196)
const GAP := Vector2(16, 14)

var list: Array = []
var have: Array = []
var sel := 0
var scroll := 0.0     # the medals scroll under the title (there are more than fit)
var time := 0.0
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 0.9
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	list = Trophies.all()
	have = GameData.load_save().trophies
	Sound.music("title")


func _tile(i: int) -> Rect2:
	var w := COLS * TILE.x + (COLS - 1) * GAP.x
	return Rect2(Vector2((1920.0 - w) / 2.0 + (i % COLS) * (TILE.x + GAP.x), 150 + (i / COLS) * (TILE.y + GAP.y) - scroll), TILE)


func _max_scroll() -> float:
	return maxf(0.0, ceil(list.size() / float(COLS)) * (TILE.y + GAP.y) - (1000.0 - 150.0))


func _follow() -> void:
	var top := (sel / COLS) * (TILE.y + GAP.y)
	if top - scroll < 0.0: scroll = top
	if top + TILE.y - scroll > 1000.0 - 150.0: scroll = top + TILE.y - (1000.0 - 150.0)


func _unhandled_input(e: InputEvent) -> void:
	var mv := 0
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_LEFT: mv = -1
			KEY_RIGHT: mv = 1
			KEY_UP: mv = -COLS
			KEY_DOWN: mv = COLS
			KEY_ESCAPE, KEY_BACKSPACE, KEY_ENTER, KEY_SPACE: _back(); return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT: mv = -1
			JOY_BUTTON_DPAD_RIGHT: mv = 1
			JOY_BUTTON_DPAD_UP: mv = -COLS
			JOY_BUTTON_DPAD_DOWN: mv = COLS
			JOY_BUTTON_B, JOY_BUTTON_START: _back(); return
	elif e is InputEventScreenDrag:
		scroll = clampf(scroll - e.relative.y, 0.0, _max_scroll())
		return
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		scroll = clampf(scroll + (-70.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 70.0), 0.0, _max_scroll())
		return
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		if Rect2(40, 30, 220, 80).has_point(e.position): _back(); return
		for i in list.size():
			if _tile(i).has_point(e.position) and e.position.y > 140 and e.position.y < 1000: sel = i; Sound.play("menu_move", -6.0)
	if mv != 0:
		sel = clampi(sel + mv, 0, list.size() - 1)
		_follow()
		Sound.play("menu_move", -6.0)


func _back() -> void:
	Sound.play("menu_select", -4.0)
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _process(dt: float) -> void:
	time += dt
	if "--shot" in OS.get_cmdline_user_args() and time > 0.6:
		get_viewport().get_texture().get_image().save_png(String(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


func _text(s: String, pos: Vector2, size_px: int, col: Color, outline := 0, w := 1600.0, bold := true) -> void:
	var f: Font = _bold if bold else _font
	if outline > 0: draw_string_outline(f, Vector2(pos.x - w / 2, pos.y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, outline, INK)
	draw_string(f, Vector2(pos.x - w / 2, pos.y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, col)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color("#22142a"), Color("#2a1a10"), Color("#07040c"), Color("#07040c")]))
	for i in 3:
		var x := 960.0 + sin(time * 0.3 + i * 2.1) * 700.0
		draw_polygon(PackedVector2Array([Vector2(x - 40, -10), Vector2(x + 40, -10), Vector2(x + 380, 1100), Vector2(x - 380, 1100)]),
			PackedColorArray([Color(1, 0.9, 0.6, 0.06), Color(1, 0.9, 0.6, 0.06), Color(1, 0.9, 0.6, 0.0), Color(1, 0.9, 0.6, 0.0)]))
	for i in list.size():
		var t: Dictionary = list[i]
		var r := _tile(i)
		if r.end.y < 130.0 or r.position.y > 1000.0: continue
		var got := have.has(t.id)
		var on := i == sel
		var poly := PackedVector2Array([r.position + Vector2(14, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(14, 0), Vector2(r.position.x, r.end.y)])
		draw_colored_polygon(poly, Color(0.2, 0.13, 0.04, 0.95) if got else Color(0.08, 0.06, 0.1, 0.95))
		Vec.outline(self, poly, Color("#ffd23a") if on else (Color(1, 0.8, 0.3, 0.6) if got else Color(1, 1, 1, 0.2)), 5 if on else 2.5)
		var c := r.position + Vector2(TILE.x / 2, 78)
		_medal(c, String(t.icon), got)
		_text(String(t.name) if got or on else "???", Vector2(c.x, r.end.y - 22), _fit(String(t.name), 20, TILE.x - 20), Color.WHITE if got else Color(1, 1, 1, 0.45), 4, TILE.x - 10)
	draw_rect(Rect2(0, 0, 1920, 140), Color("#1c1222"))
	_text("SALLE DES TROPHÉES", Vector2(960, 100), 70, Color("#ffd23a"), 12)
	_text("%d / %d" % [have.size(), list.size()], Vector2(1760, 92), 40, Color.WHITE, 8, 300)
	_text("◀ RETOUR", Vector2(150, 84), 30, Color(1, 1, 1, 0.75), 6, 300)
	# the selected trophy, in full
	var t2: Dictionary = list[sel]
	var got2 := have.has(t2.id)
	draw_rect(Rect2(0, 1000, 1920, 80), Color(0, 0, 0, 0.6))
	_text(("✔ " if got2 else "🔒 ") + String(t2.name) + " — " + String(t2.desc), Vector2(960, 1050), 30, Color("#ffd23a") if got2 else Color(1, 1, 1, 0.8), 0, 1800, false)


func _fit(s: String, size_px: int, w: float) -> int:
	var sz := size_px
	while sz > 12 and _bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz


## A round medal with an engraved icon; dark and locked when not won yet.
func _medal(c: Vector2, icon: String, got: bool) -> void:
	var gold := Color("#ffcf3a") if got else Color(0.3, 0.28, 0.34)
	var deep := Color("#b87a10") if got else Color(0.18, 0.16, 0.22)
	draw_circle(c, 58, INK)
	draw_circle(c, 54, deep)
	draw_circle(c + Vector2(-3, -3), 48, gold)
	if got:
		draw_arc(c, 44, PI * 1.05, PI * 1.6, 12, Color(1, 1, 1, 0.6), 5)
		var g := fmod(time * 0.6 + c.x * 0.001, 2.0)
		if g < 1.0: draw_colored_polygon(Fx.star(c + Vector2(30, -30), 10 * sin(g * PI), 3, 4, time), Color(1, 1, 1, 0.9))
	var ink := Color(0.35, 0.18, 0.0) if got else Color(0.12, 0.1, 0.15)
	_icon(c + Vector2(-3, -3), icon, ink)
	if not got:
		draw_rect(Rect2(c + Vector2(14, 10), Vector2(30, 24)), Color(0.55, 0.5, 0.6))
		draw_arc(c + Vector2(29, 10), 10, PI, TAU, 10, Color(0.55, 0.5, 0.6), 5)


func _icon(c: Vector2, icon: String, col: Color) -> void:
	match icon:
		"glove":
			draw_circle(c + Vector2(0, -4), 22, col)
			draw_rect(Rect2(c + Vector2(-14, 12), Vector2(28, 16)), col)
		"belt":
			draw_rect(Rect2(c + Vector2(-34, -8), Vector2(68, 16)), col)
			draw_circle(c, 16, col)
		"crown":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-28, 16), c + Vector2(-28, -14), c + Vector2(-14, 0), c + Vector2(0, -22), c + Vector2(14, 0), c + Vector2(28, -14), c + Vector2(28, 16)]), col)
		"star", "legend":
			draw_colored_polygon(Fx.star(c, 30, 13, 5, -PI / 2), col)
			if icon == "legend": draw_rect(Rect2(c + Vector2(-26, 22), Vector2(52, 6)), col)
		"lighthouse":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-12, 28), c + Vector2(-7, -14), c + Vector2(7, -14), c + Vector2(12, 28)]), col)
			draw_rect(Rect2(c + Vector2(-10, -26), Vector2(20, 12)), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(10, -20), c + Vector2(34, -30), c + Vector2(34, -10)]), col)
		"bolt":
			draw_colored_polygon(PackedVector2Array([c + Vector2(6, -30), c + Vector2(-16, 4), c + Vector2(0, 4), c + Vector2(-6, 30), c + Vector2(16, -6), c + Vector2(0, -6)]), col)
		"shield":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-22, -22), c + Vector2(22, -22), c + Vector2(20, 6), c + Vector2(0, 28), c + Vector2(-20, 6)]), col)
		"fire":
			draw_colored_polygon(Flame.shape(c + Vector2(0, 8), 16, 1.6, 3, 0.4, 1.0), col)
		"wind":
			for k in 3: draw_arc(c + Vector2(-6, -14 + k * 14), 16 - k * 3, -PI * 0.9, PI * 0.2, 10, col, 5)
		"target":
			draw_arc(c, 26, 0, TAU, 24, col, 5)
			draw_arc(c, 14, 0, TAU, 18, col, 5)
			draw_circle(c, 5, col)
		"heart":
			draw_circle(c + Vector2(-10, -6), 13, col)
			draw_circle(c + Vector2(10, -6), 13, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-22, 0), c + Vector2(22, 0), c + Vector2(0, 26)]), col)
		"clock":
			draw_arc(c, 26, 0, TAU, 24, col, 5)
			draw_line(c, c + Vector2(0, -18), col, 5)
			draw_line(c, c + Vector2(13, 6), col, 5)
		"duck":
			draw_circle(c + Vector2(-4, 8), 20, col)
			draw_circle(c + Vector2(10, -14), 12, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(20, -16), c + Vector2(32, -12), c + Vector2(20, -8)]), col)
