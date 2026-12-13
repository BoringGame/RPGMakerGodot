extends "res://tests/rpg_test_case.gd"
## Phase 1 localization: the Chinese UI font, the English-source text table used by the
## editor main screen, and the translated game terms used by the runtime.

const TABLE_PATH := "res://addons/rpg/i18n/zh_CN.json"
const Env := preload("res://tests/rpg_test_env.gd")


func after_each() -> void:
	RPGI18n.pin_language("en")


func test_locale_registry_is_shipped() -> void:
	assert_has(RPGI18n.locales(), "en")
	assert_has(RPGI18n.locales(), "zh_CN")
	assert_eq(RPGI18n.locale_name("zh_CN"), "简体中文")
	assert_eq(RPGI18n.locale_name("en"), "English")
	assert_eq(RPGI18n.default_locale(), "zh_CN")
	assert_eq(RPGI18n.source_locale(), "en")
	assert_eq(RPGI18n.table_path("zh_CN"), TABLE_PATH)
	assert_eq(RPGI18n.table_path("en"), "", "English is the source language and needs no table")
	assert_true(RPGI18n.has_table("zh_CN"))
	assert_false(RPGI18n.has_table("en"))


func test_unknown_or_variant_locale_resolves_to_a_registered_code() -> void:
	RPGI18n.pin_language("zh-CN")
	assert_eq(RPGI18n.language(), "zh_CN", "spelling variants resolve to the registered code")
	assert_eq(RPGI18n.T("Overlays"), "叠加显示")
	RPGI18n.pin_language("klingon")
	assert_eq(RPGI18n.language(), "zh_CN", "an unknown code falls back to the registry default")
	RPGI18n.pin_language("en")


func test_project_fallback_locale_reads_the_new_field_and_the_old_name() -> void:
	assert_eq(RPGI18n.project_fallback({"fallback_locale": "en"}), "en")
	assert_eq(RPGI18n.project_fallback({"ui_locale": "en"}), "en", "projects made before the rename still work")
	assert_eq(RPGI18n.project_fallback({"fallback_locale": "zh_CN", "ui_locale": "en"}), "zh_CN", "the new field wins")
	assert_eq(RPGI18n.project_fallback({}), RPGI18n.default_locale(), "no field: the registry default")


func test_editor_language_picks_the_kit_table() -> void:
	assert_eq(RPGI18n.for_editor("zh_CN"), "zh_CN", "Godot's Chinese editor gets the Chinese kit")
	assert_eq(RPGI18n.for_editor("en"), "en")
	assert_eq(RPGI18n.for_editor("zh-CN"), "zh_CN", "spelling variants still match")
	assert_eq(RPGI18n.for_editor("zh_Hans"), "zh_CN", "Godot reports CJK editor languages at language level")
	assert_eq(RPGI18n.for_editor("zh_Hant"), "zh_CN", "the only Chinese table is simplified, still better than English")
	assert_eq(RPGI18n.for_editor("en_US"), "en")
	assert_eq(RPGI18n.for_editor("ja"), "en", "a language the kit has no table for shows English, not Chinese")
	assert_eq(RPGI18n.for_editor(""), "", "no editor language: the caller falls back to fallback_locale")


func test_switching_language_reloads_the_table() -> void:
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.T("Overlays"), "Overlays")
	RPGI18n.pin_language("zh_CN")
	assert_eq(RPGI18n.T("Overlays"), "叠加显示")
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.T("Overlays"), "Overlays", "switching back drops the loaded table")


func test_text_table_is_shipped_and_translated() -> void:
	assert_true(FileAccess.file_exists(TABLE_PATH), "the generated table is in the addon")
	RPGI18n.pin_language("zh_CN")
	assert_eq(RPGI18n.T("Overlays"), "叠加显示")
	assert_eq(RPGI18n.T("No map open"), "未打开地图")
	assert_eq(RPGI18n.T("Pencil"), "铅笔")
	assert_eq(RPGI18n.T("Event search..."), "事件搜索...")
	assert_eq(RPGI18n.TF("Saved %s", ["town"]), "已保存 town")
	assert_eq(RPGI18n.T("A string the table does not know"), "A string the table does not know",
		"unknown text falls back to the source")


