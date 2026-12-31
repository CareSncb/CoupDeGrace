class_name OpponentMotion
extends RefCounted
## Smooth local presentation offsets; state transitions remain on the 60 Hz simulation.
static func sample(state: String, frame: int, duration: int, hand: String, time: float, family: String, weight: float) -> Dictionary:
	var u := clampf(float(frame)/maxf(1.0,duration),0,1)
	var s := -1.0 if hand=="R" else 1.0
	var idle := sin(time*4.2)
	var w := clampf(weight,0.65,1.5)
	var out := {"shift":Vector2(idle*3.5,-absf(idle)*3.0),"turn":idle*.008,"stretch":Vector2(1.0+idle*.005,1.0-idle*.008)}
	match state:
		"telegraph","feint":
			var k := smoothstep(0.0,0.72,u)
			var dip := 14.0 if family in ["uppercut","body","charge","kick"] else 5.0
			out.shift=Vector2(s*15.0*k, dip*k)
			out.turn=s*0.055*k
			out.stretch=Vector2(1.0+0.03*k,1.0-0.045*k)
		"active":
			var k := 1.0-smoothstep(0.25,1.0,u)
			var lift := -24.0 if family in ["uppercut","overhead","dive"] else 6.0
			out.shift=Vector2(-s*26.0*k,lift*k)
			out.turn=-s*0.09*k
			out.stretch=Vector2(1.0+0.06*k/w,1.0+0.04*k)
		"recover":
			var k := 1.0-smoothstep(0.0,1.0,u)
			out.shift=Vector2(-s*18*k,8*sin(u*PI))
			out.turn=-s*.05*k
			out.stretch=Vector2(1.0+0.035*k,1.0-0.04*k)
		"hit":
			var k := 1.0-smoothstep(0.0,1.0,u)
			out.shift=Vector2(s*22*k,4*k)
			out.turn=s*.09*k
			out.stretch=Vector2(1.0+0.06*k,1.0-0.06*k)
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
