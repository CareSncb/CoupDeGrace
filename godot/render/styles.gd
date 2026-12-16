class_name Styles
extends RefCounted
## Body language of each boxer, read by the animator: what makes them recognisable before they
## even throw a punch. Render-only data: it never changes the fight.
##   guard   classic | peek | wide | low | high   shape of the high guard (the low guard stays
##           the same for everyone, so where the guard is stays readable)
##   sway, swayRate     weight shift amount and speed
##   bounce, bounceRate footwork bounce height and speed
##   jitter             nervous twitches (head and gloves)
##   lean, crouch       resting posture
##   mood               face at rest
##   jaw                square | round | long
##   nose               button | hook | broad | sharp (default: plain)
##   beat               sways on the beat of the guard swap (the Métronome)

const TABLE := {
	"metronome": {"nose": "sharp", "guard": "classic", "sway": 0.5, "swayRate": 0.4, "beat": true, "mood": "confident", "jaw": "square"},
	"brioche": {"nose": "button", "guard": "wide", "sway": 1.3, "swayRate": 0.3, "crouch": 6.0, "mood": "jolly", "jaw": "round"},
	"ixchel": {"nose": "sharp", "guard": "high", "sway": 0.9, "swayRate": 0.9, "bounce": 6.0, "bounceRate": 2.4, "mood": "taunt", "jaw": "round"},
	"pia": {"nose": "button", "guard": "high", "sway": 0.6, "swayRate": 0.6, "bounce": 4.0, "bounceRate": 2.0, "mood": "focus", "jaw": "round"},
	"constance": {"nose": "sharp", "guard": "classic", "sway": 0.3, "swayRate": 0.35, "lean": -0.03, "mood": "smug", "jaw": "long"},
	"mirela": {"guard": "high", "sway": 1.0, "swayRate": 0.7, "mood": "focus", "jaw": "round"},
	"toro": {"nose": "broad", "guard": "low", "sway": 0.6, "swayRate": 0.5, "crouch": 16.0, "lean": 0.05, "bounce": 2.0, "bounceRate": 1.0, "mood": "angry", "jaw": "square"},
	"volt": {"nose": "hook", "guard": "high", "sway": 0.5, "swayRate": 1.1, "bounce": 3.0, "bounceRate": 3.4, "jitter": 1.0, "mood": "taunt", "jaw": "long"},
	"amaru": {"nose": "hook", "guard": "wide", "sway": 1.0, "swayRate": 0.45, "mood": "focus", "jaw": "long"},
	"kazimir": {"nose": "broad", "guard": "high", "sway": 0.15, "swayRate": 0.25, "mood": "focus", "jaw": "square"},
	"lulu": {"nose": "button", "guard": "low", "sway": 1.0, "swayRate": 1.3, "bounce": 8.0, "bounceRate": 2.6, "mood": "taunt", "jaw": "round"},
	"notaire": {"nose": "hook", "guard": "classic", "sway": 0.3, "swayRate": 0.3, "lean": -0.04, "mood": "smug", "jaw": "long"},
	"hana": {"nose": "button", "guard": "peek", "sway": 0.7, "swayRate": 1.4, "bounce": 7.0, "bounceRate": 3.0, "mood": "focus", "jaw": "round"},
	"titan": {"nose": "broad", "guard": "wide", "sway": 0.4, "swayRate": 0.25, "crouch": 4.0, "mood": "confident", "jaw": "square"},
	"vesper": {"nose": "sharp", "guard": "low", "sway": 0.9, "swayRate": 0.35, "lean": 0.03, "mood": "smug", "jaw": "long"},
	"imperia": {"nose": "hook", "guard": "classic", "sway": 0.2, "swayRate": 0.3, "lean": -0.05, "mood": "smug", "jaw": "long"},
	"sasha": {"nose": "sharp", "guard": "low", "sway": 1.1, "swayRate": 1.2, "bounce": 7.0, "bounceRate": 2.6, "mood": "smug", "jaw": "long"},
	"gus": {"nose": "broad", "guard": "high", "sway": 0.5, "swayRate": 0.5, "crouch": 14.0, "lean": 0.06, "mood": "angry", "jaw": "square"},
	"bjorn": {"nose": "broad", "guard": "wide", "sway": 0.3, "swayRate": 0.2, "crouch": 4.0, "mood": "focus", "jaw": "square"},
	"ada": {"nose": "button", "guard": "peek", "sway": 0.4, "swayRate": 0.8, "bounce": 3.0, "bounceRate": 2.0, "mood": "focus", "jaw": "round"},
	"rafael": {"nose": "sharp", "guard": "high", "sway": 0.8, "swayRate": 1.3, "bounce": 6.0, "bounceRate": 2.8, "mood": "confident", "jaw": "long"},
	"tess": {"nose": "button", "guard": "classic", "sway": 0.6, "swayRate": 0.35, "crouch": 6.0, "mood": "jolly", "jaw": "round"},
	"kiki": {"nose": "button", "guard": "high", "sway": 0.6, "swayRate": 1.0, "bounce": 16.0, "bounceRate": 3.2, "mood": "jolly", "jaw": "round"},
	"zaza": {"nose": "button", "guard": "peek", "sway": 1.6, "swayRate": 0.9, "bounce": 3.0, "bounceRate": 2.0, "jitter": 0.3, "mood": "taunt", "jaw": "round"},
	"gaspard": {"nose": "broad", "guard": "wide", "sway": 1.0, "swayRate": 0.35, "crouch": 8.0, "mood": "confident", "jaw": "square"},
	"rex": {"nose": "broad", "guard": "wide", "sway": 0.9, "swayRate": 0.6, "bounce": 4.0, "bounceRate": 1.6, "mood": "shout", "jaw": "square"},
	"kiro": {"nose": "sharp", "guard": "peek", "sway": 0.7, "swayRate": 1.5, "bounce": 5.0, "bounceRate": 3.0, "jitter": 0.6, "mood": "taunt", "jaw": "long"},
	"pouet": {"nose": "button", "guard": "wide", "sway": 1.2, "swayRate": 0.8, "bounce": 6.0, "bounceRate": 2.2, "mood": "jolly", "jaw": "round"},
	"abraca": {"nose": "hook", "guard": "classic", "sway": 0.7, "swayRate": 0.5, "mood": "smug", "jaw": "long"},
	"mime": {"nose": "button", "guard": "peek", "sway": 1.0, "swayRate": 0.7, "jitter": 0.2, "mood": "focus", "jaw": "long"},
	"taco": {"nose": "broad", "guard": "wide", "sway": 0.8, "swayRate": 0.5, "crouch": 6.0, "mood": "jolly", "jaw": "round"},
	"boo": {"nose": "button", "guard": "low", "sway": 1.4, "swayRate": 0.5, "bounce": 8.0, "bounceRate": 1.2, "mood": "taunt", "jaw": "round"},
	"momie": {"nose": "sharp", "guard": "high", "sway": 0.5, "swayRate": 0.3, "crouch": 6.0, "mood": "angry", "jaw": "long"},
	"dracoule": {"nose": "hook", "guard": "low", "sway": 0.8, "swayRate": 0.35, "lean": -0.04, "mood": "smug", "jaw": "long"},
	"rouille": {"nose": "broad", "guard": "high", "sway": 0.3, "swayRate": 0.2, "crouch": 4.0, "jitter": 0.4, "mood": "focus", "jaw": "square"},
	"flambe": {"nose": "broad", "guard": "classic", "sway": 0.7, "swayRate": 0.6, "mood": "angry", "jaw": "round"},
	"bebe": {"nose": "button", "guard": "wide", "sway": 1.3, "swayRate": 0.4, "crouch": 8.0, "bounce": 4.0, "bounceRate": 1.4, "mood": "jolly", "jaw": "round"},
	"robot": {"nose": "button", "guard": "classic", "sway": 0.3, "swayRate": 0.6, "jitter": 0.5, "mood": "focus", "jaw": "square"},
	"pantoufle": {"nose": "hook", "guard": "high", "sway": 0.6, "swayRate": 0.4, "crouch": 8.0, "mood": "smug", "jaw": "round"},
	"capitaine": {"nose": "broad", "guard": "wide", "sway": 2.0, "swayRate": 0.45, "lean": 0.04, "mood": "jolly", "jaw": "round"},
	"scaphandre": {"nose": "broad", "guard": "wide", "sway": 0.4, "swayRate": 0.2, "crouch": 6.0, "mood": "focus", "jaw": "square"},
	"yeti": {"nose": "broad", "guard": "wide", "sway": 0.9, "swayRate": 0.35, "crouch": 10.0, "mood": "angry", "jaw": "square"},
	"cosmo": {"nose": "button", "guard": "peek", "sway": 1.0, "swayRate": 0.4, "bounce": 12.0, "bounceRate": 0.8, "mood": "confident", "jaw": "round"},
	"electron": {"nose": "hook", "guard": "low", "sway": 1.0, "swayRate": 1.4, "jitter": 1.2, "mood": "taunt", "jaw": "long"},
	"wub": {"nose": "sharp", "guard": "high", "sway": 0.8, "swayRate": 1.0, "bounce": 8.0, "bounceRate": 2.2, "beat": true, "mood": "taunt", "jaw": "long"},
	"bzzz": {"nose": "sharp", "guard": "peek", "sway": 0.9, "swayRate": 1.6, "bounce": 5.0, "bounceRate": 3.4, "jitter": 0.6, "mood": "smug", "jaw": "long"},
	"nounours": {"nose": "button", "guard": "wide", "sway": 1.2, "swayRate": 0.3, "crouch": 8.0, "mood": "jolly", "jaw": "round"},
	"arbitre": {"nose": "broad", "guard": "classic", "sway": 0.4, "swayRate": 0.4, "mood": "smug", "jaw": "square"},
	"sam": {"nose": "broad", "guard": "classic", "sway": 0.5, "swayRate": 0.45, "crouch": 6.0, "mood": "confident", "jaw": "square"},
}