func test_command_option_labels_and_summaries_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	# Dropdown labels in the command editor come from T(capitalised option value).
	assert_eq(RPGI18n.T("Increase"), "增加")
	assert_eq(RPGI18n.T("Decrease"), "减少")
	assert_eq(RPGI18n.T("Region Id"), "区域 ID")
	assert_eq(RPGI18n.T("Light Bulb"), "灯泡")
	# The same enum values appear in command summaries, in lower case.
	assert_eq(RPGI18n.T("increase"), "增加")
	var script := load("res://addons/rpg/runtime/commands/change_gold.gd")
	var cmd: Object = script.new()
	assert_eq(RPGI18n.TS(cmd.summary({"operation": "increase", "amount": 100})), "更改金币：增加 100")
	assert_eq(RPGI18n.TS(cmd.summary({"operation": "decrease", "amount": 50})), "更改金币：减少 50")
	# Fixed words inside summaries (after the colon) are translated too; values are not.
	var transfer: Object = load("res://addons/rpg/runtime/commands/transfer_player.gd").new()
	var targs := {"to": {"map": "town", "position": [3, 4]}, "facing": "right"}
	assert_eq(RPGI18n.TS(transfer.summary(targs)), "传送玩家：town (3, 4), 朝向 右")
	targs.facing = "keep"
	assert_eq(RPGI18n.TS(transfer.summary(targs)), "传送玩家：town (3, 4)")
	var battle: Object = load("res://addons/rpg/runtime/commands/abort_battle.gd").new()
	assert_eq(RPGI18n.TS(battle.summary({"result": "win"})), "结束战斗：胜")
	RPGI18n.pin_language("en")
	assert_eq(cmd.summary({"operation": "increase", "amount": 100}), "Change Gold: increase 100")


func test_english_mode_keeps_the_source_labels() -> void:
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.T("Overlays"), "Overlays")
	assert_eq(RPGI18n.TF("Saved %s", ["town"]), "Saved town")


func test_ui_font_covers_chinese() -> void:
	var font := RPGUI.default_ui_font()
	assert_true(font != null, "the UI font file is shipped")
	if font != null:
		assert_true(font.has_char("中".unicode_at(0)), "the font has Chinese glyphs")
		assert_true(font.has_char("！".unicode_at(0)), "the font has full-width punctuation")


func test_editor_main_screen_is_chinese() -> void:
	RPGI18n.pin_language("zh_CN")
	var screen := RPGMainScreen.new()
	screen.setup(null)
	tree.root.add_child(screen)
	var titles: Array[String] = []
	for c in screen.menubar.get_children():
		titles.append(str(c.name))
	assert_has(titles, "项目")
	assert_has(titles, "模式")
	assert_has(titles, "工具")
	assert_eq(screen.layer_option.get_item_text(0), "自动图层")
	assert_eq(screen.mode_buttons["map"].tooltip_text, "地图模式：绘制图块（F5）")
	var project_menu: PopupMenu = screen._menus["Project"]
	var items: Array[String] = []
	for i in project_menu.item_count:
		items.append(project_menu.get_item_text(i))
	assert_has(items, "新建工程...")
	assert_has(items, "保存地图")
	assert_true(screen.status.text.contains("（town）"), "the status bar uses Chinese brackets: %s" % screen.status.text)
	screen.queue_free()
	await tree.process_frame


func test_runtime_screens_are_chinese() -> void:
	RPGI18n.pin_language("zh_CN")
	var env = Env.create(tree, "res://rpg")
	var options: Node = env.rpg.ui.open_scene(env.rpg.ui.scene_path("options"))
	await frames(2)
	var option_text: Array[String] = []
	for it in options.list.items:
		option_text.append(str(it.text))
	assert_has(option_text, "音乐音量")
	assert_has(option_text, "文字速度")
	assert_has(option_text, "完成")

	var name: Node = env.rpg.ui.open_scene(env.rpg.ui.scene_path("name_input"))
	name.start({"actor": "hero"})
	await frames(1)
	assert_true(name._title.text.contains("的名字"), name._title.text)
	assert_true(name._hint.text.contains("选择"), name._hint.text)

	var shop: Node = env.rpg.ui.open_scene(env.rpg.ui.scene_path("shop"))
	shop.start({"goods": [{"kind": "items", "id": "potion"}], "buy_only": true}, {"rpg": env.rpg})
	await frames(1)
	assert_eq(shop.message.text, "欢迎！需要什么？")
	assert_has(shop.commands.items.map(func(it): return str(it.text)), "购买")

	var over: Node = env.rpg.ui.open_scene(env.rpg.ui.scene_path("game_over"))
	await frames(1)
	assert_eq(over._hint.text, "按任意键")
	await env.destroy()


