extends Node2D
## Main menu: the gym, the campaign and all existing modes in one navigable screen.
const ART = preload("res://assets/hd/phare.webp")
var items: Array = []
var sel := 0
var time := 0.0
var progress := 0
var total := 49
var reset_pending := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	GameData.story_fight = false
	GameData.story_result = ""
	GameData.mode = ""; GameData.rules = []; GameData.extra_mods = []; GameData.fight_seed = -1
	Sound.music("title"); Sound.crowd(-1.0)
	var s := GameData.load_save()
	progress = int(s.story)
	total = (GameData.load_json("res://data/story.json").FIGHTS as Array).size()
	items.append({"label": "REVOIR LA FINALE" if progress >= total else ("REPRENDRE LE COMBAT" if progress > 0 else "COMMENCER L’ASCENSION"), "sub": "%d / %d adversaires vaincus" % [progress,total], "act":"ending" if progress >= total else "story"})
	items.append({"label":"COMBAT LIBRE","sub":"Entraînement et adversaires","act":"free"})
	items.append({"label":"DÉFIS & MODES","sub":"Survie, tournée, mini-jeux","act":"modes"})
	items.append({"label":"DUEL","sub":"Affronter un ami en ligne","act":"duel"})
	items.append({"label":"MON CHAMPION","sub":"Personnaliser Nino","act":"champion"})
	items.append({"label":"COUPS SPÉCIAUX","sub":"Techniques et pouvoirs","act":"supers"})
	items.append({"label":"VESTIAIRE","sub":"Gants et équipements","act":"locker"})
	items.append({"label":"TROPHÉES","sub":"%d / %d objectifs" % [(s.trophies as Array).size(),Trophies.all().size()],"act":"trophies"})
	items.append({"label":"PROFILS","sub":"Sauvegarde %d" % maxi(GameData.slot,1),"act":"slots"})
	if progress > 0: items.append({"label":"REJOUER L’HISTOIRE","sub":"Réinitialise la campagne","act":"reset"})

func _item_rect(i: int) -> Rect2:
	if i == 0: return Rect2(72,282,810,142)
	return Rect2(72.0 + ((i-1)%2)*414,440.0 + floori((i-1)/2.0)*105,396,94)

func _go(i: int) -> void:
	Sound.play("menu_select", -4.0)
	var act: String = items[i].act
	if act == "reset":
		if not reset_pending: reset_pending = true; return
		var s := GameData.load_save(); s.story = 0; s.tries = 0; GameData.write_save(s)
		get_tree().reload_current_scene()
		return
	if act == "ending": GameData.story_result = "ending"
	var routes := {"story":"story","ending":"story","free":"menu","modes":"modes","duel":"duel","champion":"champion","supers":"supers","locker":"locker","trophies":"trophies","slots":"slots"}
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % routes[act])

func _move(h: int,v: int) -> void:
	var old := sel
	if sel == 0 and v > 0: sel = 1
	elif sel > 0:
		if v < 0 and sel < 3: sel = 0
		elif v != 0: sel = clampi(sel + v*2,0,items.size()-1)
		elif h != 0: sel = clampi(sel+h,1,items.size()-1)
	if old != sel: reset_pending = false; Sound.play("menu_move",-6.0)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_UP: _move(0,-1)
			KEY_DOWN: _move(0,1)
			KEY_LEFT: _move(-1,0)
			KEY_RIGHT: _move(1,0)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_X,KEY_C: _go(sel)
			KEY_ESCAPE: reset_pending = false
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: _move(0,-1)
			JOY_BUTTON_DPAD_DOWN: _move(0,1)
			JOY_BUTTON_DPAD_LEFT: _move(-1,0)
			JOY_BUTTON_DPAD_RIGHT: _move(1,0)
			JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_START: _go(sel)
			JOY_BUTTON_B: reset_pending = false
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		for i in items.size():
			if _item_rect(i).has_point(e.position):
				if sel != i: reset_pending = false
				sel = i; _go(i); return

func _process(dt: float) -> void:
	time += dt
	if "--shot" in OS.get_cmdline_user_args() and time > 0.8:
		get_viewport().get_texture().get_image().save_png(String(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--shot")+1]))
		get_tree().quit()
	queue_redraw()

func _draw() -> void:
	ModernUI.cover(self,ART,Rect2(0,0,1920,1080))
	draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(1300,0),Vector2(1300,1080),Vector2(0,1080)]),PackedColorArray([Color("#08121f"),Color(0.02,0.06,0.10,0),Color(0.02,0.06,0.10,0),Color("#08121f")]))
	draw_rect(Rect2(0,0,920,1080),Color(0.02,0.06,0.10,0.60))
	ModernUI.text(self,"COUP DE",Rect2(62,28,812,101),118,Color.WHITE)
	ModernUI.text(self,"GRÂCE",Rect2(62,124,810,125),148,ModernUI.GOLD)
	draw_rect(Rect2(72,259,810,3),Color(ModernUI.GOLD,0.5))
	for i in items.size():
		var r := _item_rect(i)
		var on := sel == i
		var d: Dictionary = items[i]
		var box := ModernUI.GOLD if on else Color(0.06,0.12,0.20,0.94)
		var ink := ModernUI.INK if on else Color.WHITE
		var muted := Color("#3d4651") if on else ModernUI.MUTED
		ModernUI.panel(self,r,box,ModernUI.GOLD if on else Color(0.6,0.72,0.82,0.28),16,3)
		var label: String = d.label
		if d.act == "reset" and reset_pending: label = "CONFIRMER ?"
		if i == 0:
			ModernUI.text(self,"CAMPAGNE  /  LE PHARE",Rect2(r.position+Vector2(24,9),Vector2(680,32)),25,muted)
			ModernUI.text(self,label,Rect2(r.position+Vector2(24,41),Vector2(physics_width(r),55)),58,ink)
			ModernUI.text(self,d.sub,Rect2(r.position+Vector2(24,105),Vector2(440,29)),24,muted,HORIZONTAL_ALIGNMENT_LEFT,false)
			ModernUI.panel(self,Rect2(r.end-Vector2(316,25),Vector2(290,8)),Color(ink,0.18),Color.TRANSPARENT,4)
			if progress > 0: ModernUI.panel(self,Rect2(r.end-Vector2(316,25),Vector2(290.0*progress/maxi(total,1),8)),ink,Color.TRANSPARENT,4)
		else:
			ModernUI.text(self,label,Rect2(r.position+Vector2(18,9),Vector2(r.size.x-36,42)),36,ink)
			ModernUI.text(self,d.sub,Rect2(r.position+Vector2(18,53),Vector2(r.size.x-36,28)),22,muted,HORIZONTAL_ALIGNMENT_LEFT,false)
	ModernUI.text(self,"A  Sélectionner     •     D-PAD  Naviguer" if not GameData.touch_ui() else "Touchez un mode pour commencer",Rect2(72,986,810,48),24,ModernUI.MUTED,HORIZONTAL_ALIGNMENT_LEFT,false)

func physics_width(r: Rect2) -> float:
	return r.size.x - 48
