class_name PunchMotion
extends RefCounted
## Presentation of a punch tracks the same first-active-frame instant as Player.tick.
## Style and trajectories are cosmetic: damage, guard, invulnerability and timing
## are not changed, even for the two-fisted animation.
static func style_for(id: String, blow: int, hits: int) -> String:
	match id:
		"tornade","toupie","boomerang":return "hook"
		"marteau","meteore":return "hammer"
		"volcan":return "uppercut"
		"phare":return "double"
		"comete":return "uppercut" if blow==hits-1 else "hook"
		"eternelle":return "uppercut" if blow==hits-1 else ("hook" if blow%2==1 else "jab")
		"grace":return "uppercut" if blow==hits-1 else ("hook" if blow==1 else "jab")
		"tonnerre","eclair":return "zigzag"
		"blizzard":return "ice"
	return "jab"

static func fx_for(id: String, element: String) -> String:
	if id=="blizzard":return "glace"
	if id in ["tonnerre","eclair"]:return "foudre"
	if id in ["volcan","comete","meteore"]:return "feu"
	if id in ["phare","eternelle"]:return "lumiere"
	return element

static func sample(p: Player,t: Dictionary) -> Dictionary:
	if p.state=="recoil" and p.punch!=null:
		return {"hand":p.punch.hand,"high":p.punch.high,"reach":1.0-smoothstep(0.0,1.0,float(p.f)/maxf(1,p.dur*.65)),"blow":0,"style":"jab" if p.punch.high else "body","super":false,"dual":false,"charge":0.0,"rel":p.f}
	if p.state not in ["punch","super"] or p.punch == null:return {}
	var start := int(t.punch.startup)
	var active := int(t.punch.active)
	var impact_frame := start
	var hand: String = p.punch.hand
	var high: bool = p.punch.high
	var blow := 0
	var hits := 1
	var spacing := 0
	var special := p.state=="super"
	var id := ""
	if special:
		var lv: Dictionary = t.super.levels[p.punch.level-1]
		id = String(lv.id)
		hits = int(lv.hits)
		start = p.super_startup(lv)
		active = int(t.super.active)
		spacing = maxi(1,p.super_spacing(lv))
		var k := p.f-start
		if k>=0:
			blow = mini(hits-1,int(k/spacing))
			var rem := k-blow*spacing
			# The first active frame belongs to the current blow. A short gap winds
			# up the next hand without ever skipping any logic contact.
			if blow<hits-1 and rem>=maxi(1,ceili(spacing*0.57)):blow+=1
		impact_frame = start+blow*spacing
		hand="R" if blow%2==0 else "L"
	var rel := p.f-impact_frame
	var wind := start if blow==0 else maxi(1,spacing-ceili(spacing*0.57))
	var recovery := 7 if not special else (maxi(active,ceili(spacing*0.57)) if blow<hits-1 else 13)
	var reach := 0.0
	var charge := 0.0
	if rel<0:
		charge = clampf(1.0+float(rel)/maxf(1,wind),0,1)
		reach = smoothstep(0.43 if special else 0.12,1.0,charge)
	elif rel==0:
		reach=1.0;charge=1.0
	elif rel<=active-1:
		reach=1.0-0.08*rel/maxf(1,active);charge=1.0
	else:
		reach=0.92*(1.0-smoothstep(0.0,1.0,float(rel-active+1)/maxf(1,recovery-active+1)))
	var style := style_for(id,blow,hits) if special else ("jab" if high else "body")
	return {"hand":hand,"high":high,"reach":clampf(reach,0,1),"blow":blow,"hits":hits,"style":style,
		"super":special,"id":id,"dual":special and style in ["hammer","double"],"charge":charge,
		"rel":rel,"last":blow==hits-1,"fx":fx_for(id,p.element)}

## The curve's endpoints are the rest and the true contact point. At full reach
## it always goes through that point, including a hook or rising uppercut.
static func path(rest: Vector2,contact: Vector2,reach: float,style: String,side: float) -> Vector2:
	var k := clampf(reach,0,1)
	var arc := sin(k*PI)
	var offset := Vector2.ZERO
	match style:
		"hook":offset=Vector2(side*190,-15)*arc
		"uppercut":offset=Vector2(side*50,160)*arc
		"hammer":offset=Vector2(side*29,-175)*arc
		"double":offset=Vector2(side*36,30)*arc
		"zigzag":offset=Vector2(-side*75,-45)*arc
		"ice":offset=Vector2(side*34,25)*arc
		"body":offset=Vector2(side*45,32)*arc
	return rest.lerp(contact,k)+offset