func test_game_terms_are_chinese() -> void:
	var data := RPGProjectData.open("res://rpg")
	assert_eq(data.term("new_game", ""), "开始游戏")
	assert_eq(data.term("attack", ""), "攻击")
	assert_eq(data.term("battle_attack", ""), "%1 发起攻击！")
	assert_eq(data.term("battle_buff_back", ""), "%1 的 %2 恢复了正常！")
	assert_eq(data.term("inn_1", ""), "欢迎！每晚 %1 \\G。要住下吗？")


func test_phase2_screens_use_the_table() -> void:
	RPGI18n.pin_language("zh_CN")
	# Map properties and tile settings dialogs.
	assert_eq(RPGI18n.T("Tile settings"), "图块设置")
	assert_eq(RPGI18n.TF("Map properties: %s", ["town"]), "地图属性：town")
	assert_eq(RPGI18n.T("Plugin fields"), "插件字段")
	assert_eq(RPGI18n.T("Autotile"), "自动图块")
	# Database tab labels, form fields and buttons.
	assert_eq(RPGI18n.T("Battle test"), "战斗测试")
	assert_eq(RPGI18n.T("Switches and variables"), "开关与变量")
	assert_eq(RPGI18n.T("Trigger"), "触发条件")
	assert_eq(RPGI18n.T("Autorun"), "自动运行")
	assert_eq(RPGI18n.T("Experience curve"), "经验曲线")
	assert_eq(RPGI18n.T("Rename entry ID…"), "重命名条目 ID……")
	# Event editor chrome and command summaries.
	assert_eq(RPGI18n.T("Insert command"), "插入命令")
	assert_eq(RPGI18n.T("Show Text"), "显示文本")
	assert_eq(RPGI18n.T("Set Move Route"), "设置移动路线")
	assert_eq(RPGI18n.TS("Text: hello"), "文本：hello", "summary prefixes are translated, values are not")
	assert_eq(RPGI18n.TS("Erase Event"), "删除事件")
	# Sentence-style summaries use the pattern table (command files stay English).
	assert_eq(RPGI18n.TS("Switch 3 = ON"), "开关 3 = ON")
	assert_eq(RPGI18n.TS("Variable [10] == 3"), "变量 [10] == 3")
	assert_eq(RPGI18n.TS("Self Switch A of ev1 is ON"), "独立开关 A（ev1）为 ON")
	assert_eq(RPGI18n.TS("Party has [potion]x2"), "队伍拥有 [potion]x2")
	assert_eq(RPGI18n.TS("Gold >= 100"), "金币 >= 100")
	assert_eq(RPGI18n.TS("Timer 2: Start"), "计时器 2：开始")
	assert_eq(RPGI18n.TS("Fade In (0.5 s)"), "画面淡入（0.5 秒）")
	assert_eq(RPGI18n.TS("Event Location: ev1 to (5, 3)"), "事件位置：ev1 →（5, 3）")
	assert_eq(RPGI18n.TS("This event was started by player"), "此事件由 player 启动")
	assert_eq(RPGI18n.TS("Enemy #2 HP == 50%"), "敌人 #2 HP == 50%")
	assert_eq(RPGI18n.TS("// Bob is facing down"), "// Bob is facing down", "comment text is not rewritten")
	# Tools window and extension settings.
	assert_eq(RPGI18n.T("RPG Tools"), "RPG 工具")
	assert_eq(RPGI18n.T("Bestiary"), "敌人图鉴")
	assert_eq(RPGI18n.T("Save & autosave plus"), "存档与自动存档增强")
	# Dialog validation and status messages returned through T()/TF().
	assert_eq(RPGI18n.T("Give your game a name first."), "请先为你的游戏起个名字。")
	assert_eq(RPGI18n.T("That folder is not empty. Choose a new or empty folder."), "该文件夹非空。请选择新建或空的文件夹。")
	assert_eq(RPGI18n.TF("Cannot copy %s into the new project.", ["kit"]), "无法将 kit 复制到新工程。")
	assert_eq(RPGI18n.TF("The map is now %d×%d cells: saving asks you to review the size change first.", [20, 15]), "地图现在是 20×15 格：保存时会先请你确认这次尺寸变更。")
	assert_eq(RPGI18n.T("Type a Map ID (lowercase letters, digits and _, e.g. town_inn)."), "输入地图 ID（小写字母、数字和下划线，例如 town_inn）。")
	assert_eq(RPGI18n.T("No project is open."), "未打开 RPG 工程。")
	assert_eq(RPGI18n.T("Nothing to import."), "没有可导入的内容。")
	assert_eq(RPGI18n.TF("Quick event: %s", ["Door"]), "快速事件：Door")
	# Inn Yes/No choices and the Show Choices default options go through T().
	assert_eq(RPGI18n.T("Yes"), "是")
	assert_eq(RPGI18n.T("No"), "否")


