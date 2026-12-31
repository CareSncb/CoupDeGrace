class_name Vec
extends RefCounted
## Vector drawing kit for the cartoon look: bezier shapes tessellated to polygons, and a cel painter
## that computes its shadow, highlight and rim-light zones with polygon booleans (Geometry2D), so the
## tones always follow the silhouette exactly. Everything draws into a CanvasItem's _draw().

## Main light comes from the upper left; the coloured rim light from the arena hits the right edge.
const KEY := Vector2(-0.55, -0.83)
const RIM := Vector2(0.9, -0.2)
## Manga ink: near-black, a little warm.
const INK := Color(0.06, 0.03, 0.05)
## Screen-tone hatching in the shadows: line spacing and direction (along the light).
const HATCH_GAP := 8.0
const HATCH_DIR := Vector2(0.83, -0.55)


## A path builder: move/line/quad/cubic/arc, tessellated on the fly.
class Path:
	var pts := PackedVector2Array()

	func move(p: Vector2) -> Path:
		pts.append(p)
		return self

	func line(p: Vector2) -> Path:
		pts.append(p)
		return self

	func quad(c: Vector2, p: Vector2) -> Path:
		var a := pts[pts.size() - 1]
		var n := clampi(int((a.distance_to(c) + c.distance_to(p)) / 15.0), 3, 16)
		for i in range(1, n + 1):
			var t := float(i) / n
			pts.append(a.lerp(c, t).lerp(c.lerp(p, t), t))
		return self

	func cubic(c1: Vector2, c2: Vector2, p: Vector2) -> Path:
		var a := pts[pts.size() - 1]
		var n := clampi(int((a.distance_to(c1) + c1.distance_to(c2) + c2.distance_to(p)) / 15.0), 4, 20)
		for i in range(1, n + 1):
			var t := float(i) / n
			var u := 1.0 - t
			pts.append(a * u * u * u + c1 * 3.0 * u * u * t + c2 * 3.0 * u * t * t + p * t * t * t)
		return self

	func arc(c: Vector2, r: Vector2, a0: float, a1: float, n: int = 16) -> Path:
		for i in range(n + 1):
			var a := lerpf(a0, a1, float(i) / n)
			pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
		return self

	func done() -> PackedVector2Array:
		return Vec.clean(pts)


static func path(p: Vector2) -> Path:
	return Path.new().move(p)


