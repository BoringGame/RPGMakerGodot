@tool
class_name RPGProjectTemplate
extends RefCounted
## "New project" (spec: Milestones 9, Project menu): creates a working rpg/ folder in a project that
## has none, with a starter database, the Classic rules, one grass map with a start position, and the
## automatic `project` extension. Uses only files shipped in the addon, plus the starter asset pack
## when it is present (otherwise maps show placeholders until a ChipSet is imported).

const TEMPLATE_DIR := "res://addons/rpg/templates/new_project"
const STARTER_CHIPSET := "res://assets/starter/ChipSet/town.png"
## Project styles: the asset profile (how imported RPG Maker sheets are cut) and the game screen.
const STYLES := {
	"rm2k": {"name": "RPG Maker 2000 / 2003", "tile_size": 16, "screen": Vector2i(320, 240)},
	"vx": {"name": "RPG Maker VX / VX Ace", "tile_size": 32, "screen": Vector2i(544, 416)},
	"mv": {"name": "RPG Maker MV", "tile_size": 48, "screen": Vector2i(816, 624)},
	"godot": {"name": "RPG Maker Godot", "tile_size": 48, "screen": Vector2i(1280, 720)},
}
## UI defaults baked into new godot-style projects; the native HD UI needs larger text and rows.
## `small_font_size` has to be given too: the 320x240 default (7) is one fourth of the HD body text
## and unreadable at 1280x720, where nothing is scaled up any more.
const GODOT_UI_DEFAULTS := {"font_size": 26, "small_font_size": 18, "row": 44}