func test_form_condition_and_route_labels_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	# Labels fed to T() from constants in the form builder.
	assert_eq(RPGI18n.T("Game data"), "游戏数据")
	assert_eq(RPGI18n.T("Items held"), "持有物品")
	assert_eq(RPGI18n.T("Direction (2=down 4=left 6=right 8=up)"), "方向（2=下 4=左 6=右 8=上）")
	# Event editor page buttons and condition kinds.
	assert_eq(RPGI18n.T("New page"), "新建页")
	assert_eq(RPGI18n.T("Condition (JSON)"), "条件（JSON）")
	assert_eq(RPGI18n.T("Enemy turns taken"), "敌人已行动回合")
	# New project dialog and route editor.
	assert_eq(RPGI18n.T("New RPG project"), "新建 RPG 工程")
	assert_eq(RPGI18n.TF("%s (%d×%d)", ["MV", 816, 624]), "MV（816×624）")
	assert_eq(RPGI18n.TF("Move %s", ["下"]), "移动 下")
	assert_eq(RPGI18n.T("Through ON"), "穿透开")
	RPGI18n.pin_language("en")


func test_quick_event_and_core_error_messages_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	# Quick event dialog validation, shown in its message line.
	assert_eq(RPGI18n.TF("Please answer \"%s\".", ["位置"]), "请填写“位置”。")
	assert_eq(RPGI18n.TF("\"%s\" must be a whole number.", ["价格"]), "“价格”必须是整数。")
	# Field names in quick-event templates are translated before being inserted.
	assert_eq(RPGI18n.T("Where does it lead?"), "通向哪里？")
	assert_eq(RPGI18n.T("Price for one night"), "住一晚的价格")
	assert_eq(RPGI18n.TF("Please answer \"%s\".", [RPGI18n.T("Where does it lead?")]), "请填写“通向哪里？”。")
	# Command validation messages and their field-name arguments.
	assert_eq(RPGI18n.TF("'%s' must be a number.", [RPGI18n.T("Price for one night")]), "“住一晚的价格”必须是数字。")
	assert_eq(RPGI18n.TF("The asset pack has no sound for '%s'. Please choose one.", ["door_open"]), "素材包中没有“door_open”的音效。请选择一个。")
	# Other core validation errors that reach editor dialogs.
	assert_eq(RPGI18n.TF("File not found: %s", ["a.png"]), "找不到文件：a.png")
	assert_eq(RPGI18n.T("formula is empty"), "公式为空")
	assert_eq(RPGI18n.TF("column %d: %s", [3, "bad"]), "第 3 列：bad")
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.T("New page"), "New page", "English source is still available")


func test_record_schema_choice_options_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	# The New variable dialog shows option values capitalized through T() (no option_labels).
	assert_eq(RPGI18n.T("Int"), "整数")
	assert_eq(RPGI18n.T("Float"), "浮点数")
	assert_eq(RPGI18n.T("Bool"), "布尔值")
	assert_eq(RPGI18n.T("String"), "字符串")
	var fields: Array = RPGRecordSchemas.fields_for("variables")
	var matches := fields.filter(func(f): return str(f.get("key", "")) == "type")
	assert_eq(matches.size(), 1, "variables tab has one Type field")
	var type_field: Dictionary = matches[0]
	assert_false(type_field.has("option_labels"), "variable type relies on capitalized options")
	for opt in type_field.get("options", []):
		var shown := str(opt).capitalize()
		assert_ne(RPGI18n.T(shown), shown, "variable type option %s must be translated" % shown)
	# Other helper-built dropdowns that used to fall back to English.
	for label in ["Once per battle", "Attack enemy", "Action end"]:
		assert_ne(RPGI18n.T(label), label, "%s must be translated" % label)
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.T("Int"), "Int", "English source is still available")


func test_delete_confirmation_sentences_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	assert_eq(RPGI18n.T("\nNothing in the project refers to it."), "\n工程中没有引用它。")
	assert_eq(
		RPGI18n.TF("\n\nIt is used in %d place(s): %s.\nThose references will show as problems until you change them.", [2, "a.json"]),
		"\n\n它在 2 处被使用：a.json。\n在更改它们之前，这些引用会显示为问题。"
	)
	assert_eq(RPGI18n.T(" (copy)"), "（副本）")
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.T("\nNothing in the project refers to it."), "\nNothing in the project refers to it.")


