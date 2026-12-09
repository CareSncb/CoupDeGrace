extends SceneTree

class P extends Node2D:
	func _t(name: String, f: Callable) -> void:
		var t0 := Time.get_ticks_usec()
		for i in 200: f.call()
		print(name, " x200 ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	func _draw() -> void:
		var pal := Vec.pal(Color("#d7a17c"))
		var e := Vec.ellipse(Vector2(100, 100), Vector2(40, 50))
		var cl := Geometry2D.clip_polygons(e, Vec.translated(e, Vector2(3, 4)))
		_t("cel", func(): Vec.cel(self, e, pal, 5, 1.0))
		_t("colored_polygon", func(): draw_colored_polygon(e, Color.RED))
		_t("fill_all clip", func(): Vec.fill_all(self, cl, Color.RED))
		_t("simple", func(): Vec.simple(e))
		_t("bounds", func(): Vec.bounds(e))
		_t("translated", func(): Vec.translated(e, Vector2(1, 2)))
		_t("intersect", func(): Geometry2D.intersect_polygons(e, Vec.translated(e, Vector2(3, 4))))
		_t("pal access", func(): var c: Color = pal.base; c.lightened(0.04))
		_t("empty", func(): pass)

func _init() -> void:
	root.add_child(P.new())
	for i in 3: await process_frame
	quit()