## Creates the project. Refuses (ERR_ALREADY_EXISTS) when `root`/project.json exists.
## `style` is a STYLES key; `locale` is a language code from RPGI18n.locales(). It becomes
## project.json "fallback_locale" (empty or unknown means the registry default) and picks the
## language the starter data is written in.
## Returns {error: Error, root, map, screen: Vector2i, messages: [String]};
## the caller applies `screen` to the Godot project's viewport size.
static func create(root := "res://rpg", game_name := "My Game", extensions_root := "res://extensions", style := "rm2k", locale := "") -> Dictionary:
	if not STYLES.has(style):
		style = "rm2k"
	var fallback := RPGI18n.resolve_locale(locale)
	var out := {"error": OK, "root": root, "map": "start", "messages": [], "screen": STYLES[style].screen}
	if FileAccess.file_exists(root.path_join("project.json")):
		out.error = ERR_ALREADY_EXISTS
		out.messages.append(RPGI18n.TF("%s already holds a project.", [root]))
		return out
	for sub in ["", "database", "maps"]:
		DirAccess.make_dir_recursive_absolute(root.path_join(sub))
	var pid := RPGIds.slug(game_name)
	if not RPGIds.is_valid(pid):
		pid = "my_game"
	# The godot style ships 1280x720-native UI scripts; other styles keep the default 320x240 UI.
	var scenes := {}
	if style == "godot":
		scenes["title"] = "res://addons/rpg/runtime/ui/godot/title_screen.gd"
		scenes["options"] = "res://addons/rpg/runtime/ui/godot/options_screen.gd"
		scenes["game_over"] = "res://addons/rpg/runtime/ui/godot/game_over.gd"
		scenes["debug"] = "res://addons/rpg/runtime/ui/godot/debug_screen.gd"
		scenes["save"] = "res://addons/rpg/runtime/ui/godot/save_screen.gd"
		scenes["shop"] = "res://addons/rpg/runtime/ui/godot/shop_screen.gd"
		scenes["name_input"] = "res://addons/rpg/runtime/ui/godot/name_input.gd"
		scenes["menu"] = "res://addons/rpg/runtime/ui/godot/main_menu.gd"
		scenes["battle"] = "res://addons/rpg/runtime/ui/battle/godot_battle_scene.gd"
		scenes["message_box"] = "res://addons/rpg/runtime/ui/godot/rpg_message_box.gd"
	var files := {
		"project.json": {"schema_version": 1, "project_id": pid, "instance_id": _new_instance_id(),
			"name": game_name, "fallback_locale": fallback,
			"extensions": ["project"], "disabled_extensions": [],
			"rules": "classic", "scenes": scenes, "sound_roles": {}, "custom_fields": {}},
		"profile.json": {"schema_version": 1, "profile": style, "tile_size": STYLES[style].tile_size},
		"state.json": {"schema_version": 1, "switches": [], "variables": []},
		"common_events.json": {"schema_version": 1, "common_events": []},
		"map_index.json": {"schema_version": 1, "maps": []},
	}
	if style == "godot":
		# The HD screens are authored at the viewport (1280x720 here), not on the 320x240 canvas.
		(files["project.json"] as Dictionary)["ui_base"] = "viewport"
	for f in files:
		var err := RPGJson.save_file(root.path_join(f), files[f])
		if err != OK:
			out.error = err
			out.messages.append(RPGI18n.TF("Could not write %s (error %d).", [f, err]))
			return out
	# Starter database (the Classic rule system's records: hero, classes, skills, items, enemies...).
	var d := DirAccess.open(TEMPLATE_DIR.path_join("database"))
	if d != null:
		for f in d.get_files():
			if f.ends_with(".json"):
				var r := RPGJson.parse_file(TEMPLATE_DIR.path_join("database").path_join(f))
				if r.ok:
					RPGJson.save_file(root.path_join("database").path_join(f), r.data)
	var sys_path := root.path_join("database/system.json")
	var sys: Dictionary = RPGJson.load_or(sys_path, {"schema_version": 1, "system": {}})
	if sys.get("system") is Dictionary:
		sys.system["title"] = game_name
		if style == "godot":
			sys.system["ui"] = GODOT_UI_DEFAULTS.duplicate()
			# This overrides scenes.battle in the battle command, so point it at the HD scene too.
			sys.system["default_battle_scene"] = "res://addons/rpg/runtime/ui/battle/godot_battle_scene.gd"
		RPGJson.save_file(sys_path, sys)
	if not FileAccess.file_exists(STARTER_CHIPSET):
		out.messages.append(RPGI18n.T("The starter asset pack is not installed: import a ChipSet and set it in Database > Tilesets."))
	# The automatic `project` extension (spec: each project has one).
	var ext_manifest := extensions_root.path_join("project/manifest.json")
	if not FileAccess.file_exists(ext_manifest):
		DirAccess.make_dir_recursive_absolute(extensions_root.path_join("project/commands"))
		RPGJson.save_file(ext_manifest, {"schema_version": 1, "id": "project", "name": "%s project code" % game_name, "version": "1.0.0",
			"api_versions": [1], "dependencies": [], "entry_scripts": [], "error_policy": "fail_event", "requires_capabilities": [],
			"settings_schema": {}, "commands": []})
	if extensions_root != "res://extensions":
		var pj: Dictionary = RPGJson.load_or(root.path_join("project.json"), {})
		pj["extensions_root"] = extensions_root
		RPGJson.save_file(root.path_join("project.json"), pj)
	# First map: grass with a tree border, and the start position in the middle.
	var data := RPGProjectData.open(root)
	var tileset := "town"
	var err2 := RPGMapFiles.create_map(data, "start", "Start", tileset, 20, 15)
	if err2 != OK:
		out.error = err2
		out.messages.append(RPGI18n.TF("Could not create the first map (error %d).", [err2]))
		return out
	data.reload()
	var node := RPGMapFiles.load_map(data, "start")
	if node != null:
		_paint_start_map(node, Vector2i(20, 15))
		RPGMapFiles.save_scene(node, data.map_scene_path("start"))
		node.free()
	# The chosen language is written into the project's own files: the template holds the starter
