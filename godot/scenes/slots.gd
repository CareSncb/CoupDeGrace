extends Node2D
## Save select, shown at launch: three slots, each with where its story stands (fight, chapter),
## its trophies and wins, or "new game". Picking one opens the title screen on that save, ready
## to continue. Erase: the small button on a card (or Delete / Y), then confirm with a second press.
## Touch: tap a card. Keyboard / gamepad: up/down, Enter / A.

const INK := Color(0.05, 0.02, 0.06)
const ART = preload("res://assets/hd/phare.webp")

var sel := 0
var time := 0.0
var confirm := -1          # slot waiting for the second press to be erased
var info: Array = []       # per slot: {used, story, total, chapter, trophies, wins}
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 1.0
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2.ZERO)
	Sound.music("title")
	Sound.crowd(-1.0)
	_read()
	if GameData.slot > 0: sel = GameData.slot - 1


func _read() -> void:
	info.clear()
	var total: int = (GameData.load_json("res://data/story.json").FIGHTS as Array).size()
	var trophies := Trophies.all().size()
	for i in range(1, GameData.SLOTS + 1):
		var used := GameData.slot_used(i)
		var s := GameData.load_save(i)
		info.append({"used": used, "story": int(s.story), "total": total, "chapter": _chapter(int(s.story)),
			"trophies": (s.trophies as Array).size(), "of": trophies, "wins": int(s.wins)})


## Circuit name of story fight n (the one to play next).
func _chapter(n: int) -> String:
	var k := 0
	for c in GameData.circuits():
		if c.get("bonus", false): continue  # not in the story
		k += (c.opponents as Array).size()
		if n < k: return String(c.name)
	return "Histoire terminée"


func _card(i: int) -> Rect2:
	return Rect2(72 + i * 614, 316, 548, 510)


func _erase_btn(i: int) -> Rect2:
	var r := _card(i)
	return Rect2(r.position.x + 26, r.end.y - 76, r.size.x - 52, 50)


func _pick(i: int) -> void:
	Sound.play("menu_select", -4.0)
	GameData.slot = i + 1
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _erase(i: int) -> void:
	if not info[i].used: return
	if confirm != i:
		confirm = i
		Sound.play("block", -6.0)
		return
	GameData.erase_slot(i + 1)
	confirm = -1
	Sound.play("glass_break", -8.0)
	_read()


func _unhandled_input(e: InputEvent) -> void:
	var mv := 0
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_UP, KEY_LEFT: mv = -1
			KEY_DOWN, KEY_RIGHT: mv = 1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C: _pick(sel)
			KEY_DELETE, KEY_BACKSPACE: _erase(sel)
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT: mv = -1
			JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT: mv = 1
			JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_START: _pick(sel)
			JOY_BUTTON_Y: _erase(sel)
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		for i in GameData.SLOTS:
			if info[i].used and _erase_btn(i).has_point(e.position): sel = i; _erase(i); return
			if _card(i).has_point(e.position): sel = i; _pick(i); return
	if mv != 0:
		sel = clampi(sel + mv, 0, GameData.SLOTS - 1)
		confirm = -1
		Sound.play("menu_move", -6.0)


func _process(dt: float) -> void:
	time += dt
	if "--shot" in OS.get_cmdline_user_args() and time > 0.6:
		get_viewport().get_texture().get_image().save_png(String(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--shot") + 1]))
		get_tree().quit()
	queue_redraw()


func _draw() -> void:
	ModernUI.cover(self,ART,Rect2(0,0,1920,1080))
	draw_rect(Rect2(0,0,1920,1080),Color(0.02,0.06,0.10,0.77))
	ModernUI.text(self,"COUP DE GRÂCE",Rect2(72,45,1776,105),110,ModernUI.GOLD)
	ModernUI.text(self,"CHOISIR SON PROFIL",Rect2(72,158,1776,90),74,Color.WHITE)
	ModernUI.text(self,"Chaque profil conserve sa propre progression.",Rect2(72,245,1776,45),31,ModernUI.MUTED,HORIZONTAL_ALIGNMENT_LEFT,false)
	for i in GameData.SLOTS:
		var d: Dictionary = info[i]
		var r := _card(i)
		var on := i == sel
		var x := r.position.x + 26
		var w := r.size.x-52
		ModernUI.panel(self,r,Color(0.08,0.14,0.21,0.94),ModernUI.GOLD if on else Color("#405363"),24,5 if on else 2)
		ModernUI.text(self,"PROFIL %02d" % (i+1),Rect2(x,r.position.y+20,w,56),43,ModernUI.GOLD if on else ModernUI.MUTED)
		draw_line(Vector2(x,r.position.y+89),Vector2(x+w,r.position.y+89),Color("#405363"),2,true)
		if not d.used:
			ModernUI.text(self,"NOUVELLE PARTIE",Rect2(x,r.position.y+132,w,70),60,Color.WHITE)
			ModernUI.text(self,"Un nouveau départ.",Rect2(x,r.position.y+215,w,48),31,ModernUI.MUTED,HORIZONTAL_ALIGNMENT_LEFT,false)
			ModernUI.panel(self,Rect2(x,r.end.y-76,w,50),ModernUI.GOLD if on else ModernUI.PANEL,Color.TRANSPARENT,10)
			ModernUI.text(self,"COMMENCER",Rect2(x,r.end.y-76,w,50),29,ModernUI.INK if on else Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
			continue
		ModernUI.text(self,"CAMPAGNE TERMINÉE" if d.story >= d.total else "COMBAT %d / %d" % [d.story+1,d.total],Rect2(x,r.position.y+111,w,65),55,Color.WHITE)
		ModernUI.text(self,String(d.chapter),Rect2(x,r.position.y+180,w,54),33,ModernUI.GOLD)
		ModernUI.panel(self,Rect2(x,r.position.y+252,w,12),Color("#344757"),Color.TRANSPARENT,6)
		if d.story > 0: ModernUI.panel(self,Rect2(x,r.position.y+252,w*clampf(float(d.story)/d.total,0,1),12),ModernUI.BLUE,Color.TRANSPARENT,6)
		ModernUI.text(self,"%d victoires   •   %d trophées" % [d.wins,d.trophies],Rect2(x,r.position.y+292,w,54),31,ModernUI.MUTED,HORIZONTAL_ALIGNMENT_LEFT,false)
		var er := _erase_btn(i)
		ModernUI.panel(self,er,Color("#a83d35") if confirm == i else Color("#27394a"),Color.TRANSPARENT,10)
		ModernUI.text(self,"CONFIRMER LA SUPPRESSION" if confirm == i else "EFFACER LE PROFIL",er,28,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	ModernUI.text(self,"A  Jouer     •     Y  Effacer" if not GameData.touch_ui() else "Touchez un profil pour jouer",Rect2(72,938,1776,65),28,ModernUI.MUTED,HORIZONTAL_ALIGNMENT_CENTER,false)
