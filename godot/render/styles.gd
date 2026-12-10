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


static func of(id: String) -> Dictionary:
	return TABLE.get(id, {})
