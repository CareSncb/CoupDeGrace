extends Node2D
## Story mode: plays the pages of the current chapter (title cards and dialogue lines with
## portraits), then starts the fight; after the fight, plays the victory lines or Papy Rocco's
## encouragement, saves, and goes on. Text: res://data/story.json (src/data/story.js).
## Advance: tap, click, Enter, Space, A / X. Escape / Start: back to the title.

const INK := Color(0.05, 0.02, 0.06)
const ART = preload("res://assets/hd/phare.webp")
const CPS := 65.0  # typewriter speed, characters per second

var story: Dictionary
var save: Dictionary
var pages: Array = []      # {kind: "title"|"line"|"fight"|"end", ...}
var idx := 0
var shown := 0.0           # characters shown on the current line
var time := 0.0
var page_t := 0.0
var left_who := "nino"
var right_who := ""
var _font: Font
var _back: BoxerView.Part
var _accent := Color("#ffd23a")
var _bold: FontVariation
var _left: BoxerView.Part
var _right: BoxerView.Part
var _left_look := {}
var _right_look := {}
var _mood := {"left": "focus", "right": "focus"}


func _ready() -> void:
	_back = BoxerView.Part.new()
	_back.z_index = -2
	_back.paint = _bg
	add_child(_back)
	_font = ModernUI.regular()
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 0.9
	_bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.15, 1), Vector2.ZERO)
	story = GameData.load_json("res://data/story.json")
	Sound.music("title")
	Sound.crowd(-1.0)
	save = GameData.load_save()
	_left = _portrait(Vector2(460, 690), 1.0)
	_right = _portrait(Vector2(1450, 690), -1.0)
	_build()
	_enter()


func _portrait(pos: Vector2, facing: float) -> BoxerView.Part:
	var p := BoxerView.Part.new()
	p.position = pos
	p.scale = Vector2(facing, 1.0) * 1.45
	p.z_index = -1
	p.paint = func(ci: CanvasItem) -> void:
		var side := "left" if facing > 0 else "right"
		var who: String = left_who if facing > 0 else right_who
		if who == "": return
		if ArcadeSprite.draw_portrait(ci, who, Vector2(0, -170), 420.0, false, ArcadeSprite.portrait_mood(who, _mood[side])): return
		Portrait.draw(ci, _left_look if facing > 0 else _right_look, _mood[side], 0.3)
	add_child(p)
	return p


