extends "res://addons/rpg/runtime/ui/debug_screen.gd"
## 1280x720-native playtest debug screen for the "godot" style. Behaviour (pages, editing, events)
## is inherited from the default debug_screen.gd; _build's layout and the text-edit field are sized
## for the large canvas. Row height and font sizes come from Database > System 2 (RPGUIConfig).

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var row := RPGUIConfig.row
	var margin := 24.0
	var gap := 12.0
	var page_w := 180.0
	var help_h := 64.0
	var page_h := 24.0 + PAGES.size() * row
	var list_h := RPGUIConfig.area_height - margin * 2 - page_h - gap - gap - help_h
	var list_w := RPGUIConfig.area_width - margin * 2 - page_w - gap

	var pw := make_window(Rect2(margin, margin, page_w, page_h))
	page_list = make_list(pw, Rect2(8, 12, page_w - 16, PAGES.size() * row))
	page_list.row_h = row
	page_list.show_inactive_cursor = true
	var items := []
	for p in PAGES:
		items.append({"text": term("debug_" + p, PAGE_LABELS[p])})
	page_list.set_items(items)
	var tw := make_window(Rect2(margin, margin + page_h + gap, page_w, 72))
	make_label(tw, Vector2(8, 8), term("debug", "DEBUG"), RPGUIConfig.font_size, colour(C_BAD))
	make_label(tw, Vector2(8, 40), term("debug_playtest", "playtest"), RPGUIConfig.small_font_size, Color(1, 1, 1, 0.6))

	var lw := make_window(Rect2(margin + page_w + gap, margin, list_w, list_h))
	list = make_list(lw, Rect2(8, 12, list_w - 16, list_h - 24))
	list.font_size = RPGUIConfig.font_size
	list.row_h = row
	list.active = false
	info = make_label(lw, Vector2(16, 12), "", RPGUIConfig.font_size, null, list_w - 32)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size.y = list_h - 24
	info.clip_text = true
	info.vertical_alignment = VERTICAL_ALIGNMENT_TOP

	var hw := make_window(Rect2(margin, RPGUIConfig.area_height - margin - help_h, RPGUIConfig.area_width - margin * 2, help_h))
	help = make_label(hw, Vector2(12, 10), "", RPGUIConfig.small_font_size, null, hw.size.x - 24)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.size.y = help_h - 20
	_show_page()


func _begin_text_edit(id: String) -> void:
	focus = "text"
	input_enabled = false
	var r: Rect2 = list.item_rect(list.index)
	line_edit = LineEdit.new()
	line_edit.text = str(rpg.get_variable(id))
	line_edit.add_theme_font_size_override("font_size", RPGUIConfig.font_size)
	line_edit.position = list.global_position + r.position + Vector2(120, -2)
	line_edit.size = Vector2(r.size.x - 120, RPGUIConfig.font_size + 8)
	line_edit.set_meta("var_id", id)
	add_child(line_edit)
	line_edit.text_submitted.connect(func(_t): _end_text_edit(true))
	line_edit.grab_focus()
	line_edit.select_all()
	_refresh_help()
