class_name Flame
extends RefCounted
## Manga fire: layered tongues (ink-rimmed red, orange, yellow, a white heart) that lick upward
## and flicker with time. Used on the gloves when the Coup de grâce arrow is lit, on the arrow
## itself and in the Coup de grâce cut-in.

const RED := Color("#e8321e")
const ORANGE := Color("#ff8a1c")
const YELLOW := Color("#ffd93a")
const HEART := Color("#fff8d8")
const RIM := Color("#17091a")


## One tongue layer around a circle of radius r at c: the bottom hugs the circle, the top rises
## into `tongues` sharp licks up to `reach` radii above it. up: the direction flames rise.
static func shape(c: Vector2, r: float, reach: float, tongues: int, t: float, seed: float, up := Vector2.UP) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 56
	var side := Vector2(-up.y, up.x)
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		var upness := maxf(0.0, d.dot(up))
		# a saw of licks, each with its own height that breathes
		var ph := a * tongues / TAU + seed
		var tri := 1.0 - absf(fposmod(ph, 1.0) * 2.0 - 1.0)
		var k := floorf(ph)
		var h := 0.55 + 0.45 * sin(t * (7.0 + fmod(k * 3.7, 5.0)) + k * 2.3 + seed * 5.0)
		var lift := upness * upness * reach * r * (0.25 + 0.75 * pow(tri, 1.55) * h)
		var wob := side * sin(t * 9.0 + a * 3.0 + seed) * r * 0.08 * upness
		pts.append(c + d * r * (1.0 + 0.06 * sin(t * 13.0 + a * 5.0)) + up * lift + wob)
	return pts


## Full fire around a glove (or any round thing) of radius r. amount 0..1 grows it in.
static func draw(ci: CanvasItem, c: Vector2, r: float, t: float, amount := 1.0, seed := 0.0, up := Vector2.UP) -> void:
	if amount <= 0.01: return
	var reach := (2.2 + 0.18 * sin(t * 15.0 + seed)) * amount
	var outer := shape(c, r * (1.12 + 0.1 * amount), reach, 7, t, seed, up)
	ci.draw_colored_polygon(outer, Color(RED, 0.92 * amount))
	Vec.outline(ci, outer, Color(RIM, 0.85 * amount), maxf(3.0, r * 0.12))
	ci.draw_colored_polygon(shape(c + up * r * 0.08, r * 0.98, reach * 0.8, 6, t * 1.15, seed + 1.7, up), Color(ORANGE, 0.95 * amount))
	ci.draw_colored_polygon(shape(c + up * r * 0.16, r * 0.78, reach * 0.62, 5, t * 1.3, seed + 3.1, up), Color(YELLOW, 0.95 * amount))
	ci.draw_colored_polygon(shape(c + up * r * 0.22, r * 0.5, reach * 0.45, 4, t * 1.5, seed + 4.4, up), Color(HEART, 0.9 * amount))


## Embers rising above a fire.
static func sparks(ci: CanvasItem, c: Vector2, r: float, t: float, amount := 1.0, seed := 0.0, up := Vector2.UP) -> void:
	var side := Vector2(-up.y, up.x)
	for i in 7:
		var life := fposmod(t * 1.3 + i * 0.37 + seed, 1.0)
		var x := sin(i * 12.9 + seed * 3.0) * r * 0.8 + sin(t * 4.0 + i) * r * 0.15
		var p := c + side * x + up * r * (1.0 + life * 2.6)
		var s := r * 0.07 * (1.0 - life) + 1.0
		ci.draw_colored_polygon(PackedVector2Array([p + up * s * 2.2, p + side * s, p - up * s, p - side * s]), Color(YELLOW.lerp(RED, life), (1.0 - life) * amount))
