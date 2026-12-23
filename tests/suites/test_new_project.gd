extends "res://tests/rpg_test_case.gd"

const NewProject := preload("res://addons/rpg/editor/project/rpg_new_project.gd")
const ROOT := "user://new_project_menu_test"


func before_each() -> void:
	_remove_test_folder(ROOT)


func after_each() -> void:
	_remove_test_folder(ROOT)


func test_new_project_menu_opens_a_dialog_with_an_existing_game() -> void:
	var screen := RPGMainScreen.new()
	screen.setup(null)
	tree.root.add_child(screen)
	await frames(2)
	var current_root := screen.data.root
	var current_map := screen.current_map
	var original := FileAccess.get_file_as_string("res://rpg/project.json")
	# Use the same signal as selecting the menu item, rather than calling the dialog directly.
	screen._menus.Project.id_pressed.emit(RPGMainScreen.M_NEW_PROJECT)
	await frames(1)
	var dialog: ConfirmationDialog
	for child in screen.get_children():
		if child is ConfirmationDialog and child.title == "New RPG project":
			dialog = child
	assert_true(dialog != null, "New project opens a visible dialog even with the sample loaded")
	if dialog != null:
		assert_true(dialog.visible)
		assert_true(dialog.size.y < 600, "the project form fits on screen: %s" % dialog.size)
		dialog.folder_edit.text = ProjectSettings.globalize_path(ROOT)
		dialog.name_edit.text = "Moon Quest"
		dialog.style_pick.select(1)
		dialog.open_check.button_pressed = false
		dialog.confirmed.emit()
		assert_true(FileAccess.file_exists(ROOT + "/project.godot"), dialog.message.text)
		assert_true(screen.status.text.contains("Created"), screen.status.text)
	assert_eq(screen.data.root, current_root, "the open project's data is kept")
	assert_eq(screen.current_map, current_map, "the open map is kept")
	assert_eq(FileAccess.get_file_as_string("res://rpg/project.json"), original)
	screen.free()


func test_generated_project_has_portable_paths_and_its_own_settings() -> void:
	var original := FileAccess.get_file_as_string("res://project.godot")
	var result := NewProject.create(ROOT, "Moon Quest", "vx")
	assert_eq(result.error, OK, str(result.messages))
	var config := ConfigFile.new()
	assert_eq(config.load(ROOT + "/project.godot"), OK)
	assert_eq(config.get_value("application", "config/name"), "Moon Quest")
	assert_eq(config.get_value("display", "window/size/viewport_width"), 544)
	assert_eq(config.get_value("display", "window/size/viewport_height"), 416)
	assert_eq(config.get_value("application", "run/main_scene"), "res://addons/rpg/runtime/game.tscn")
	assert_eq(config.get_value("autoload", "RPG"), "*res://addons/rpg/runtime/rpg_service.gd")
	assert_eq(config.get_value("editor_plugins", "enabled").size(), 2)
	var vi := Engine.get_version_info()
	assert_eq(str(config.get_value("application", "config/features")[0]), "%d.%d" % [int(vi.major), int(vi.minor)], "the project is stamped with the engine that made it, so it needs no upgrade")
	assert_false(bool(config.get_value("display", "window/size/enable_toggle_fullscreen_shortcut", true)), "the engine's own full screen shortcut stays off: the game handles Alt+Enter and F4 itself")
	var data := RPGProjectData.open(ROOT + "/rpg")
	assert_eq(data.project.name, "Moon Quest")
	assert_eq(str(data.project.fallback_locale), RPGI18n.default_locale(), "new projects start in the registry default language")
	assert_false(data.project.has("ui_locale"), "the old field name is not written any more")
	assert_false(data.project.has("ui_base"), "the default 320x240 canvas needs no ui_base field")
	assert_eq(data.profile.profile, "vx")
	assert_false(data.project.has("extensions_root"), "extensions use the new project's default folder")
	assert_eq(data.maps.keys(), ["start"], "sample maps are not copied")
	assert_eq(data.map_scene_path("start"), "res://rpg/maps/start.tscn")
	assert_eq(data.map_entry("start").properties, "res://rpg/maps/start.map.json")
	assert_eq(data.map_entry("start").events, "res://rpg/maps/start.events.json")
	for path in ["addons/rpg/plugin.cfg", "addons/rpg/runtime/game.tscn", "addons/rpg_database/plugin.cfg", "assets/starter/ChipSet/town.png", "extensions/project/manifest.json"]:
		assert_true(FileAccess.file_exists(ROOT.path_join(path)), path)
	assert_false(DirAccess.dir_exists_absolute(ROOT + "/.godot"), "generated caches are not copied")
	assert_false(DirAccess.dir_exists_absolute(ROOT + "/tests"), "development files are not copied")
	assert_eq(FileAccess.get_file_as_string("res://project.godot"), original, "current settings are untouched")