func test_map_editor_database_and_route_labels_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	# Map properties > Encounters > override battle start chances.
	for k in ["initiative", "back_attack", "surround", "pincer"]:
		var shown: String = str(k).capitalize()
		assert_ne(RPGI18n.T(shown), shown, "%s must be translated" % shown)
	assert_eq(RPGI18n.T("Back Attack"), "背后攻击")
	# Database tabs and the troop editor canvas.
	assert_eq(RPGI18n.T("Tilesets"), "图块")
	assert_eq(RPGI18n.T("Party windows"), "队伍窗口")
	# "Duplicate" creates a copy with a new ID, not a clipboard copy.
	assert_eq(RPGI18n.T("Duplicate"), "创建副本")
	assert_eq(RPGI18n.T("Copy this record with a new ID"), "创建此记录的副本并生成新 ID")
	# Move route tab titles come from the translated group names.
	var editor := RPGRouteEditor.new()
	tree.root.add_child(editor)
	var tabs: TabContainer = null
	for c in editor.get_children():
		if c is HBoxContainer:
			for c2 in c.get_children():
				if c2 is TabContainer:
					tabs = c2
	assert_true(tabs != null, "route editor has a tab container")
	var titles: Array = []
	for i in tabs.get_tab_count():
		titles.append(tabs.get_tab_title(i))
	assert_true(titles.has("移动") and titles.has("回合") and titles.has("其他"), str(titles))
	editor.queue_free()
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.T("Tilesets"), "Tilesets")


func test_move_route_command_steps_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	assert_eq(RPGCommand.describe_route_step({"turn": "left"}), "转向 左")
	assert_eq(RPGCommand.describe_route_step({"wait": 0.5}), "等待 0.5 秒")
	assert_eq(RPGCommand.describe_route_step({"turn": "toward_player"}), "转向 朝向玩家")
	assert_eq(RPGCommand.describe_route_step({"through": true}), "穿透 开")
	var cmd: Object = load("res://addons/rpg/runtime/commands/move_route.gd").new()
	var args := {"target": "player", "steps": [{"turn": "left"}, {"wait": 0.5}]}
	assert_eq(RPGI18n.TS(str(cmd.summary(args))), "移动路线：player: 转向 左, 等待 0.5 秒")
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.TS(str(cmd.summary(args))), "Move Route: player: Turn left, Wait 0.5 s")


func test_fishing_scene_text_is_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	assert_eq(RPGI18n.T("Caught one!"), "钓到一条！")
	assert_eq(RPGI18n.T("It got away..."), "让它跑掉了……")
	assert_eq(RPGI18n.TF("Fishing  -  round %d / %d", [1, 3]), "钓鱼  -  第 1 / 3 回合")
	assert_eq(RPGI18n.T("Press OK when the float is in the green zone."), "浮标进入绿色区域时按确认键。")
	assert_eq(RPGI18n.TF("Fish caught: %d", [2]), "钓到的鱼：2")
	assert_eq(RPGI18n.T("Cancel: leave the pond"), "取消：离开池塘")
	# The scene script itself must still load after wiring text through RPGI18n.
	var fishing: Object = load("res://scenes/fishing/fishing.gd").new()
	assert_true(fishing != null)
	fishing.free()
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.TF("Fish caught: %d", [2]), "Fish caught: 2")


func test_animation_sheet_hint_and_battle_animation_labels_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	# The sheet picker gets its empty hint from a schema const; the form builder must T() it.
	var anim_fields: Array = RPGRecordSchemas.fields_for("animations")
	var sheets := anim_fields.filter(func(f): return str(f.get("key", "")) == "sheet")
	assert_eq(sheets.size(), 1, "animations tab has one sheet field")
	var raw_hint := str(sheets[0].get("empty_hint", ""))
	assert_true(RPGI18n.T(raw_hint).contains("还没有动画图集"), raw_hint)
	# Built-in effect labels are built from a template; TF() must substitute the translated value.
	var skill_fields: Array = RPGRecordSchemas.fields_for("skills")
	var anims := skill_fields.filter(func(f): return str(f.get("key", "")) == "animation")
	assert_eq(anims.size(), 1, "skills tab has one battle animation field")
	var labels: Dictionary = anims[0].get("allow_labels", {})
	assert_eq(str(labels.get("hit", "")), "内置：击打")
	assert_eq(str(labels.get("fire", "")), "内置：火焰")
	assert_ne(RPGI18n.T("Entire troop"), "Entire troop")
	RPGI18n.pin_language("en")
	var en_fields: Array = RPGRecordSchemas.fields_for("skills")
	var en_anims := en_fields.filter(func(f): return str(f.get("key", "")) == "animation")
	var en_labels: Dictionary = en_anims[0].get("allow_labels", {})
	assert_eq(str(en_labels.get("hit", "")), "Built-in: hit")


