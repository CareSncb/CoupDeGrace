class_name OpponentMotion
extends RefCounted
## Per-fighter animation direction, separate from the 60 Hz combat rules.
## Every profile came from the actual guard/wind/impact/follow/recovery render audit.
const CAST_FILE := "res://data/cast_animation.json"
static var _cast: Dictionary = {}
static func profile(id: String) -> Dictionary:
	if _cast.is_empty(): _cast=GameData.load_json(CAST_FILE)
	return _cast.get(id,{})

static func sample(state: String, frame: int, duration: int, hand: String, time: float, family: String, weight: float, id := "", move_id := "") -> Dictionary:
	var p:=profile(id)
	var signature:bool = not p.is_empty() and (move_id==p.get("signature","-") or (move_id.is_empty() and family==p.get("family","-")))
	var mode:String = p.get("mode","") if signature else ""
	var u := clampf(float(frame)/maxf(1.0,duration-1),0,1)
	var s := -1.0 if hand=="R" else 1.0
	var tempo := float(p.get("tempo",4.2))
	var idle := sin(time*tempo)
	var w := clampf(weight,0.65,1.5)
	var out := {"shift":Vector2(idle*4.8,-absf(idle)*3.2),"turn":idle*.009,"stretch":Vector2(1.0+idle*.005,1.0-idle*.008),"lift":0.0,"slide":0.0}
	var wind := Vector2(s*18,5)
	var strike := Vector2(-s*24,7)
	var follow := Vector2(-s*13,5)
	var wind_turn := s*.055
	var strike_turn := -s*.07
	var follow_turn := -s*.035
	match family:
		"hook":
			wind=Vector2(s*34,7);strike=Vector2(-s*36,9);follow=Vector2(-s*23,-3);wind_turn=s*.13;strike_turn=-s*.12;follow_turn=-s*.05
		"uppercut":
			wind=Vector2(s*17,32);strike=Vector2(-s*19,-26);follow=Vector2(-s*7,-18);wind_turn=s*.065;strike_turn=-s*.055;follow_turn=-s*.045
		"body":
			wind=Vector2(s*20,24);strike=Vector2(-s*29,23);follow=Vector2(-s*14,9);wind_turn=s*.07;strike_turn=-s*.08
		"charge","dive":
			wind=Vector2(s*7,24);strike=Vector2(-s*9,-19 if family=="dive" else 27);follow=Vector2(-s*14,14 if family=="charge" else 12);wind_turn=s*.045;strike_turn=-s*.06
		"overhead":
			wind=Vector2(s*6,-15);strike=Vector2(-s*15,23);follow=Vector2(-s*8,17);wind_turn=s*.035;strike_turn=-s*.075
		"kick","highkick":
			wind=Vector2(s*25,12);strike=Vector2(s*10,-12);follow=Vector2(-s*16,9);wind_turn=s*.075;strike_turn=s*.105
		"grab":
			wind=Vector2(0,14);strike=Vector2(0,29);follow=Vector2(0,18);wind_turn=0;strike_turn=0
		"throw":
			wind=Vector2(s*23,-12);strike=Vector2(-s*10,8);follow=Vector2(-s*17,4);wind_turn=s*.10;strike_turn=-s*.09
	if signature:
		wind*=float(p.get("wind",1))
		strike*=float(p.get("impact",1))
		follow*=float(p.get("follow",1))
		# Distinct movement phrases, authored for the actual poses and costumes.
		match mode:
			"tempo":wind.x*=1.33;follow=Vector2(-s*31,-2);follow_turn=-s*.065
			"low":wind.y+=16;strike.y+=13;follow.y+=13
			"dance","whirl":wind_turn*=1.48;strike_turn*=1.40;follow.x-=s*18;follow_turn=-s*.065
			"spring","bounce","snap":wind.y+=12;strike.y-=12;follow.y+=3;follow.x-=s*10
			"skate":wind.x+=s*30;strike.x-=s*33;follow.x-=s*25
			"stomp":wind.y+=10;strike.y+=4;follow.y+=15
			"glide","hover","shadow","swoop":wind.x+=s*18;strike.x-=s*19;follow.x-=s*14
			"freeze","calculate","rigid":wind_turn*=.55;follow_turn*=.56;strike.x*=.8
			"rush","bull","bulldoze","lion","tank":wind.y+=11;strike.y+=20;follow.y+=9
			"heavy","anchor","stamp","avalanche","slam","sweep":wind.y-=13;strike.y+=17;follow.y+=17
			"roll","squeeze","grab":wind.y+=11;strike.y+=12;follow.y+=7
			"piston":wind.x=0;strike.x=0;follow.x=0;strike_turn=0;follow_turn=0
			"orbit","dive":wind.y+=16;strike.y-=22;follow.y+=28
			"pulse","charge","bolt","flare":wind.y+=14;strike.y-=14;follow.y-=9
			"beat":wind.y-=12;strike.y+=22;follow.y+=15
			"flutter","mirror","fence":wind*=.72;strike.x*=1.20;follow.x*=.76
			"crystal":wind.y+=18;strike.y-=12;follow.y-=12
			"crown","spotlight","heritage":wind.y-=12;strike_turn*=1.25;follow.x-=s*15
	var airborne:=float(p.get("lift",0)) if signature else 0.0
	var final := strike+follow
	match state:
		"telegraph","feint":
			var k := smoothstep(.03,.65,u)
			var release:=smoothstep(.82,1.0,u)*.34
			var pulse:=0.0
			match mode:
				"tempo","beat","calculate":pulse=sin(k*TAU*(2.0 if mode=="tempo" else 1.0))*4.8
				"charge","pulse","bolt","flare":pulse=sin(u*TAU*3.0)*3.5*k
				"flutter","spring","bounce":pulse=sin(u*TAU*2.0)*5.0*k
				"hover","orbit","swoop":pulse=sin(u*PI)*-9.0
			out.shift=wind.lerp(strike,release)*k/sqrt(w)+Vector2(0,pulse)
			out.turn=lerpf(wind_turn,strike_turn,release)*k
			out.stretch=Vector2(1.0+.016*k,1.0-.032*k)
			out.lift=airborne*smoothstep(.70,1.0,u)*.45
		"active":
			# Contact is always the first actual active frame, then a short follow-through.
			var k:=smoothstep(0.0,1.0,u)
			out.shift=strike.lerp(final,k)/sqrt(w)
			out.turn=lerpf(strike_turn,strike_turn+follow_turn,k)
			out.stretch=Vector2(1.0+.040*(1.0-k*.6),1.0+.018*sin(u*PI)-.015*k)
			out.lift=airborne*(.70+.30*sin(u*PI))
			out.slide=-s*(14.0+10.0*k) if mode=="skate" else 0.0
		"recover":
			var k:=1.0-smoothstep(0.0,.62,u)
			out.shift=final*k/sqrt(w)+Vector2(0,12.0*sin(u*PI))
			out.turn=(strike_turn+follow_turn)*k
			out.stretch=Vector2(1.0+.016*k,1.0-.025*sin(u*PI))
			out.lift=airborne*.70*(1.0-smoothstep(0.0,.28,u))
			out.slide=-s*24.0*k if mode=="skate" else 0.0
		"hit":
			var k:=1.0-smoothstep(0.0,1.0,u)
			out.shift=Vector2(s*28*k,5*k)
			out.turn=s*.11*k
			out.stretch=Vector2(1.0+.025*k,1.0-.030*k)
		"stunned":
			out.shift=Vector2(sin(time*10)*10,9+sin(time*7)*4)
			out.turn=sin(time*8)*.055
			out.stretch=Vector2(1.02,.97)
		"taunt","victory":
			out.shift=Vector2(sin(time*tempo)*7,-absf(sin(time*tempo))*10)
			out.turn=sin(time*tempo)*.025
		"down","ko","getup":
			out.shift=Vector2.ZERO;out.turn=0.0;out.stretch=Vector2.ONE
	if p.get("material","")=="ghost" and state not in ["down","ko","getup"]:
		out.lift=float(out.lift)+14.0+sin(time*2.6)*6.0
	# Lift both body and foot-contact plane together only for deliberate airborne moves.
	out.shift.y-=float(out.lift)
	return out