func test_godot_style_matches_mv_profile_with_a_1280x720_screen() -> void:
	assert_true(RPGProjectTemplate.STYLES.has("godot"), "godot is a project style")
	var st: Dictionary = RPGProjectTemplate.STYLES["godot"]
	assert_eq(st.screen, Vector2i(1280, 720), "godot screen")
	assert_eq(st.tile_size, 48, "godot tile size")
	var p := RPGProfile.load_profile("godot")
	assert_true(p != null, "godot profile descriptor exists")
	assert_eq(p.status, "supported")
	assert_eq(p.tile_size, 48)
	assert_eq(p.sheet("faceset").cell, [144, 144], "MV sheet sizes")
	var result := NewProject.create(ROOT, "Godot Quest", "godot")
	assert_eq(result.error, OK, str(result.messages))
	var config := ConfigFile.new()
	assert_eq(config.load(ROOT + "/project.godot"), OK)
	assert_eq(config.get_value("display", "window/size/viewport_width"), 1280)
	assert_eq(config.get_value("display", "window/size/viewport_height"), 720)
	var data := RPGProjectData.open(ROOT + "/rpg")
	assert_eq(data.profile.profile, "godot")
	assert_eq(data.tile_size(), 48)
	assert_eq(RPGIcons.default_sheet("godot"), RPGIcons.default_sheet("mv"), "same icon sheet as MV")
	assert_eq(str(data.project.get("scenes", {}).get("title", "")), "res://addons/rpg/runtime/ui/godot/title_screen.gd", "godot uses the native HD title screen")
	assert_eq(str(data.project.get("scenes", {}).get("options", "")), "res://addons/rpg/runtime/ui/godot/options_screen.gd", "godot uses the native HD options screen")
	var hd_scenes := {
		"title": "res://addons/rpg/runtime/ui/godot/title_screen.gd",
		"options": "res://addons/rpg/runtime/ui/godot/options_screen.gd",
		"game_over": "res://addons/rpg/runtime/ui/godot/game_over.gd",
		"debug": "res://addons/rpg/runtime/ui/godot/debug_screen.gd",
		"save": "res://addons/rpg/runtime/ui/godot/save_screen.gd",
		"shop": "res://addons/rpg/runtime/ui/godot/shop_screen.gd",
		"name_input": "res://addons/rpg/runtime/ui/godot/name_input.gd",
		"menu": "res://addons/rpg/runtime/ui/godot/main_menu.gd",
		"battle": "res://addons/rpg/runtime/ui/battle/godot_battle_scene.gd",
		"message_box": "res://addons/rpg/runtime/ui/godot/rpg_message_box.gd",
	}
	for key in hd_scenes:
		assert_eq(str(data.project.get("scenes", {}).get(key, "")), hd_scenes[key], "godot uses the native HD %s screen" % key)
	var ui: Dictionary = data.system.get("ui", {})
	assert_eq(ui.get("font_size"), 26, "godot default font size")
	assert_eq(ui.get("small_font_size"), 18, "godot default small font size: 7 would be unreadable at 1280x720")
	assert_eq(ui.get("row"), 44, "godot default row height")
	assert_eq(str(data.project.get("ui_base", "")), "viewport", "the HD screens are laid out at the viewport")
	assert_eq(str(data.system.get("default_battle_scene", "")), "res://addons/rpg/runtime/ui/battle/godot_battle_scene.gd", "godot default battle scene is the HD one (it overrides scenes.battle)")