## Glove offsets of each high-guard shape, for the opponent's view (gL on screen side +1).
const GUARDS := {
	"classic": {"gLx": 96.0, "gLy": -214.0, "gLz": 1.18, "gRx": -50.0, "gRy": -236.0},
	"peek": {"gLx": 36.0, "gLy": -252.0, "gRx": -36.0, "gRy": -252.0, "gLz": 1.08, "gRz": 1.08, "crouch": 10.0},
	"wide": {"gLx": 118.0, "gLy": -196.0, "gRx": -118.0, "gRy": -196.0},
	"low": {"gLx": 84.0, "gLy": -168.0, "gRx": -78.0, "gRy": -178.0},
	"high": {},
}


# Glove print, accent and gesture cadence are paired with the costume.
const SIGNATURES := {
	"abraca": {"gesture": "flourish", "rate": 4.8, "print": "stars", "ink": "#fffbc2"},
	"ada": {"gesture": "tick", "rate": 7.2, "print": "bolt", "ink": "#8df4ff"},
	"amaru": {"gesture": "roar", "rate": 4.2, "print": "stripes", "ink": "#ffe186"},
	"arbitre": {"gesture": "count", "rate": 5.2, "print": "stripes", "ink": "#ffffff"},
	"bebe": {"gesture": "bounce", "rate": 6.3, "print": "dots", "ink": "#fff3af"},
	"bjorn": {"gesture": "flex", "rate": 3.2, "print": "stars", "ink": "#dbffff"},
	"boo": {"gesture": "peek", "rate": 4.4, "print": "dots", "ink": "#99fded"},
	"brioche": {"gesture": "belly", "rate": 4.9, "print": "dots", "ink": "#ffe5aa"},
	"bzzz": {"gesture": "buzz", "rate": 11.4, "print": "stripes", "ink": "#ffd740"},
	"capitaine": {"gesture": "salute", "rate": 4.5, "print": "stripes", "ink": "#f2fcff"},
	"constance": {"gesture": "bow", "rate": 3.8, "print": "stars", "ink": "#ffe09b"},
	"cosmo": {"gesture": "float", "rate": 3.1, "print": "stars", "ink": "#abfaff"},
	"dracoule": {"gesture": "cloak", "rate": 3.7, "print": "stripes", "ink": "#ff5454"},
	"electron": {"gesture": "buzz", "rate": 9.7, "print": "bolt", "ink": "#f7ff63"},
	"flambe": {"gesture": "toss", "rate": 6.7, "print": "flames", "ink": "#ffd32c"},
	"gaspard": {"gesture": "stomp", "rate": 4.7, "print": "leopard", "ink": "#ffca83"},
	"gus": {"gesture": "tick", "rate": 4.1, "print": "stripes", "ink": "#ffe89e"},
	"hana": {"gesture": "bow", "rate": 5.1, "print": "stars", "ink": "#ffbdd8"},
	"imperia": {"gesture": "salute", "rate": 3.3, "print": "stars", "ink": "#ffd032"},
	"ixchel": {"gesture": "flourish", "rate": 7.1, "print": "bolt", "ink": "#ffed4d"},
	"kazimir": {"gesture": "float", "rate": 2.8, "print": "stars", "ink": "#b6faff"},
	"kiki": {"gesture": "bounce", "rate": 8.9, "print": "dots", "ink": "#93ff89"},
	"kiro": {"gesture": "bow", "rate": 4.2, "print": "stripes", "ink": "#fdf9ea"},
	"lulu": {"gesture": "toss", "rate": 5.6, "print": "dots", "ink": "#ffa5ee"},
	"metronome": {"gesture": "tick", "rate": 6.28, "print": "stripes", "ink": "#fff2b0"},
	"mime": {"gesture": "wall", "rate": 4.9, "print": "stripes", "ink": "#ffffff"},
	"mirela": {"gesture": "flourish", "rate": 5.5, "print": "stars", "ink": "#7bfffb"},
	"momie": {"gesture": "wall", "rate": 2.9, "print": "stripes", "ink": "#fff1bd"},
	"notaire": {"gesture": "count", "rate": 4.1, "print": "dots", "ink": "#f8d895"},
	"nounours": {"gesture": "belly", "rate": 3.3, "print": "stars", "ink": "#ffeb8c"},
	"pantoufle": {"gesture": "toss", "rate": 4.5, "print": "dots", "ink": "#ffcddf"},
	"pia": {"gesture": "salute", "rate": 6.1, "print": "stars", "ink": "#bbfaff"},
	"pouet": {"gesture": "peek", "rate": 8.1, "print": "dots", "ink": "#fff72e"},
	"rafael": {"gesture": "flourish", "rate": 6.4, "print": "flames", "ink": "#ffe745"},
	"rex": {"gesture": "roar", "rate": 5.3, "print": "leopard", "ink": "#ffb243"},
	"robot": {"gesture": "tick", "rate": 8.4, "print": "bolt", "ink": "#6afff8"},
	"rouille": {"gesture": "salute", "rate": 3.9, "print": "stripes", "ink": "#e4f4ff"},
	"sam": {"gesture": "flex", "rate": 4.6, "print": "stars", "ink": "#ffffdb"},
	"sasha": {"gesture": "cloak", "rate": 5.6, "print": "leopard", "ink": "#ffe2aa"},
	"scaphandre": {"gesture": "float", "rate": 2.5, "print": "dots", "ink": "#7dfaff"},
	"taco": {"gesture": "toss", "rate": 7.3, "print": "flames", "ink": "#ffea30"},
	"tess": {"gesture": "flex", "rate": 5.7, "print": "bolt", "ink": "#ffda62"},
	"titan": {"gesture": "flex", "rate": 3.6, "print": "stripes", "ink": "#ffd250"},
	"toro": {"gesture": "stomp", "rate": 5.9, "print": "flames", "ink": "#ffcb59"},
	"vesper": {"gesture": "cloak", "rate": 4.2, "print": "stars", "ink": "#e5aaff"},
	"volt": {"gesture": "buzz", "rate": 12.1, "print": "bolt", "ink": "#fff050"},
	"wub": {"gesture": "bounce", "rate": 7.5, "print": "bolt", "ink": "#4bffeb"},
	"yeti": {"gesture": "roar", "rate": 3.8, "print": "stars", "ink": "#86faff"},
	"zaza": {"gesture": "flourish", "rate": 8.3, "print": "stripes", "ink": "#ffe983"},
}

