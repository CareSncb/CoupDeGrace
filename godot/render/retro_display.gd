extends Node
## A screen-reading canvas layer above the world and below the sharp interaction layer.
## This preserves the existing 1920×1080 coordinate system and input/hit timing.
func _ready() -> void:
	RetroStyle.enabled = not OS.get_cmdline_user_args().has("--vector")
	RetroStyle.pixelated = OS.get_cmdline_user_args().has("--pixel")
	if not RetroStyle.pixelated: return
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var quad := ColorRect.new()
	quad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://render/retro_raster.gdshader")
	quad.material = mat
	layer.add_child(quad)
	quad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