## Builds the pages from the saved progress (and the result of the fight just played).
func _build() -> void:
	pages = []
	idx = 0
	var n: int = save.story
	var fights: Array = story.FIGHTS
	if GameData.story_result == "ending" or n >= fights.size():
		GameData.story_result = ""
		for l in story.ENDING: pages.append(_line(l))
		pages.append({"kind":"title","title":"LE PHARE RESTE ALLUMÉ","sub":"Campagne terminée","end":true})
		return
	if GameData.story_result != "" and n < fights.size():
		if GameData.story_result == "win":
			for l in fights[n].win: pages.append(_line(l))
			n += 1
			save.story = n; save.tries = 0
			# the end of a chapter: Papy Rocco teaches a new super punch, equipped at once
			var levels: Array = GameData.tuning().super.levels
			for i in levels.size():
				if int(levels[i].get("unlock", 0)) == n and n > 0:
					save.superLevel = i + 1
					pages.append({"kind": "title", "title": "NOUVEAU SUPER COUP", "sub": String(levels[i].name)})
					pages.append(_line({"who": "rocco", "mood": "victory", "text": "Je t’apprends ma botte secrète : « %s ». %s Remplis ta flèche et lâche-la !" % [String(levels[i].name).capitalize(), String(levels[i].desc)]}))
			# beating some boxers gives a new element for the lit arrow (tuning.elements)
			for el in GameData.tuning().get("elements", []):
				if String(el.get("beat", "")) == String(fights[n - 1].opp):
					pages.append({"kind": "title", "title": "NOUVEAU POUVOIR", "sub": "%s !" % String(el.name)})
					pages.append(_line({"who": "rocco", "mood": "jolly", "text": "Tu lui as pris son secret : le pouvoir de la %s. %s Choisis-le dans tes coups spéciaux." % [String(el.name).to_lower(), String(el.desc)]}))
		else:
			var lose: Array = story.LOSE_LINES
			pages.append(_line(lose[int(save.tries) % lose.size()]))
			save.tries = int(save.tries) + 1
		GameData.write_save(save)
		Trophies.check_story()
		GameData.story_result = ""
		if n >= fights.size():
			for l in story.ENDING: pages.append(_line(l))
			pages.append({"kind": "title", "title": "FIN", "sub": "Merci d’avoir joué à Coup de Grâce", "end": true})
			return
		if save.tries > 0:
			pages.append({"kind":"preview","opp":fights[n].opp})
			pages.append({"kind": "fight", "opp": fights[n].opp})
			return
	if n == 0 and int(save.tries) == 0 and GameData.story_result == "":
		pages.append({"kind": "title", "title": "LES LUMIÈRES DU PHARE", "sub": "Prologue"})
		for l in story.PROLOGUE: pages.append(_line(l))
	var opp: String = fights[n].opp
	var circ := _circuit_of(opp)
	var first := false
	for c in GameData.circuits():
		if String(c.id) == circ: first = (c.opponents as Array)[0] == opp
	if first and story.CHAPTERS.has(circ):
		var ch: Dictionary = story.CHAPTERS[circ]
		pages.append({"kind": "title", "title": ch.title, "sub": ch.subtitle})
		for l in ch.lines: pages.append(_line(l))
	for l in fights[n].before: pages.append(_line(l))
	pages.append({"kind":"preview","opp":opp})
	pages.append({"kind": "fight", "opp": opp})


func _line(l: Dictionary) -> Dictionary:
	return {"kind": "line", "who": l.who, "mood": l.mood, "text": l.text}


func _circuit_of(opp: String) -> String:
	for c in GameData.circuits():
		if (c.opponents as Array).has(opp): return String(c.id)
	return ""


## Starts the current page.
func _enter() -> void:
	shown = 0.0
	page_t = 0.0
	if idx >= pages.size():
		get_tree().change_scene_to_file("res://scenes/title.tscn")
		return
	var p: Dictionary = pages[idx]
	match p.kind:
		"fight":
			GameData.next_opp = p.opp
			GameData.story_fight = true
			get_tree().change_scene_to_file("res://scenes/fight.tscn")
		"line":
			var side := "left" if p.who == "nino" else "right"
			if side == "left":
				if p.who != left_who or _left_look.is_empty(): _left_look = Portrait.look_of(p.who)
				left_who = p.who
			else:
				if p.who != right_who or _right_look.is_empty(): _right_look = Portrait.look_of(p.who)
				right_who = p.who
			_mood[side] = p.mood
			# the opponent of the coming fight stands on the right from the start
			if right_who == "":
				for q in pages:
					if q.kind == "line" and q.who != "nino": right_who = q.who; _right_look = Portrait.look_of(right_who); break
			_left.key = null; _right.key = null
			_left.want(left_who + _mood.left)
			_right.want(right_who + _mood.right)


func _advance() -> void:
	if idx >= pages.size(): return
	var p: Dictionary = pages[idx]
	if p.kind == "line" and shown < String(p.text).length():
		shown = String(p.text).length()
		return
	if p.kind == "title" and page_t < 0.4: return
	idx += 1
	Sound.play("page", -10.0)
	_enter()


