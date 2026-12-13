@tool
class_name RPGProjectData
extends RefCounted
## Loads every authored file under rpg/ into registries keyed by stable ID.
## Shared by the editor and the runtime; holds definitions only, never playthrough state.

const DB_TYPES := ["actors", "classes", "skills", "items", "weapons", "armors", "enemies", "troops", "states", "animations", "tilesets", "types", "terms"]
## Database types added by extensions (manifest "database_types", see add_db_types): loaded
## from database/<type>.json like the built-in ones, also by reload().
var extra_types: Array = []

var root := "res://rpg"
var project: Dictionary = {}
var profile: Dictionary = {}
var state_defs: Dictionary = {}
var map_index: Dictionary = {}
var common_events_file: Dictionary = {}
var system: Dictionary = {}
## type -> {"records": Array, "by_id": Dictionary}
var db: Dictionary = {}
## map id -> map index entry
var maps: Dictionary = {}
## switch id -> definition, variable id -> definition
var switches: Dictionary = {}
var variables: Dictionary = {}
var common_events: Dictionary = {}
var load_errors: Array = []
var _props_cache: Dictionary = {}
var _events_cache: Dictionary = {}
var _base_cache: Dictionary = {}


static func open(p_root := "res://rpg") -> RPGProjectData:
	var d := RPGProjectData.new()
	d.root = p_root
	d.reload()
	return d


func reload() -> void:
	load_errors.clear()
	_props_cache.clear()
	_events_cache.clear()
	_base_cache.clear()
	project = _read("project.json", {"schema_version": 1, "project_id": "untitled", "name": "Untitled"})
	profile = _load("profile.json", {"schema_version": 1, "profile": "rm2k", "tile_size": 16})
	reload_state()
	reload_map_index()
	reload_common_events()
	var sys_file: Dictionary = _read("database/system.json", {"schema_version": 1, "system": {}})
	system = sys_file.get("system", {})
	db.clear()
	for t in DB_TYPES + extra_types:
		reload_db_type(t)


## Reads state.json again (and the switches/variables registries built from it).
func reload_state() -> void:
	forget_base_file("state.json")
	merge_state()


## Rebuilds `state_defs` from the cached file (no disk read).
func merge_state() -> void:
	state_defs = _read("state.json", {"schema_version": 1, "switches": [], "variables": []})
	switches.clear()
	for s in state_defs.get("switches", []):
		switches[s.id] = s
	variables.clear()
	for v in state_defs.get("variables", []):
		variables[v.id] = v


## Reads map_index.json again (and the maps registry built from it).
func reload_map_index() -> void:
	forget_base_file("map_index.json")
	merge_map_index()


## Rebuilds `map_index` from the cached file (no disk read).
func merge_map_index() -> void:
	map_index = _read("map_index.json", {"schema_version": 1, "maps": []})
	maps.clear()
	for m in map_index.get("maps", []):
		maps[m.id] = m


## Reads common_events.json again (and the registry built from it).
func reload_common_events() -> void:
	forget_base_file("common_events.json")
	merge_common_events()


## Rebuilds `common_events_file` from the cached file (no disk read).
func merge_common_events() -> void:
	common_events_file = _read("common_events.json", {"schema_version": 1, "common_events": []})
	common_events.clear()
	for c in common_events_file.get("common_events", []):
		common_events[c.id] = c


## Reads one database file (database/<type>.json) again, e.g. after the Database tab saved it.
func reload_db_type(type: String) -> void:
	if not DB_TYPES.has(type) and not extra_types.has(type):
		return
	# Read the file again: it may have changed on disk (another editor, git, a test).
	forget_base_file("database/%s.json" % type)
	merge_db_type(type)


## Rebuilds one database type from the cached file (no disk read).
func merge_db_type(type: String) -> void:
	if not DB_TYPES.has(type) and not extra_types.has(type):
		return
	var f: Dictionary = _read("database/%s.json" % type, {"schema_version": 1, "records": []})
	var by_id := {}
	for r in f.get("records", []):
		if r is Dictionary and r.has("id"):
			by_id[r.id] = r
	db[type] = {"records": f.get("records", []), "by_id": by_id, "file": f}