func test_extension_plugin_texts_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	# Manifest UI text is translated at the form/list consumption points.
	for k in ["Can be crafted (Crafting plugin)", "Letter Sounds", "Time of day", "Quest status", "Autosave", "Save automatically to the Auto slot."]:
		assert_ne(RPGI18n.T(k), k, "%s must be translated" % k)
	assert_eq(RPGI18n.T("Letter Sounds"), "文字音效")
	assert_eq(RPGI18n.T("Ingredients"), "材料")
	# Runtime UI shown after the game starts (bestiary, crafting, formation, quests,
	# autosave popups, gauges and the victory results screen).
	for k in ["No entries yet.", "No.%03d", "Defeated %d", "Weak", "Resist", "Drops",
			"Makes %d", "Makes %d %s", "Reserve", "empty", "to reserve", "Rewards: %s",
			"Tracking  (OK: stop)", "OK: track this quest", "(no open objectives)",
			"New quest: %s", "Quest updated: %s", "Quest completed: %s", "Quest failed: %s",
			"Objective complete: %s", "Objective failed: %s", "New objective: %s",
			"Victory!", "LEVEL UP!", "Found", "To next level:", "New skills", "+%d more"]:
		assert_ne(RPGI18n.T(k), k, "%s must be translated" % k)
	assert_eq(RPGI18n.TF("Makes %d %s", [2, "药水"]), "制作 2 个药水")
	assert_eq(RPGI18n.TF("New quest: %s", ["主线"]), "新任务：主线")
	assert_eq(RPGI18n.T("Victory!"), "胜利！")
	assert_eq(RPGI18n.T("LEVEL UP!"), "升级！")
	# Command summaries and errors render in Chinese; enum values are translated too.
	var ql: Object = load("res://addons/rpg/extensions/quests/commands/set_quest_status.gd").new()
	assert_eq(RPGI18n.TS(str(ql.summary({"quest": "q1", "status": "active"}))), "任务 q1：进行中")
	var lg: Object = load("res://addons/rpg/extensions/lighting/commands/set_darkness.gd").new()
	assert_eq(RPGI18n.TS(str(lg.summary({"mode": "off"}))), "黑暗度：本地图关闭")
	var bf: Object = load("res://addons/rpg/extensions/bestiary/commands/reveal_enemy.gd").new()
	assert_eq(RPGI18n.TS(str(bf.summary({"all": true, "level": "seen"}))), "揭示 所有敌人 为 已发现")
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.TS(str(ql.summary({"quest": "q1", "status": "active"}))), "Quest q1: active")
	assert_eq(RPGI18n.T("Ingredients"), "Ingredients")
	assert_eq(RPGI18n.T("Victory!"), "Victory!")