func _skip() -> void:
	for i in range(idx,pages.size()):
		if pages[i].kind == "preview" or pages[i].get("end",false):
			idx = i; _enter(); return

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/title.tscn"); return
		if e.physical_keycode == KEY_S: _skip(); return
		if e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_X, KEY_C]: _advance()
	elif e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_START:
			get_tree().change_scene_to_file("res://scenes/title.tscn"); return
		if e.button_index == JOY_BUTTON_Y: _skip(); return
		if e.button_index in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_B]: _advance()
	elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		if Rect2(1490,24,370,76).has_point(e.position): _skip()
		else: _advance()


func _process(dt: float) -> void:
	time += dt
	page_t += dt
	if idx < pages.size() and pages[idx].kind == "line":
		var before := int(shown)
		shown = minf(shown + dt * CPS, String(pages[idx].text).length())
		if int(shown) / 3 != before / 3: Sound.play("type", -14.0, 1.0, 0.15)
	# the speaker is lit, the other one waits in the shade
	var speaking := ""
	if idx < pages.size() and pages[idx].kind == "line":
		speaking = "left" if pages[idx].who == "nino" else "right"
	var tl: bool = pages.size() > idx and pages[idx].kind == "line"
	_left.visible = tl and left_who != ""
	_right.visible = tl and right_who != ""
	_left.modulate = Color(1, 1, 1) if speaking == "left" else Color(0.45, 0.42, 0.5)
	_right.modulate = Color(1, 1, 1) if speaking == "right" else Color(0.45, 0.42, 0.5)
	var bob := sin(time * 2.2) * 4.0
	_left.position.y = 690 + (bob if speaking == "left" else 0.0)
	_right.position.y = 690 + (bob if speaking == "right" else 0.0)
	if "--shot" in OS.get_cmdline_user_args():
		var a := OS.get_cmdline_user_args()
		var at := int(a[a.find("--shot") + 2]) if a.size() > a.find("--shot") + 2 else 0
		if idx < at and time > 0.2 * (idx + 1): idx += 1; _enter()
		if idx >= at and time > 0.2 * (at + 1) + 1.5:
			get_viewport().get_texture().get_image().save_png(String(a[a.find("--shot") + 1]))
			get_tree().quit()
	queue_redraw()
	_back.queue_redraw()


func _bg(ci: CanvasItem) -> void:
	ModernUI.cover(ci,ART,Rect2(0,0,1920,1080))
	ci.draw_rect(Rect2(0,0,1920,1080),Color(0.02,0.06,0.11,0.79))
	ModernUI.bg(ci,Color(0.02,0.05,0.08,0.12),Color(0.02,0.05,0.08,0.65))
	for q in pages:
		if q.kind == "fight":
			for c in GameData.circuits():
				if c.id == _circuit_of(q.opp): _accent = Color(c.color)
			break

