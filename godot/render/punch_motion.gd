class_name PunchMotion
extends RefCounted
## Rendering envelope from exact combat frames, including individual super blows.
## Contact = 1 on the simulation's first active frame, no additional hit or gameplay change.
static func sample(p: Player, t: Dictionary) -> Dictionary:
	if p.state not in ["punch","super"] or p.punch == null: return {}
	var start := int(t.punch.startup)
	var active := int(t.punch.active)
	var local := p.f
	var hand: String = p.punch.hand
	var high: bool = p.punch.high
	var blow := 0
	if p.state == "super":
		var lv: Dictionary = t.super.levels[p.punch.level-1]
		start = p.super_startup(lv)
		active = int(t.super.active)
		var spacing := p.super_spacing(lv)
		if p.f >= start:
			blow = mini(int(lv.hits)-1, int((p.f-start)/maxi(1,spacing)))
			local = p.f-blow*spacing
			if blow < int(lv.hits)-1 and local >= start+spacing-maxi(2,mini(start,spacing-active)):
				blow += 1
				local = p.f-blow*spacing
		hand = "R" if blow%2==0 else "L"
	var reach := 0.0
	if local < start:
		reach = smoothstep(0.30,1.0,float(local)/maxf(1.0,start))
	elif local < start+active:
		reach = 1.0-0.12*float(local-start)/maxf(1,active)
	else:
		reach = 0.88*(1.0-smoothstep(0.0,1.0,float(local-start-active)/6.0))
	return {"hand":hand,"high":high,"reach":clampf(reach,0.0,1.0),"blow":blow}