## Removes duplicate consecutive points (they break triangulation).
static func clean(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		if out.is_empty() or out[out.size() - 1].distance_squared_to(p) > 0.04:
			out.append(p)
	if out.size() > 2 and out[0].distance_squared_to(out[out.size() - 1]) < 0.04:
		out.remove_at(out.size() - 1)
	return out


static func ellipse(c: Vector2, r: Vector2, rot: float = 0.0, n: int = 0) -> PackedVector2Array:
	if n == 0: n = clampi(int((r.x + r.y) * 0.35), 16, 56)
	var out := PackedVector2Array()
	var cr := cos(rot)
	var sr := sin(rot)
	for i in n:
		var a := TAU * i / n
		var v := Vector2(cos(a) * r.x, sin(a) * r.y)
		out.append(c + Vector2(v.x * cr - v.y * sr, v.x * sr + v.y * cr))
	return out


## A tapered limb (capsule) from a to b with radii ra and rb, with an optional muscle bulge.
static func limb(a: Vector2, b: Vector2, ra: float, rb: float, bulge: float = 0.0, bulge_at: float = 0.4) -> PackedVector2Array:
	var d := b - a
	var len := maxf(d.length(), 0.01)
	var dir := d / len
	var n := Vector2(-dir.y, dir.x)
	var ang := dir.angle()
	var p := Path.new()
	var m := a.lerp(b, bulge_at)
	var rm := lerpf(ra, rb, bulge_at) + bulge
	p.move(a + n * ra)
	p.quad(m + n * rm * 1.25 - dir * len * 0.08, b + n * rb)
	p.arc(b, Vector2(rb, rb), ang + PI / 2, ang - PI / 2, 10)
	p.quad(m - n * rm * 1.25 - dir * len * 0.08, a - n * ra)
	p.arc(a, Vector2(ra, ra), ang - PI / 2, ang - PI * 1.5, 10)
	return p.done()


static func translated(poly: PackedVector2Array, off: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, off) * poly


static func scaled(poly: PackedVector2Array, k: float, about: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, Vector2(k, k), 0.0, about * (1.0 - k)) * poly


static func centroid(poly: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in poly: c += p
	return c / maxf(1, poly.size())


static func bounds(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly: r = r.expand(p)
	return r


static func extent(poly: PackedVector2Array) -> float:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly: r = r.expand(p)
	return maxf(r.size.x, r.size.y)


static func fill(ci: CanvasItem, poly: PackedVector2Array, col: Color) -> void:
	if poly.size() < 3: return
	if Geometry2D.triangulate_polygon(poly).is_empty(): poly = simple(poly)
	if poly.size() >= 3: ci.draw_colored_polygon(poly, col)


## A self-intersecting outline (a limb folded on itself) cannot be triangulated: returns the
## largest simple piece of it instead (the polygon itself when it is already simple).
static func simple(poly: PackedVector2Array) -> PackedVector2Array:
	if not Geometry2D.triangulate_polygon(poly).is_empty(): return poly
	var best := PackedVector2Array()
	var best_area := 0.0
	for q in Geometry2D.merge_polygons(poly, poly):
		if Geometry2D.is_polygon_clockwise(q) != Geometry2D.is_polygon_clockwise(poly) and best.size() > 0: continue
		var r := Rect2(q[0], Vector2.ZERO)
		for v in q: r = r.expand(v)
		if r.get_area() > best_area and not Geometry2D.triangulate_polygon(q).is_empty():
			best = q
			best_area = r.get_area()
	return best


## Fills a polygon with a vertical gradient (top colour to bottom colour).
static func fill_vgrad(ci: CanvasItem, poly: PackedVector2Array, top: Color, bottom: Color) -> void:
	if poly.size() < 3: return
	poly = simple(poly)
	if poly.size() < 3: return
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly: r = r.expand(p)
	var cols := PackedColorArray()
	for p in poly: cols.append(top.lerp(bottom, clampf((p.y - r.position.y) / maxf(1.0, r.size.y), 0.0, 1.0)))
	ci.draw_polygon(poly, cols)


static func fill_all(ci: CanvasItem, polys: Array, col: Color) -> void:
	for p in polys:
		fill(ci, p, col)


static func outline(ci: CanvasItem, poly: PackedVector2Array, col: Color, width: float) -> void:
	if poly.size() < 2 or width <= 0: return
	var closed := poly.duplicate()
	closed.append(poly[0])
	closed.append(poly[1])
	ci.draw_polyline(closed, col, width, true)


## Open stroke (creases, muscle lines), round-capped.
static func stroke(ci: CanvasItem, pts: PackedVector2Array, col: Color, width: float) -> void:
	if pts.size() < 2: return
	ci.draw_polyline(pts, col, width, true)
	ci.draw_circle(pts[0], width * 0.5, col, true, -1.0, true)
	ci.draw_circle(pts[pts.size() - 1], width * 0.5, col, true, -1.0, true)


## Palette for one material: base, shade, deep (core shadow), light (highlight), rim, line.
static func pal(base: Color, rim: Color = Color(0.55, 1.0, 0.85)) -> Dictionary:
	var shade := base.darkened(0.28)
	shade = Color.from_hsv(wrapf(shade.h - 0.025, 0.0, 1.0), minf(1.0, shade.s * 1.12), shade.v)
	var deep := base.darkened(0.48)
	deep = Color.from_hsv(wrapf(deep.h - 0.04, 0.0, 1.0), minf(1.0, deep.s * 1.2), deep.v)
	var line := base.darkened(0.78)
	line = Color.from_hsv(wrapf(line.h - 0.03, 0.0, 1.0), minf(1.0, line.s * 1.3 + 0.1), line.v)
	return {"base": base, "shade": shade, "deep": deep, "light": base.lightened(0.32), "rim": rim, "line": line}


## Paints a volume in the shōnen manga style: a flat colour, one hard shadow away from the key
## light with screen-tone hatching in it, a thin sharp highlight on the lit edge, a faint arena rim
## light, then a near-black ink line that is heavier on the shadow side.
## depth: how round the volume reads (0..1).
static func cel(ci: CanvasItem, poly: PackedVector2Array, p: Dictionary, line_w: float = 5.0, depth: float = 1.0, rim_amount: float = 1.0) -> void:
	if poly.size() < 3: return
	poly = simple(poly)
	if poly.size() < 3: return
	var bb := bounds(poly)
	var size := maxf(bb.size.x, bb.size.y)
	ci.draw_colored_polygon(poly, p.base)
	if RetroStyle.pixelated:
		# Broad stepped highlight, mid shadow and a narrow deep band survive downsampling.
		var mid := Geometry2D.clip_polygons(poly, translated(poly, KEY * size * 0.24 * depth))
		fill_all(ci, mid, p.shade)
		var core := Geometry2D.clip_polygons(poly, translated(poly, KEY * size * 0.075 * depth))
		fill_all(ci, core, p.deep)
		if depth > 0.3 and size > 22:
			fill_all(ci, Geometry2D.clip_polygons(poly, translated(poly, -KEY * size * 0.10)), p.light)
		outline(ci, poly, INK, maxf(3.0, line_w) if line_w > 0.0 else 0.0)
		return
	var k := size * 0.2 * depth
	# hard shadow: the part of the shape not covered by itself shifted toward the light
	var shadow := Geometry2D.clip_polygons(poly, translated(poly, KEY * k))
	var sc: Color = p.shade.lerp(p.deep, 0.35)
	fill_all(ci, shadow, sc)
	# screen tone: hatching inside the big shadows
	if size > 70 and depth > 0.4:
		hatch(ci, shadow, bb, Color(INK, 0.32), 1.6)
	# lit edge: a thin sharp sliver toward the light
	if depth > 0.3 and size > 24:
		var hl: Color = p.light
		hl.a = 0.9
		fill_all(ci, Geometry2D.clip_polygons(poly, translated(poly, -KEY * maxf(2.5, size * 0.035))), hl)
	if rim_amount > 0:
		var r: Color = p.rim
		r.a = 0.35 * rim_amount
		fill_all(ci, Geometry2D.clip_polygons(poly, translated(poly, RIM * size * 0.04)), r)
	ink(ci, poly, line_w)


## The manga ink line: a heavier stroke shifted to the shadow side under a finer one.
static func ink(ci: CanvasItem, poly: PackedVector2Array, line_w: float) -> void:
	if line_w <= 0.0: return
	outline(ci, translated(poly, -KEY * line_w * 0.3), INK, line_w * 1.25)
	outline(ci, poly, INK, line_w * 0.8)


## A brush stroke: thin at both ends, full width in the middle (manga line work).
static func taper(ci: CanvasItem, pts: PackedVector2Array, width: float, col: Color = INK, head := 0.15, tail := 0.15) -> void:
	var n := pts.size()
	if n < 2: return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in n:
		var t := float(i) / float(n - 1)
		var w := width * 0.5 * clampf(minf(t / maxf(head, 0.001), (1.0 - t) / maxf(tail, 0.001)), 0.12, 1.0)
		var d := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var nrm := Vector2(-d.y, d.x)
		left.append(pts[i] + nrm * w)
		right.append(pts[i] - nrm * w)
	right.reverse()
	left.append_array(right)
	fill(ci, left, col)


## Parallel hatching lines clipped to the given polygons (screen tone).
static func hatch(ci: CanvasItem, polys: Array, bb: Rect2, col: Color, width: float, gap: float = HATCH_GAP) -> void:
	var c := bb.get_center()
	var reach := bb.size.length() * 0.5 + 4.0
	var nrm := Vector2(-HATCH_DIR.y, HATCH_DIR.x)
	var n := int(reach * 2.0 / gap)
	for poly in polys:
		if (poly as PackedVector2Array).size() < 3: continue
		for i in n:
			var o := c + nrm * (-reach + i * gap)
			var seg := PackedVector2Array([o - HATCH_DIR * reach, o + HATCH_DIR * reach])
			for piece in Geometry2D.intersect_polyline_with_polygon(seg, poly):
				if piece.size() >= 2: ci.draw_line(piece[0], piece[piece.size() - 1], col, width, true)
