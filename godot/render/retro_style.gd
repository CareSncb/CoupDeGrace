class_name RetroStyle
extends RefCounted
## Render-only switch: never read by the simulation. The original vector look remains
## available for comparison with --vector after --.
static var enabled := true
static var pixelated := false

static var _font: Font

static func font() -> Font:
	if not pixelated: return ModernUI.display()
	# Autoloads are parsed before the first editor asset-import pass. Load lazily.
	if _font == null and ResourceLoader.exists("res://assets/grace_arcade.ttf"):
		_font = load("res://assets/grace_arcade.ttf") as Font
	return _font if _font != null else ThemeDB.fallback_font
