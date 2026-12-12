extends "res://addons/rpg/runtime/ui/options_screen.gd"
## 1280x720-native options screen for the "godot" style. All behaviour (load/save/apply, extension
## rows, mouse, input) is inherited from the default options_screen.gd; only the layout is rebuilt
## for the large canvas. Row height and font sizes come from Database > System 2 (RPGUIConfig).
## Enabled for a project by pointing project.json "scenes".options here.

func _build() -> void:
	options = load_options()
	_load_rows()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)  # the title or menu windows must not show through
	dim.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var row := RPGUIConfig.row
	var shown := mini(rows.size(), MAX_VISIBLE_ROWS)
	var win_w := 480.0
	var x := (RPGUIConfig.area_width - win_w) / 2.0
	var head_h := 48.0
	var win_h := 24.0 + shown * row
	var help_h := 64.0
	var gap := 8.0
	var total_h := head_h + gap + win_h + gap + help_h
	var top := (RPGUIConfig.area_height - total_h) / 2.0

	var head := make_window(Rect2(x, top, win_w, head_h))
	var title := make_label(head, Vector2.ZERO, term("options", "Options"), RPGUIConfig.font_size, system_colour(), win_w, HORIZONTAL_ALIGNMENT_CENTER)
	title.size.y = head_h
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var win := make_window(Rect2(x, top + head_h + gap, win_w, win_h))
	list = make_list(win, Rect2(16, 12, win_w - 32, shown * row))
	list.row_h = row
	var gauge_h := 8.0
	for i in 2:
		var g := make_gauge(win, Rect2(208, 12 + i * row + (row - gauge_h) / 2.0, 144, gauge_h), 1.0,
			Color(0.45, 0.8, 1.0) if i == 0 else Color(0.55, 1.0, 0.6))
		gauges[ROWS[i]] = g

	var hw := make_window(Rect2(x, top + head_h + gap + win_h + gap, win_w, help_h))
	help = make_label(hw, Vector2(12, 10), "", RPGUIConfig.small_font_size, null, win_w - 24)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.size.y = help_h - 16
	_refresh()
