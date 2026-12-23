@tool
extends EditorPlugin
## Companion plugin that gives RPG Kit its second main tab, "Database" (enabled automatically by
## the RPG Kit plugin). The screen itself lives in addons/rpg/editor/database/.

const SCREEN := "res://addons/rpg/editor/database/rpg_database_screen.gd"
const Screens := preload("res://addons/rpg/editor/rpg_main_screens.gd")

var screen: Control
var _tab_on := false


func _enter_tree() -> void:
	if ResourceLoader.exists(SCREEN):
		screen = load(SCREEN).new()
	else:
		var l := Label.new()
		l.text = "The Database screen is not installed."
		screen = l
	screen.name = "Database"
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	EditorInterface.get_editor_main_screen().add_child(screen)
	if screen.has_method("setup"):
		screen.setup(self)
	if "battle_test" in screen:
		screen.battle_test = _battle_test
	Screens.register("Database", screen)
	screen.visible = false
	# Godot 4.8 shows and hides the dock the screen lives in instead of calling _make_visible, and
	# it only ever sets the screen visible, never back, so both nodes have to be watched.
	screen.visibility_changed.connect(_on_tab_visibility)
	screen.get_parent().visibility_changed.connect(_on_tab_visibility)


func _exit_tree() -> void:
	Screens.unregister("Database")
	if screen != null:
		var dock: Node = screen.get_parent()
		if is_instance_valid(dock) and dock.visibility_changed.is_connected(_on_tab_visibility):
			dock.visibility_changed.disconnect(_on_tab_visibility)
	if screen:
		screen.queue_free()
	if ResourceLoader.exists("res://addons/rpg/editor/rpg_maker_view.gd"):
		var mv: Script = load("res://addons/rpg/editor/rpg_maker_view.gd")
		mv.shared().apply_now("Database", false)
		mv.release()


## Unsaved Database tabs: their names (and "System" for unsaved System edits).
func _unsaved_tabs() -> PackedStringArray:
	var out := PackedStringArray()
	if screen == null or not screen.has_method("dirty_tabs"):
		return out
	for t in screen.dirty_tabs():
		out.append(str(t.get("title") if t.get("title") != null else t.name).trim_suffix(" *"))
	var sys: Variant = screen.get("_system_edits")
	if sys is Dictionary and not sys.is_empty():
		out.append("System")
	return out


## Godot asks about these before quitting or closing the project; "Save" calls _save_external_data.
func _get_unsaved_status(for_scene: String) -> String:
	if for_scene != "":
		return ""
	var tabs := _unsaved_tabs()
	if tabs.is_empty():
		return ""
	return "Save changes to the RPG Database (%s) before closing?" % ", ".join(tabs)


## Godot's Save (Ctrl+S on a scene, Save & Quit, running the game) saves unsaved Database tabs too.
func _save_external_data() -> void:
	if not _unsaved_tabs().is_empty() and screen.has_method("save_all"):
		screen.save_all()


func _has_main_screen() -> bool:
	return true


## The editor tells a plugin when its main screen is shown (4.7 calls this; 4.8 gives every main
## screen its own dock and calls nothing, see _on_tab_visibility).
func _make_visible(visible: bool) -> void:
	if screen:
		screen.visible = visible
	_tab_changed(visible)


## The Database tab came on screen or left it: pick up what the RPG tab may have saved, and tell
## the maker view. The callback and the signals can both fire for one change, so repeats are
## dropped.
func _tab_changed(on: bool) -> void:
	if on == _tab_on:
		return
	_tab_on = on
	if on and screen != null and screen.has_method("check_disk_changes"):
		screen.check_disk_changes.call_deferred()
	if ResourceLoader.exists("res://addons/rpg/editor/rpg_maker_view.gd"):
		load("res://addons/rpg/editor/rpg_maker_view.gd").shared().tab_visible("Database", on)


## Whether the screen is really on display is is_visible_in_tree(): a hidden dock keeps its child
## visible, and a shown one flips the child first.
func _on_tab_visibility() -> void:
	if screen != null:
		_tab_changed(screen.is_visible_in_tree())


func _get_plugin_name() -> String:
	return RPGI18n.T("Database")


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon("Database", "EditorIcons") if EditorInterface.get_editor_theme().has_icon("Database", "EditorIcons") else EditorInterface.get_editor_theme().get_icon("ResourcePreloader", "EditorIcons")


## Battle test from the Enemy groups tab: starts the game straight into the fight.
func _battle_test(troop_id: String) -> void:
	RPGJson.save_file("user://rpg_playtest.json", {"battle_test": troop_id})
	EditorInterface.play_main_scene()
