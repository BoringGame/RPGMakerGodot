extends RefCounted
## Sizes shared by the built-in UI screens.
##
## `area_width` / `area_height` come from project.godot's `display/window/size/viewport_*`,
## the single source of truth for the logical game screen. The Database > System 2 tab edits
## the font settings and `row`, stored in `system.json` -> `system.ui`.
## Static vars are loaded once when RPGUI starts (and reset by tests).

## project.godot keys that define the logical screen size.
const VIEWPORT_WIDTH_SETTING := "display/window/size/viewport_width"
const VIEWPORT_HEIGHT_SETTING := "display/window/size/viewport_height"
## Bundled font used when `font_path` is empty or fails to load.
const FONT_PATH := "res://addons/rpg/assets/fonts/NotoSansSC-Regular.otf"
const DEFAULT_FONT_SIZE := 9
const DEFAULT_SMALL_FONT_SIZE := 7
const DEFAULT_FONT_PATH := ""
const DEFAULT_ROW := 14

static var area_width := int(ProjectSettings.get_setting(VIEWPORT_WIDTH_SETTING))
static var area_height := int(ProjectSettings.get_setting(VIEWPORT_HEIGHT_SETTING))
static var font_size := DEFAULT_FONT_SIZE
static var small_font_size := DEFAULT_SMALL_FONT_SIZE
static var font_path := DEFAULT_FONT_PATH
static var row := DEFAULT_ROW


## Loads the font settings and `row` from the project's system record. Area dimensions come
## from project.godot's viewport settings and are read once at class load, so they are not
## touched here. `rpg` is the RPG service node.
##
## A project that raises `font_size` without giving `small_font_size` (the godot style did, until
## the 1280x720 screens landed) gets the small size derived from the body size: on a large canvas
## the 320x240 default of 7 is no longer scaled up and becomes unreadable.
static func load_from(rpg: Object) -> void:
	var ui: Dictionary = {}
	if rpg != null and ("data" in rpg) and rpg.data != null:
		var sys: Variant = rpg.data.get("system")
		if sys is Dictionary:
			var u: Variant = (sys as Dictionary).get("ui", {})
			if u is Dictionary:
				ui = u
	var body := _positive(ui.get("font_size"), 0)
	font_size = body if body > 0 else DEFAULT_FONT_SIZE
	if ui.has("small_font_size"):
		small_font_size = _positive(ui.get("small_font_size"), DEFAULT_SMALL_FONT_SIZE)
	elif body > 0:
		small_font_size = maxi(DEFAULT_SMALL_FONT_SIZE, roundi(font_size * 0.7))
	else:
		small_font_size = DEFAULT_SMALL_FONT_SIZE
	row = _positive(ui.get("row"), DEFAULT_ROW)
	var path: Variant = ui.get("font_path", DEFAULT_FONT_PATH)
	font_path = (path as String).strip_edges() if path is String else DEFAULT_FONT_PATH


static func _positive(v: Variant, fallback: int) -> int:
	if typeof(v) in [TYPE_INT, TYPE_FLOAT] and int(v) > 0:
		return int(v)
	return fallback