func _draw() -> void:
	if idx >= pages.size(): return
	var p: Dictionary = pages[idx]
	var n: int = save.story
	var total: int = (story.FIGHTS as Array).size()
	ModernUI.text(self,"CAMPAGNE  /  LE PHARE",Rect2(60,25,760,65),42,ModernUI.GOLD)
	ModernUI.text(self,"%d / %d adversaires vaincus" % [n,total],Rect2(60,96,760,40),25,ModernUI.MUTED,HORIZONTAL_ALIGNMENT_LEFT,false)
	ModernUI.panel(self,Rect2(60,144,700,7),Color("#314353"),Color.TRANSPARENT,3)
	if n > 0: ModernUI.panel(self,Rect2(60,144,700.0*n/maxi(total,1),7),ModernUI.BLUE,Color.TRANSPARENT,3)
	if p.kind != "preview":
		ModernUI.panel(self,Rect2(1490,24,370,76),Color("#192b3a"),Color("#486172"),14)
		ModernUI.text(self,"Y  PASSER LES DIALOGUES",Rect2(1510,24,330,76),28,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	if p.kind == "title":
		ModernUI.panel(self,Rect2(118,285,1684,480),Color(0.04,0.09,0.15,0.91),Color("#375466"),22)
		draw_rect(Rect2(170,340,120,7),ModernUI.GOLD)
		ModernUI.text(self,String(p.sub).to_upper(),Rect2(170,365,1580,72),46,ModernUI.MUTED)
		ModernUI.text(self,String(p.title),Rect2(170,444,1580,150),120,Color.WHITE)
		ModernUI.panel(self,Rect2(170,630,360,82),ModernUI.GOLD,Color.TRANSPARENT,12)
		ModernUI.text(self,"A  CONTINUER",Rect2(170,630,360,82),37,ModernUI.INK,HORIZONTAL_ALIGNMENT_CENTER)
		return
	if p.kind == "preview":
		var d := GameData.opponent(p.opp)
		ModernUI.panel(self,Rect2(70,200,826,744),Color(0.05,0.10,0.17,0.95),Color("#405766"),22)
		ModernUI.text(self,"PROCHAIN COMBAT",Rect2(106,235,754,58),45,ModernUI.GOLD)
		ModernUI.text(self,String(d.nickname).to_upper(),Rect2(106,300,754,107),91,Color.WHITE)
		ModernUI.text(self,String(d.name),Rect2(106,418,754,51),37,ModernUI.MUTED,HORIZONTAL_ALIGNMENT_LEFT,false)
		ModernUI.text(self,"%s    •    %s" % [d.origin,d.record],Rect2(106,480,754,46),29,ModernUI.MUTED,HORIZONTAL_ALIGNMENT_LEFT,false)
		draw_line(Vector2(106,554),Vector2(860,554),Color("#405766"),2,true)
		ModernUI.text(self,"CONSEIL DU COACH",Rect2(106,572,754,44),33,ModernUI.BLUE)
		var lines := _wrap(String(d.weaknessText),31,738)
		for j in mini(lines.size(),5): ModernUI.text(self,lines[j],Rect2(106,625+j*41,738,42),31,Color.WHITE,HORIZONTAL_ALIGNMENT_LEFT,false)
		ModernUI.panel(self,Rect2(106,846,754,77),ModernUI.GOLD,Color.TRANSPARENT,12)
		ModernUI.text(self,"A  MONTER SUR LE RING",Rect2(106,846,754,77),40,ModernUI.INK,HORIZONTAL_ALIGNMENT_CENTER)
		ArcadeSprite.draw_portrait(self,String(p.opp),Vector2(1410,586),850.0)
		return
	if p.kind != "line": return
	var speaker := Portrait.name_of(String(p.who))
	ModernUI.panel(self,Rect2(72,755,1776,269),Color(0.04,0.09,0.15,0.97),Color("#455e70"),22)
	draw_rect(Rect2(103,785,8,66),ModernUI.BLUE if p.who == "nino" else ModernUI.GOLD)
	ModernUI.text(self,speaker.to_upper(),Rect2(128,778,1500,72),51,ModernUI.BLUE if p.who == "nino" else ModernUI.GOLD)
	var full := String(p.text)
	var consumed := 0
	var lines := _wrap(full,38,1609)
	for i in lines.size():
		var count := clampi(int(shown)-consumed,0,String(lines[i]).length())
		ModernUI.text(self,String(lines[i]).substr(0,count),Rect2(120,858+i*47,1609,47),38,Color.WHITE,HORIZONTAL_ALIGNMENT_LEFT,false)
		consumed += String(lines[i]).length()+1
	if shown >= full.length():
		ModernUI.text(self,"A  SUITE",Rect2(1620,971,190,37),27,ModernUI.GOLD,HORIZONTAL_ALIGNMENT_RIGHT)

func _wrap(s: String, size_px: int, width: float) -> Array:
	var out: Array = []
	var cur := ""
	for word in s.split(" "):
		var t := word if cur == "" else cur+" "+word
		if _font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x > width and cur != "":
			out.append(cur); cur = word
		else: cur = t
	if cur != "": out.append(cur)
	return out