# data in English plus a locales/<code>/ diff for the other languages, and the diff is merged in
# here. The project ships no locales/ folder — one language, one set of files.
	# Written last: the diff carries the first map, which must not exist while it is created.
	_write_in_locale(root, fallback)
	return out


## Merges the template's locales/<code>/ diff into the project's data files, so the database
## editors and the game show the language chosen at creation. A project in the template's own
## language needs nothing — the template already is that language.
static func _write_in_locale(root: String, code: String) -> void:
	if code == "" or code == RPGI18n.source_locale():
		return
	var dir := TEMPLATE_DIR.path_join("locales").path_join(code)
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		return
	for rel in _files_under(dir, ""):
		var base: Dictionary = RPGJson.load_or(root.path_join(rel), {})
		var over: Dictionary = RPGJson.load_or(dir.path_join(rel), {})
		if base.is_empty() or over.is_empty():
			continue
		RPGJson.save_file(root.path_join(rel), _deep_merge(base, over))


## Recursive merge used only to build a new project: dictionaries merge key by key, arrays of
## rows that all carry an "id" merge row by row, everything else comes from `over`.
static func _deep_merge(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for k in over:
		var o: Variant = over[k]
		var b: Variant = out.get(k)
		if b is Dictionary and o is Dictionary:
			out[k] = _deep_merge(b, o)
		elif b is Array and o is Array and _all_rows(b) and _all_rows(o):
			out[k] = _merge_rows(b, o)
		else:
			out[k] = o
	return out


static func _all_rows(a: Array) -> bool:
	if a.is_empty():
		return false
	for r in a:
		if not (r is Dictionary) or not r.has("id"):
			return false
	return true


static func _merge_rows(base: Array, over: Array) -> Array:
	var merged: Array = base.duplicate(true)
	var index := {}
	for i in merged.size():
		index[str(merged[i].get("id", ""))] = i
	for row in over:
		var id := str(row.get("id", ""))
		if id != "" and index.has(id):
			merged[index[id]] = _deep_merge(merged[index[id]], row)
		else:
			merged.append(row.duplicate(true))
	return merged


## Relative paths of every file under `dir` (recursively), for walking the template's diff folder.
static func _files_under(dir: String, prefix: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		out.append(f if prefix == "" else prefix.path_join(f))
	for sub in d.get_directories():
		out.append_array(_files_under(dir.path_join(sub), sub if prefix == "" else prefix.path_join(sub)))
	return out


## A random id per project, kept in project.json and copied into every save. Godot's user:// folder
## is per project name, so two projects that share a name would otherwise share saves and options;
## the id lets the save service ignore slots that belong to another project.
static func _new_instance_id() -> String:
	return Crypto.new().generate_random_bytes(12).hex_encode()


static func _paint_start_map(node: RPGMap, size: Vector2i) -> void:
	for c in node.get_children():
		if c is TileMapLayer:
			c.set_meta(RPGAutotile.MAP_SIZE_META, size)
	var grass: Dictionary = RPGTilesetBuilder.atlas_for_key("terrain_0")
	if grass.is_empty():
		return
	var cells := []
	for y in size.y:
		for x in size.x:
			cells.append(Vector2i(x, y))
	RPGAutotile.paint_cells(node.tile_layers[0], cells, grass.source, grass.coords)
	var tree: Dictionary = RPGTilesetBuilder.atlas_for_key("upper_1")
	var trunk: Dictionary = RPGTilesetBuilder.atlas_for_key("upper_7")
	if tree.is_empty() or trunk.is_empty():
		return
	var layer: TileMapLayer = node.tile_layers[RPGTilesetBuilder.default_layer_for(tree.source) - 1]
	for x in range(0, size.x, 2):
		layer.set_cell(Vector2i(x, 0), tree.source, tree.coords)
		layer.set_cell(Vector2i(x, 1), trunk.source, trunk.coords)