static func dress(id: String, look: Dictionary) -> void:
	if not SIGNATURES.has(id): return
	var sig: Dictionary = SIGNATURES[id]
	look.glovePattern = sig.print
	var ink := Color.html(sig.ink)
	if absf(ink.get_luminance() - Color.html(look.gloves).get_luminance()) < 0.21:
		ink = Color("#251632")
	look.glovePatternColor = ink.to_html(false)

static func gesture(id: String, p: Dictionary, time: float, weight: float) -> void:
	if not SIGNATURES.has(id): return
	var sig: Dictionary = SIGNATURES[id]
	var phase := time * float(sig.rate)
	var beat := sin(phase) * weight
	var lift := (0.5 - 0.5 * cos(phase)) * weight
	match sig.gesture:
		"tick":
			p.headRot += beat * 0.23
			p.gLx += beat * 44.0
			p.gRy -= lift * 60.0
		"flourish":
			p.gLx += beat * 65.0
			p.gLy -= lift * 92.0
			p.twist += beat * 0.44
		"roar":
			p.gLx += 88.0 * lift
			p.gRx -= 88.0 * lift
			p.headY -= 28.0 * lift
			p.jaw += lift
		"count":
			p.gLy -= 105.0 * lift
			p.gLz += lift * 0.35
			p.headRot -= beat * 0.13
		"bounce":
			p.y -= lift * 44.0
			p.gLy += beat * 40.0
			p.gRy -= beat * 40.0
		"flex":
			p.gLx += 84.0 * lift
			p.gRx -= 84.0 * lift
			p.gLy -= 78.0 * lift
			p.gRy -= 78.0 * lift
		"peek":
			p.gLx -= 55.0 * lift
			p.gRx += 55.0 * lift
			p.headX += beat * 46.0
		"belly":
			p.gLy += lift * 140.0
			p.gRy += lift * 140.0
			p.squash += beat * 0.065
		"buzz":
			p.headX += beat * 12.0
			p.gLx += beat * 30.0
			p.gRx += beat * 30.0
		"salute":
			p.gRx += lift * 30.0
			p.gRy -= lift * 120.0
			p.headRot += 0.19 * lift
		"bow":
			p.crouch += lift * 52.0
			p.headY += lift * 30.0
			p.gLx -= 44.0 * lift
			p.gRx += 44.0 * lift
		"float":
			p.y += beat * 22.0
			p.gLy -= lift * 72.0
			p.gRy += lift * 48.0
		"cloak":
			p.gRx += lift * 115.0
			p.gRy -= lift * 30.0
			p.lean -= lift * 0.14
		"toss":
			p.gLy -= 122.0 * lift
			p.gRy += 76.0 * beat
			p.headX += 18.0 * beat
		"stomp":
			p.crouch += 44.0 * lift
			p.hip += beat * 34.0
			p.lean += 0.18 * beat
		"wall":
			p.gLz += lift * 0.5
			p.gRz += lift * 0.5
			p.gLx += beat * 24.0
			p.gRx += beat * 24.0

static func of(id: String) -> Dictionary:
	return TABLE.get(id, {})