func test_extension_option_rows_render_chinese() -> void:
	RPGI18n.pin_language("zh_CN")
	var letter := {"id": "letter_sounds.enabled", "key": "enabled", "label": "Letter Sounds", "help": "A short sound as message text appears.", "kind": "bool", "default": true}
	var flicker := {"id": "lighting.flicker", "key": "flicker", "label": "Light Flicker", "help": "Torches and lamps that are set to flicker do.", "kind": "bool", "default": false}
	var autosave := {"id": "save_plus.autosave", "key": "autosave", "label": "Autosave", "help": "Save automatically to the Auto slot.", "kind": "bool", "default": true}
	var screen: Object = load("res://addons/rpg/runtime/ui/options_screen.gd").new()
	var letter_item: Dictionary = screen.call("_ext_item", letter)
	var flicker_item: Dictionary = screen.call("_ext_item", flicker)
	var autosave_item: Dictionary = screen.call("_ext_item", autosave)
	assert_eq(str(letter_item.get("text", "")), "文字音效")
	assert_eq(str(flicker_item.get("text", "")), "灯光闪烁")
	assert_eq(str(autosave_item.get("text", "")), "自动存档")
	# The line under the list comes from the same manifest text.
	assert_eq(RPGI18n.T(str(letter.get("help", ""))), "消息文字逐字出现时的短音效。")
	assert_eq(RPGI18n.T(str(flicker.get("help", ""))), "设为闪烁的火把与灯具会闪烁。")
	assert_eq(RPGI18n.T(str(autosave.get("help", ""))), "自动存入“自动存档”位。")
	# Choice rows show translated labels while saving the machine value.
	var corner := {"id": "lighting.clock_corner", "key": "clock_corner", "label": "Clock corner", "kind": "choice", "options": ["top_left"], "option_labels": ["Top left"], "default": "top_left"}
	var corner_item: Dictionary = screen.call("_ext_item", corner)
	assert_eq(str(corner_item.get("text", "")), "时钟角落")
	assert_eq(str(corner_item.get("right", "")), "< 左上 >")
	screen.free()
	RPGI18n.pin_language("en")
	var en_screen: Object = load("res://addons/rpg/runtime/ui/options_screen.gd").new()
	var en_item: Dictionary = en_screen.call("_ext_item", letter)
	var en_corner: Dictionary = en_screen.call("_ext_item", corner)
	assert_eq(str(en_item.get("text", "")), "Letter Sounds")
	assert_eq(str(en_corner.get("right", "")), "< Top left >")
	en_screen.free()


func test_extension_configurable_text_defaults_are_chinese_and_used_verbatim() -> void:
	# Configurable text is DATA: the manifest default is Chinese, and the game shows whatever
	# was filled in the editor verbatim. It must NOT be pushed through RPGI18n.T() at runtime,
	# otherwise an edited value would be silently rewritten.
	var expected := {
		"bestiary": {"menu_label": "敌人图鉴"},
		"party_formation": {"menu_label": "编队"},
		"crafting": {"menu_label": "物品制造"},
		"quests": {"menu_label": "任务"},
		"save_plus": {"toast_text": "已自动存档"},
		"enemy_gauges": {"critical_text": "暴击！", "miss_text": "未命中"},
		"victory_aftermath": {"title": "胜利！", "level_up_text": "升级！"},
	}
	for ext_id in expected:
		var manifest: Dictionary = RPGCommandRegistry.read_manifest(str(ext_id), "res://addons/rpg/extensions")
		assert_false(manifest.is_empty(), "manifest loaded: %s" % ext_id)
		var defaults: Dictionary = RPGCommandRegistry.settings_defaults(manifest)
		for key in expected[ext_id]:
			assert_eq(str(defaults.get(key, "")), str(expected[ext_id][key]), "%s.%s default is Chinese" % [ext_id, key])
	# Quest categories are a configurable list; the default names are Chinese data too.
	var qm: Dictionary = RPGCommandRegistry.read_manifest("quests", "res://addons/rpg/extensions")
	var qd: Dictionary = RPGCommandRegistry.settings_defaults(qm)
	var cats: Array = qd.get("categories", [])
	assert_eq(cats.size(), 2, "two default quest categories")
	assert_eq(str(cats[0].get("name", "")), "主线")
	assert_eq(str(cats[1].get("name", "")), "支线")
	# No runtime code may translate a configured text value with T()/TF().
	var scripts := [
		"res://addons/rpg/extensions/bestiary/bestiary.gd",
		"res://addons/rpg/extensions/party_formation/party_formation.gd",
		"res://addons/rpg/extensions/crafting/crafting.gd",
		"res://addons/rpg/extensions/quests/quests.gd",
		"res://addons/rpg/extensions/save_plus/save_plus.gd",
		"res://addons/rpg/extensions/enemy_gauges/enemy_gauges.gd",
		"res://addons/rpg/extensions/enemy_gauges/damage_popup.gd",
		"res://addons/rpg/extensions/victory_aftermath/aftermath_screen.gd",
	]
	for path in scripts:
		var source := FileAccess.get_file_as_string(path)
		assert_false(source.contains("RPGI18n.T(str(setting("), "%s must not T() its setting()" % path)
		assert_false(source.contains("RPGI18n.T(str(plugin.setting("), "%s must not T() its setting()" % path)
		assert_false(source.contains("RPGI18n.T(str(cfg.get("), "%s must not T() its configured text" % path)


