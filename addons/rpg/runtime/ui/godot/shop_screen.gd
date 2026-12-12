extends "res://addons/rpg/runtime/ui/shop_screen.gd"
## 1280x720-native shop screen for the "godot" style. Behaviour (buy/sell/quantity, info, audio) is
## inherited from the default shop_screen.gd; only _build's window layout is rebuilt for the large
## canvas. Font sizes and row height come from Database > System 2 (RPGUIConfig).

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.3)
	dim.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var row := RPGUIConfig.row
	var margin := 40.0
	var win_w := RPGUIConfig.area_width - margin * 2.0
	var head_h := 56.0
	var gap := 12.0
	var list_w := 640.0
	var side_w := win_w - list_w - gap
	var qty_rows := 3
	var msg_h := 24.0 + qty_rows * row
	var list_h := RPGUIConfig.area_height - margin * 2.0 - head_h - gap * 2.0 - msg_h
	var top := margin + head_h + gap

	var hw := make_window(Rect2(margin, margin, win_w, head_h))
	help = make_label(hw, Vector2(16, 0), "", RPGUIConfig.font_size, null, win_w - 32)
	help.size.y = head_h
	help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var lw := make_window(Rect2(margin, top, list_w, list_h))
	list = make_list(lw, Rect2(12, 16, list_w - 24, list_h - 32))
	list.row_h = row

	var info_h := list_h - 52.0
	info_win = make_window(Rect2(margin + list_w + gap, top, side_w, info_h))
	info_box = Control.new()
	info_box.position = Vector2(12, 12)
	info_box.size = Vector2(side_w - 24, info_h - 24)
	info_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_win.add_child(info_box)
	var gw := make_window(Rect2(margin + list_w + gap, top + info_h + gap, side_w, 52.0))
	gold_label = make_label(gw, Vector2(12, 0), "", RPGUIConfig.font_size, null, side_w - 24, HORIZONTAL_ALIGNMENT_RIGHT)
	gold_label.size.y = 52.0
	gold_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var bottom_y := top + list_h + gap
	var mw := make_window(Rect2(margin, bottom_y, win_w - side_w - gap, msg_h))
	message = make_label(mw, Vector2(16, 12), "", RPGUIConfig.font_size, null, mw.size.x - 32)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.size.y = msg_h - 24
	var cw := make_window(Rect2(margin + win_w - side_w, bottom_y, side_w, msg_h))
	commands = make_list(cw, Rect2(12, 12, side_w - 24, qty_rows * row))
	commands.row_h = row
	commands.show_inactive_cursor = true

	var qw := 520.0
	var qh := 140.0
	qty_win = make_window(Rect2((RPGUIConfig.area_width - qw) / 2.0, (RPGUIConfig.area_height - qh) / 2.0, qw, qh))
	qty_name = make_label(qty_win, Vector2(16, 16), "", RPGUIConfig.font_size, null, qw - 32)
	qty_value = make_label(qty_win, Vector2(qw - 200, 16), "", RPGUIConfig.font_size, colour(4), 184, HORIZONTAL_ALIGNMENT_RIGHT)
	qty_total = make_label(qty_win, Vector2(16, 64), "", RPGUIConfig.font_size, null, qw - 32, HORIZONTAL_ALIGNMENT_RIGHT)
	qty_win.visible = false
	_refresh_commands()
	_set_mode("command")


## HD info window. The default version uses 13 px rows and 50 px columns, which collapses into
## the top-left corner at 1280x720. Here the party/equipment rows use the configured font and row
## height, with a face and a right-aligned level or equipment mark.
func _show_info(d: Dictionary) -> void:
	for c in info_box.get_children():
		c.queue_free()
	var w := info_box.size.x
	var row := RPGUIConfig.row
	var fs := RPGUIConfig.font_size
	var sfs := RPGUIConfig.small_font_size

	if d.is_empty():
		var step := clampf(info_box.size.y / maxf(1.0, float(party().size())), row, 72.0)
		var face := minf(step - 8.0, 64.0)
		for i in party().size():
			var b: Object = party()[i]
			var y := float(i) * step
			make_face(info_box, Vector2(0, y + (step - face) / 2.0), b.id, face)
			make_label(info_box, Vector2(face + 12.0, y + (step - fs - 4.0) / 2.0), b.name, fs, status_colour(b), w - face - 12.0 - 180.0)
			make_label(info_box, Vector2(w - 180.0, y + (step - sfs - 4.0) / 2.0), "%s %d" % [term("level", "Lv"), b.level], sfs, system_colour(), 180.0, HORIZONTAL_ALIGNMENT_RIGHT)
		return

	make_label(info_box, Vector2(0, 0), term("shop_owned", "Owned"), sfs, system_colour(), 180.0)
	make_label(info_box, Vector2(180.0, 0), str(owned(d.kind, d.id)), fs, null, 120.0, HORIZONTAL_ALIGNMENT_RIGHT)
	if d.kind == "items":
		return
	make_label(info_box, Vector2(0, row), term("shop_equipped", "Equipped"), sfs, system_colour(), 180.0)
	make_label(info_box, Vector2(180.0, row), str(equipped_count(d.kind, d.id)), fs, null, 120.0, HORIZONTAL_ALIGNMENT_RIGHT)

	var step := clampf((info_box.size.y - row * 2.0) / maxf(1.0, float(party().size())), row, 64.0)
	var face := minf(step - 8.0, 56.0)
	var y2 := row * 2.0
	for b in party():
		var cmp := compare_equip(b, d.kind, d.id)
		var mark := "--"
		var c := Color(1, 1, 1, 0.4)
		if cmp.can:
			if cmp.diff > 0:
				mark = "+%d" % cmp.diff
				c = colour(C_GOOD)
			elif cmp.diff < 0:
				mark = str(cmp.diff)
				c = colour(C_BAD)
			else:
				mark = "="
				c = colour(0)
		make_face(info_box, Vector2(0, y2 + (step - face) / 2.0), b.id, face)
		make_label(info_box, Vector2(face + 12.0, y2 + (step - fs - 4.0) / 2.0), b.name, fs, colour(0) if cmp.can else Color(1, 1, 1, 0.4), w - face - 12.0 - 120.0)
		make_label(info_box, Vector2(w - 120.0, y2 + (step - fs - 4.0) / 2.0), mark, fs, c, 120.0, HORIZONTAL_ALIGNMENT_RIGHT)
		y2 += step