## One language choice sets the interface language and the starter data: the chosen language is
## written into the project's own files, and the project ships no locales/ folder.
func test_new_project_uses_the_chosen_language() -> void:
	var result := NewProject.create(ROOT, "Locale Quest", "rm2k", "en")
	assert_eq(result.error, OK, str(result.messages))
	var data := RPGProjectData.open(ROOT + "/rpg")
	assert_eq(str(data.project.fallback_locale), "en")
	assert_false(data.project.has("content_locale"), "there is no content language setting")
	assert_eq(str(data.record("actors", "hero").get("name", "")), "Alex", "the starter data is in the chosen language")
	assert_eq(str(data.map_entry("start").get("name", "")), "Start")
	# Tests build the project under user://, where map_index's res:// property paths do not resolve,
	# so the props are read through the relative path the game uses for its own project.
	assert_eq(str(data._read("maps/start.map.json", {}).get("display_name", "")), "Start", "the name shown when a map starts")
	assert_true(str(data.project.get("instance_id", "")) != "", "a new project gets its own save/options id")
	assert_false(DirAccess.dir_exists_absolute(ROOT + "/rpg/locales"), "a new project ships one language, no overlay folder")
	var en_instance := str(data.project.get("instance_id", ""))
	_remove_test_folder(ROOT)
	var zh := NewProject.create(ROOT, "中文任务", "rm2k", "zh-CN")
	assert_eq(zh.error, OK, str(zh.messages))
	var zh_data := RPGProjectData.open(ROOT + "/rpg")
	assert_eq(str(zh_data.project.fallback_locale), "zh_CN", "spelling variants store the registered code")
	assert_eq(str(zh_data.record("actors", "hero").get("name", "")), "亚历克斯", "the starter data follows the choice")
	assert_eq(str(zh_data.record("items", "potion").get("name", "")), "治疗药水")
	assert_eq(str(zh_data.record("items", "potion").get("price", 0)), "50", "only text is translated")
	assert_eq(str(zh_data.map_entry("start").get("name", "")), "起始", "the first map is named in the chosen language")
	assert_eq(str(zh_data._read("maps/start.map.json", {}).get("display_name", "")), "起始", "the game shows the same name")
	assert_true(str(zh_data.project.get("instance_id", "")) != en_instance, "each project gets its own id")
	assert_eq(str(zh_data.term("new_game")), "开始游戏", "menu terms are translated too")
	# The chosen language is written in the files themselves, so the editors and the game read it
	# from the same place and there is nothing else to switch to.
	assert_eq(str(zh_data.base_file("database/actors.json").get("records", [])[0].get("name", "")), "亚历克斯",
		"the database editor reads the chosen language from the file")
	assert_false(DirAccess.dir_exists_absolute(ROOT + "/rpg/locales"), "no overlay folder is generated")


func test_nonempty_destinations_and_invalid_inputs_are_refused() -> void:
	assert_true(NewProject.destination_error(ROOT, "  ") != "")
	assert_true(NewProject.destination_error("", "Quest") != "")
	assert_true(NewProject.destination_error("relative/folder", "Quest") != "")
	assert_true(NewProject.destination_error("res://", "Quest") != "")
	assert_true(NewProject.destination_error("res://nested_project", "Quest") != "")
	DirAccess.make_dir_recursive_absolute(ROOT)
	var file := FileAccess.open(ROOT + "/.keep", FileAccess.WRITE)
	file.store_string("keep me")
	file.close()
	var result := NewProject.create(ROOT, "Quest")
	assert_ne(result.error, OK)
	assert_eq(FileAccess.get_file_as_string(ROOT + "/.keep"), "keep me")
	assert_false(FileAccess.file_exists(ROOT + "/project.godot"))
	DirAccess.remove_absolute(ROOT + "/.keep")
	DirAccess.make_dir_recursive_absolute(ROOT + "/empty_subfolder")
	assert_ne(NewProject.create(ROOT, "Quest").error, OK, "folders count as occupied too")


func _remove_test_folder(path: String) -> void:
	# Only delete within this suite's fixed user-data folder.
	assert_true(path == ROOT or path.begins_with(ROOT + "/"))
	if path != ROOT and not path.begins_with(ROOT + "/"):
		return
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.include_hidden = true
	for file in dir.get_files():
		dir.remove(file)
	for sub in dir.get_directories():
		_remove_test_folder(path.path_join(sub))
	DirAccess.remove_absolute(path)