## Adds database types owned by extensions (RPGCommandRegistry.database_types(): Dictionaries
## with "type", or plain type names) and loads them; a missing file is an empty type. Types
## already known are left as they are.
func add_db_types(types: Array) -> void:
	for t in types:
		var type := str(t.get("type", "")) if t is Dictionary else str(t)
		if type == "" or not RPGIds.is_valid(type) or DB_TYPES.has(type) or extra_types.has(type):
			continue
		extra_types.append(type)
		reload_db_type(type)


## Every database type this data holds: the built-in ones, then the extensions' (add_db_types).
func all_db_types() -> Array:
	return DB_TYPES + extra_types


## The authored file exactly as on disk. The editors show and save this, and the runtime reads
## the same text: there is one set of files and one language in them.
func base_file(rel: String) -> Dictionary:
	if _base_cache.has(rel):
		return _base_cache[rel]
	var f: Dictionary = _load(rel, {})
	_base_cache[rel] = f
	return f


## `base_file()` for the loaders below: the file, or `fallback` when it is missing or empty.
func _read(rel: String, fallback: Dictionary) -> Dictionary:
	var f := base_file(rel)
	return f if not f.is_empty() else fallback.duplicate(true)


## Drops a cached `base_file()`, after it was written.
func forget_base_file(rel: String) -> void:
	_base_cache.erase(rel)


## Keeps an unsaved editor copy of a base file (Dirty tab -> Reload) and rebuilds the merged view
## from it, so nothing the user typed is lost and the game sees the same text.
func adopt_base_file(rel: String, holder: Dictionary) -> void:
	_base_cache[rel] = holder
	if rel == "state.json":
		merge_state()
	elif rel == "map_index.json":
		merge_map_index()
	elif rel == "common_events.json":
		merge_common_events()
	elif rel.begins_with("database/"):
		merge_db_type(rel.get_file().get_basename())


func _load(rel: String, fallback: Dictionary) -> Dictionary:
	var path := root.path_join(rel)
	if not FileAccess.file_exists(path):
		return fallback.duplicate(true)
	var r := RPGJson.parse_file(path)
	if not r.ok:
		load_errors.append({"severity": "error", "file": path, "message": r.error})
		return fallback.duplicate(true)
	if not (r.data is Dictionary):
		load_errors.append({"severity": "error", "file": path, "message": RPGI18n.T("Top level must be an object.")})
		return fallback.duplicate(true)
	return r.data


# --- database ------------------------------------------------------------------

func record(type: String, id: String) -> Dictionary:
	if not db.has(type):
		return {}
	return db[type].by_id.get(id, {})


func records(type: String) -> Array:
	if not db.has(type):
		return []
	return db[type].records


func has_record(type: String, id: String) -> bool:
	return db.has(type) and db[type].by_id.has(id)


## The currency unit, from one place for every screen and message: System's currency, then the
## "currency" or "gold_unit" term, then "G".
func currency() -> String:
	var c := str(system.get("currency", ""))
	if c != "":
		return c
	for key in ["currency", "gold_unit"]:
		var t := term(key, "")
		if t != "" and t != key:
			return t
	return "G"


func term(key: String, fallback := "") -> String:
	var terms: Array = records("terms")
	for t in terms:
		if t.get("id", "") == key:
			return str(t.get("text", t.get("name", fallback)))
	return fallback if fallback != "" else key


# --- maps ----------------------------------------------------------------------

func map_entry(map_id: String) -> Dictionary:
	return maps.get(map_id, {})


func map_scene_path(map_id: String) -> String:
	var e := map_entry(map_id)
	return e.get("scene", root.path_join("maps/%s.tscn" % map_id))


func map_props(map_id: String) -> Dictionary:
	if _props_cache.has(map_id):
		return _props_cache[map_id]
	var e := map_entry(map_id)
	var path: String = e.get("properties", root.path_join("maps/%s.map.json" % map_id))
	var rel := str(path).trim_prefix(root + "/")
	var d: Dictionary = _read(rel, {})
	_props_cache[map_id] = d
	return d


