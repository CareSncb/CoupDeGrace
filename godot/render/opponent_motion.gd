class_name OpponentMotion
extends RefCounted
## Character poses are discrete original drawings, but their pivots move through
## continuous anticipation, contact and recovery curves at simulation rate.
## The family shapes the motion instead of replaying one generic body bounce.
static func sample(state: String, frame: int, duration: int, hand: String, time: float, family: String, weight: float) -> Dictionary:
	var u := clampf(float(frame)/maxf(1.0,duration),0,1)
	var s := -1.0 if hand=="R" else 1.0
	var idle := sin(time*4.2)
	var w := clampf(weight,0.65,1.5)
	var out := {"shift":Vector2(idle*4.0,-absf(idle)*3.0),"turn":idle*.008,"stretch":Vector2(1.0+idle*.005,1.0-idle*.008)}
	var wind := Vector2(s*18,5)
	var strike := Vector2(-s*24,7)
	var wind_turn := s*.055
	var strike_turn := -s*.07
	match family:
		"hook":
			wind=Vector2(s*38,4);strike=Vector2(-s*45,7);wind_turn=s*.13;strike_turn=-s*.12
		"uppercut":
			wind=Vector2(s*19,35);strike=Vector2(-s*20,-34);wind_turn=s*.07;strike_turn=-s*.05
		"body":
			wind=Vector2(s*23,22);strike=Vector2(-s*32,28);wind_turn=s*.07;strike_turn=-s*.08
		"charge","dive":
			wind=Vector2(s*6,28);strike=Vector2(-s*8,-23 if family=="dive" else 39);wind_turn=s*.045;strike_turn=-s*.06
		"overhead":
			wind=Vector2(s*6,-20);strike=Vector2(-s*16,24);wind_turn=s*.035;strike_turn=-s*.085
		"kick","highkick":
			wind=Vector2(s*26,15);strike=Vector2(s*12,-15);wind_turn=s*.075;strike_turn=s*.105
		"grab":
			wind=Vector2(0,20);strike=Vector2(0,38);wind_turn=0;strike_turn=0
		"throw":
			wind=Vector2(s*23,-12);strike=Vector2(-s*10,8);wind_turn=s*.10;strike_turn=-s*.09
	match state:
		"telegraph","feint":
			var k := smoothstep(0.0,0.76,u)
			var release := smoothstep(0.78,1.0,u)*.26
			out.shift=wind*(k-release)/sqrt(w)
			out.turn=wind_turn*(k-release)
			out.stretch=Vector2(1.0+0.012*k,1.0-0.022*k)
		"active":
			var k := 1.0-smoothstep(0.18,1.0,u)*.44
			out.shift=strike*k/sqrt(w)
			out.turn=strike_turn*k
			out.stretch=Vector2.ONE*lerpf(1.0,1.035,k)
		"recover":
			var k := 1.0-smoothstep(0.0,0.83,u)
			out.shift=strike*.56*k+Vector2(0,7*sin(u*PI))
			out.turn=strike_turn*.56*k
			out.stretch=Vector2.ONE*lerpf(1.0,1.018,k)
		"hit":
			var k := 1.0-smoothstep(0.0,1.0,u)
			out.shift=Vector2(s*22*k,4*k)
			out.turn=s*.09*k
			out.stretch=Vector2(1.0+0.035*k,1.0-0.035*k)
		"stunned":
			out.shift=Vector2(sin(time*11)*11,9+sin(time*7)*4)
			out.turn=sin(time*9)*0.065
			out.stretch=Vector2(1.02,0.97)
		"taunt","victory":
			out.shift=Vector2(sin(time*4.8)*6,-absf(sin(time*4.8))*9)
			out.turn=sin(time*4.8)*.025
		"down","ko","getup":
			out.shift=Vector2.ZERO;out.turn=0.0;out.stretch=Vector2.ONE
	return out