## Validator and runtime error messages are built at the call site with the values already
## filled in, so they go through the template-aware TM() instead of T()/TF().
func test_message_templates_translate_text_built_at_the_call_site() -> void:
	RPGI18n.pin_language("zh_CN")
	assert_eq(RPGI18n.TM("Pick a number from 1 to 8."), "请选择 1 到 8 之间的数字。",
		"an exact row is looked up first")
	assert_eq(RPGI18n.TM("Slot %d is empty." % 3), "存档位 3 为空。",
		"a filled-in template matches the %d row")
	assert_eq(RPGI18n.TM("Unknown game data '%s'." % "gold"), "未知游戏数据“gold”。",
		"a filled-in string placeholder keeps its value")
	assert_eq(RPGI18n.TM("Enemy Appear: enemy #%d is not marked \"Appears later\", so it is already in the battle." % 2),
		"敌人出现：敌人 #2 未标记“稍后出现”，因此已在战斗中。",
		"a message with quotes in it still matches its row")


func test_message_translation_is_skipped_for_english_and_unknown_text() -> void:
	RPGI18n.pin_language("zh_CN")
	assert_eq(RPGI18n.TM("A sentence no row knows about."), "A sentence no row knows about.",
		"unknown text falls back to the source")
	assert_eq(RPGI18n.TM(""), "")
	RPGI18n.pin_language("en")
	assert_eq(RPGI18n.TM("Slot %d is empty." % 4), "Slot 4 is empty.",
		"the source language never translates messages")


func test_runtime_errors_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	assert_eq(RPGResult.error("Slot %d is empty." % 5).message, "存档位 5 为空。",
		"RPGResult.error() translates what the call site built")
	RPGI18n.pin_language("en")
	assert_eq(RPGResult.error("Slot %d is empty." % 5).message, "Slot 5 is empty.")


## The validator hands both the message and the fix hint to TM(), so a Chinese editor sees
## Chinese diagnostics.
func test_validator_diagnostics_are_translated() -> void:
	RPGI18n.pin_language("zh_CN")
	var p := RPGValidator.problem("error", "system.json", "system", "title", "system/title",
		"Every command must be an object with a \"type\".", "Give it a short id, e.g. transform.")
	assert_eq(str(p.get("message", "")), "每条指令都必须是带“type”的对象。", "the message is translated")
	assert_eq(str(p.get("fix_hint", "")), "给它一个短 ID，例如 transform。", "the fix hint is translated")
	RPGI18n.pin_language("en")
	var en := RPGValidator.problem("error", "system.json", "system", "title", "system/title",
		"Every command must be an object with a \"type\".", "")
	assert_eq(str(en.get("message", "")), "Every command must be an object with a \"type\".", "English keeps the source")


# --- the files are the text: no content language, no overlay -----------------------

const CONTENT_ROOT := "user://rpg_content_locale_test/rpg"


func _wipe(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_wipe(path.path_join(sub))
		d.remove(sub)


func _write_json(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	assert_eq(RPGJson.save_file(path, data), OK, "wrote " + path)


func test_the_sample_project_reads_the_files_as_written() -> void:
	var data := RPGProjectData.open("res://rpg")
	assert_eq(str(data.record("actors", "hero").get("name", "")), "亚历克斯")
	var base: Dictionary = RPGJson.load_or("res://rpg/database/actors.json", {})
	var hero := {}
	for r in base.get("records", []):
		if str(r.get("id", "")) == "hero":
			hero = r
	assert_eq(str(hero.get("name", "")), "亚历克斯", "the file is the Chinese text")
	assert_false(data.project.has("content_locale"), "there is no content language setting")


## The editors read and save the files, and the game reads the same text.
func test_editors_see_the_file_and_the_game_follows_their_edits() -> void:
	_wipe("user://rpg_content_locale_test")
	_write_json(CONTENT_ROOT + "/project.json", {"schema_version": 1, "project_id": "t"})
	_write_json(CONTENT_ROOT + "/database/items.json", {"schema_version": 1, "records": [
		{"id": "potion", "name": "治疗药水", "price": 50},
	]})
	var data := RPGProjectData.open(CONTENT_ROOT)
	var holder: Dictionary = data.base_file("database/items.json")
	assert_eq(str(holder.records[0].get("name", "")), "治疗药水", "the editor sees the file")
	assert_eq(str(data.record("items", "potion").get("name", "")), "治疗药水", "the game reads the same text")
	for r in holder.records:
		if str(r.get("id", "")) == "potion":
			r["price"] = 777
	data.adopt_base_file("database/items.json", holder)
	assert_eq(int(data.record("items", "potion").get("price")), 777, "the view follows the edit")
	assert_true(data.base_file("database/items.json") == holder, "the same Dictionary stays the file")
	_wipe("user://rpg_content_locale_test")