func map_events(map_id: String) -> Array:
	if _events_cache.has(map_id):
		return _events_cache[map_id]
	var e := map_entry(map_id)
	var path: String = e.get("events", root.path_join("maps/%s.events.json" % map_id))
	var rel := str(path).trim_prefix(root + "/")
	var f: Dictionary = _read(rel, {"events": []})
	_events_cache[map_id] = f.get("events", [])
	return _events_cache[map_id]


func map_event(map_id: String, event_id: String) -> Dictionary:
	for ev in map_events(map_id):
		if ev.get("id", "") == event_id:
			return ev
	return {}


# --- base view for the editors -------------------------------------------------

## `map_props()` as written on disk: what the map editor shows and saves.
func map_props_base(map_id: String) -> Dictionary:
	var e := map_entry(map_id)
	var path: String = e.get("properties", root.path_join("maps/%s.map.json" % map_id))
	return base_file(str(path).trim_prefix(root + "/"))


## `map_events()` as written on disk (see `map_props_base()`).
func map_events_base(map_id: String) -> Array:
	var e := map_entry(map_id)
	var path: String = e.get("events", root.path_join("maps/%s.events.json" % map_id))
	return base_file(str(path).trim_prefix(root + "/")).get("events", [])


## `map_index` as written on disk (see `map_props_base()`): the map tree and the index saves.
func map_index_base() -> Dictionary:
	var f := base_file("map_index.json")
	if f.is_empty():
		return map_index
	return f


## Rows for the editors' pickers: the file's rows (matching what the editor shows) plus any row
## that only exists in memory, added but not saved yet.
func editor_rows(rel: String, key: String, merged: Array) -> Array:
	var out: Array = []
	var seen := {}
	for r in base_file(rel).get(key, []):
		if r is Dictionary and r.has("id"):
			out.append(r)
			seen[str(r.id)] = true
	for r in merged:
		if r is Dictionary and r.has("id") and not seen.has(str(r.id)):
			out.append(r)
	return out


func invalidate_map(map_id: String) -> void:
	_props_cache.erase(map_id)
	_events_cache.erase(map_id)
	var e := map_entry(map_id)
	if not e.is_empty():
		for key in ["properties", "events"]:
			var p: String = e.get(key, "")
			if p != "":
				forget_base_file(str(p).trim_prefix(root + "/"))


func map_size(map_id: String) -> Vector2i:
	var p := map_props(map_id)
	return Vector2i(int(p.get("width", 20)), int(p.get("height", 15)))


func cell_in_map(map_id: String, pos: Variant) -> bool:
	if not maps.has(map_id) or not (pos is Array) or pos.size() != 2:
		return false
	var s := map_size(map_id)
	return int(pos[0]) >= 0 and int(pos[1]) >= 0 and int(pos[0]) < s.x and int(pos[1]) < s.y


func tile_size() -> int:
	return int(profile.get("tile_size", 16))


var _move_speeds_key: Array = []
var _move_speeds: Array = []


## Tiles per second for RPG Maker's movement speeds 1..6: the project's own table (six numbers
## under "move_speeds" in the project's profile.json) or, without one, the scale of the
## profile's RPG Maker (RPGProfile.move_speeds), so a cutscene timed with speed 3 takes as
## long as it does there.
func move_speeds() -> Array:
	var own: Variant = profile.get("move_speeds")
	var key := [str(profile.get("profile", RPGProfile.DEFAULT_PROFILE)), own]
	if _move_speeds.is_empty() or key != _move_speeds_key:
		_move_speeds_key = key.duplicate(true)
		if RPGProfile.valid_move_speeds(own):
			_move_speeds = (own as Array).duplicate()
		else:
			var p := RPGProfile.load_profile(str(key[0]))
			_move_speeds = (p.move_speeds if p != null else RPGProfile.DEFAULT_MOVE_SPEEDS).duplicate()
	return _move_speeds


## Tiles per second for movement speed `n` (1..6, clamped).
func move_speed(n: int) -> float:
	return float(move_speeds()[clampi(n, 1, 6) - 1])


func scene_setting(key: String, fallback: String) -> String:
	var scenes: Dictionary = project.get("scenes", {})
	var v: String = scenes.get(key, "")
	return v if v != "" else fallback
