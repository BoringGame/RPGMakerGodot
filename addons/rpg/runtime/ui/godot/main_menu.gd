extends "res://addons/rpg/runtime/ui/main_menu.gd"
## 1280x720-native main menu for the "godot" style. All behaviour (commands, item/skill use,
## targeting, save, extensions) is inherited from the default main_menu.gd. The main screen and the
## All sub-views (items, skills, target, equip, status, game-end) are laid out for the large canvas.

const HD_FACE := 96.0
const HD_PARTY_ROW := 160.0
const HD_EQUIP_STAT_W := 480.0
const HD_EQUIP_SLOT_W := 400.0
const HD_EQUIP_TOP_H := 280.0
const HD_STATUS_TOP_H := 128.0
const HD_STATUS_PARAM_W := 420.0
const HD_STATUS_EXP_H := 200.0


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.25)
	dim.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_load_layout()
	var rows := clampi(menu_items.size(), 1, MAX_COMMAND_ROWS)
	var row := RPGUIConfig.row
	var margin := 24.0
	var cmd_w := 300.0
	var cw := make_window(Rect2(margin, margin, cmd_w, 32 + rows * row))
	commands = make_list(cw, Rect2(12, 16, cmd_w - 24, rows * row))
	commands.row_h = row
	commands.show_inactive_cursor = true
	_refresh_commands()
	var gw_h := 140.0
	var gw := make_window(Rect2(margin, RPGUIConfig.area_height - margin - gw_h, cmd_w, gw_h))
	make_label(gw, Vector2(16, 12), term("time", "Time"), RPGUIConfig.small_font_size, system_colour())
	time_label = make_label(gw, Vector2(16, 44), "", RPGUIConfig.font_size, null, cmd_w - 32, HORIZONTAL_ALIGNMENT_RIGHT)
	gold_label = make_label(gw, Vector2(16, 88), "", RPGUIConfig.font_size, null, cmd_w - 32, HORIZONTAL_ALIGNMENT_RIGHT)
	party_win = make_window(Rect2(margin + cmd_w + 16, margin, RPGUIConfig.area_width - cmd_w - margin * 2 - 16, RPGUIConfig.area_height - margin * 2))
	party_cursor = _cursor_panel(party_win)
	party_rows = Control.new()
	party_rows.position = Vector2(12, 12)
	party_rows.size = party_win.size - Vector2(24, 24)
	party_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party_win.add_child(party_rows)
	_refresh_party()
	_update(0.0)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.12)


func _refresh_party() -> void:
	build_party_rows(party_rows, party_rows.size.x, HD_PARTY_ROW, HD_FACE, false)
	_place_party_cursor()


func _place_party_cursor() -> void:
	party_cursor.visible = mode == "actor"
	party_cursor.position = Vector2(6, 6 + actor_index * HD_PARTY_ROW)
	party_cursor.size = Vector2(party_rows.size.x + 12, HD_PARTY_ROW)


func build_party_rows(parent: Control, width: float, row_h: float, face: float, compact: bool) -> void:
	for c in parent.get_children():
		c.queue_free()
	var y := 0.0
	var fs := RPGUIConfig.font_size
	var sfs := RPGUIConfig.small_font_size
	for b in party():
		var row := Control.new()
		row.position = Vector2(0, y)
		row.size = Vector2(width, row_h)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(row)
		make_face(row, Vector2(0, (row_h - face) / 2.0 - (4 if not compact else 0)), b.id, face)
		var x := face + 16
		var w := width - x
		make_label(row, Vector2(x, 4), b.name, fs, status_colour(b), w - 80)
		make_label(row, Vector2(width - 80, 6), term("level", "Lv"), sfs, system_colour())
		make_label(row, Vector2(width - 52, 4), str(b.level), fs, null, 48, HORIZONTAL_ALIGNMENT_RIGHT)
		var ry := 34.0
		if not compact:
			var st := state_names(b)
			var cls := str(record("classes", b.class_id).get("name", ""))
			if st != "":
				make_states(row, Vector2(x, 32), b, w, sfs, colour(C_BAD))
			else:
				make_label(row, Vector2(x, 32), cls, sfs, Color(1, 1, 1, 0.75), w)
			ry = 64.0
		var shown := 0
		for res in resource_ids():
			if shown >= 2:
				break
			var m := max_res(b, res)
			var v: int = b.get_resource(res)
			make_label(row, Vector2(x, ry), res_label(res), sfs, system_colour(), 40)
			make_gauge(row, Rect2(x + 44, ry + 10, w - 44 - 130, 10), float(v) / float(maxi(m, 1)), HP_COLOUR if shown == 0 else SP_COLOUR)
			var vc := colour(0)
			if shown == 0 and v * 4 <= m:
				vc = colour(C_CRISIS) if v > 0 else colour(C_BAD)
			make_label(row, Vector2(width - 126, ry), "%d/%d" % [v, m], sfs, vc, 120, HORIZONTAL_ALIGNMENT_RIGHT)
			ry += 30.0
			shown += 1
		y += row_h


func open_items() -> void:
	var v := _new_view()
	var margin := 24.0
	var win_w := RPGUIConfig.area_width - margin * 2.0
	var help_h := 72.0
	var tab_h := 64.0
	var hw := make_window(Rect2(margin, margin, win_w, help_h), v)
	help = make_label(hw, Vector2(16, 0), "", RPGUIConfig.font_size, null, win_w - 32)
	help.size.y = help_h
	help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tw := make_window(Rect2(margin, margin + help_h + 12, win_w, tab_h), v)
	tab_labels = {
		"items": make_label(tw, Vector2(0, 0), term("item", "Items"), RPGUIConfig.font_size, null, win_w / 2.0, HORIZONTAL_ALIGNMENT_CENTER),
		"key": make_label(tw, Vector2(win_w / 2.0, 0), term("key_items", "Key Items"), RPGUIConfig.font_size, null, win_w / 2.0, HORIZONTAL_ALIGNMENT_CENTER),
	}
	for k in tab_labels:
		tab_labels[k].size.y = tab_h
		tab_labels[k].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var list_top := margin + help_h + 12 + tab_h + 12
	var list_h := RPGUIConfig.area_height - list_top - margin
	var lw := make_window(Rect2(margin, list_top, win_w, list_h), v)
	list = make_list(lw, Rect2(12, 12, win_w - 24, list_h - 24), 2)
	list.row_h = RPGUIConfig.row
	mode = "items"
	commands.active = false
	_refresh_items(false)


func open_skills(b: Object) -> void:
	skill_actor = b
	var v := _new_view()
	var margin := 24.0
	var win_w := RPGUIConfig.area_width - margin * 2.0
	var head_h := 120.0
	var head := make_window(Rect2(margin, margin, win_w, head_h), v)
	skill_header = Control.new()
	skill_header.position = Vector2(12, 12)
	skill_header.size = Vector2(win_w - 24, head_h - 24)
	head.add_child(skill_header)
	var help_h := 72.0
	var hw := make_window(Rect2(margin, margin + head_h + 12, win_w, help_h), v)
	help = make_label(hw, Vector2(16, 0), "", RPGUIConfig.font_size, null, win_w - 32)
	help.size.y = help_h
	help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var list_top := margin + head_h + 12 + help_h + 12
	var list_h := RPGUIConfig.area_height - list_top - margin
	var lw := make_window(Rect2(margin, list_top, win_w, list_h), v)
	list = make_list(lw, Rect2(12, 12, win_w - 24, list_h - 24), 2)
	list.row_h = RPGUIConfig.row
	mode = "skills"
	party_cursor.visible = false
	_refresh_skill_header()
	_refresh_skills(false)


func _refresh_skill_header() -> void:
	for c in skill_header.get_children():
		c.queue_free()
	var b := skill_actor
	make_face(skill_header, Vector2(0, 0), b.id, HD_FACE)
	make_label(skill_header, Vector2(HD_FACE + 16, 8), b.name, RPGUIConfig.font_size, status_colour(b))
	make_label(skill_header, Vector2(HD_FACE + 16, 52), "%s %d" % [term("level", "Lv"), b.level], RPGUIConfig.small_font_size, system_colour())
	var x := HD_FACE + 260.0
	for res in resource_ids().slice(0, 2):
		make_label(skill_header, Vector2(x, 12), res_label(res), RPGUIConfig.small_font_size, system_colour())
		make_label(skill_header, Vector2(x, 48), "%d/%d" % [b.get_resource(res), max_res(b, res)], RPGUIConfig.font_size, null, 160, HORIZONTAL_ALIGNMENT_RIGHT)
		x += 200.0


func open_target(u: Dictionary) -> void:
	using = u
	if u.scope in ["self", "user"] and skill_actor != null:
		target_index = party().find(skill_actor)
	target_index = clampi(target_index, 0, maxi(0, party().size() - 1))
	var rows := party().size()
	var top_y := 120.0
	target_row_h = clampf(floor((RPGUIConfig.area_height - 24 - top_y - 24) / maxf(1.0, rows)), 60.0, 120.0)
	var win_w := 480.0
	target_win = make_window(Rect2((RPGUIConfig.area_width - win_w) / 2.0, top_y, win_w, 16 + rows * target_row_h), view)
	target_cursor = _cursor_panel(target_win)
	target_rows = Control.new()
	target_rows.position = Vector2(12, 12)
	target_rows.size = Vector2(win_w - 24, rows * target_row_h)
	target_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_win.add_child(target_rows)
	build_party_rows(target_rows, win_w - 24, target_row_h, minf(HD_FACE, target_row_h - 8), true)
	mode = "target"
	list.active = false
	_place_target_cursor()


func _place_target_cursor() -> void:
	target_cursor.visible = true
	if _all_targets():
		target_cursor.position = Vector2(6, 6)
		target_cursor.size = Vector2(target_rows.size.x + 12, party().size() * target_row_h + 12)
	else:
		target_cursor.position = Vector2(6, 6 + target_index * target_row_h)
		target_cursor.size = Vector2(target_rows.size.x + 12, target_row_h + 4)


func pointer_targets() -> Array:
	if _done:
		return []
	match mode:
		"command":
			return list_targets(commands)
		"actor":
			var out := []
			for i in party().size():
				var idx := i
				out.append({"rect": local_xform(party_win) * Rect2(6, 6 + i * HD_PARTY_ROW, party_rows.size.x + 12, HD_PARTY_ROW), "selected": actor_index == i, "select": func() -> void: _point_actor(idx)})
			return out
		"items", "skills":
			var out2 := list_targets(list)
			if mode == "items":
				for k in tab_labels:
					var tab: Control = tab_labels[k]
					var key: String = k
					out2.append({"rect": local_xform(tab) * Rect2(Vector2.ZERO, tab.size), "selected": item_tab == key, "select": func() -> void: _point_tab(key), "ok": func() -> void: pass})
			return out2
		"target":
			if target_win == null or not is_instance_valid(target_win):
				return []
			var xf := local_xform(target_win)
			var n := party().size()
			if _all_targets() or str(using.get("scope", "")) in ["self", "user"]:
				return [{"rect": xf * Rect2(6, 6, target_rows.size.x + 12, n * target_row_h + 12), "selected": true, "select": func() -> void: pass}]
			var out3 := []
			for i in n:
				var idx2 := i
				out3.append({"rect": xf * Rect2(6, 6 + i * target_row_h, target_rows.size.x + 12, target_row_h + 4), "selected": target_index == i, "select": func() -> void: _point_target(idx2)})
			return out3
		"equip_slots":
			return list_targets(slot_list)
		"equip_items":
			return list_targets(cand_list)
		"end":
			return list_targets(end_list)
	return []


func show_notice(text: String) -> void:
	if notice != null and is_instance_valid(notice):
		notice.queue_free()
	var label_h := RPGUIConfig.font_size + 22.0
	var win_w := 560.0
	var win_h := label_h + 16.0
	notice = make_window(Rect2((RPGUIConfig.area_width - win_w) / 2.0, (RPGUIConfig.area_height - win_h) / 2.0, win_w, win_h))
	var lab := make_label(notice, Vector2(8, 8), text, RPGUIConfig.font_size, null, win_w - 16.0, HORIZONTAL_ALIGNMENT_CENTER)
	lab.size.y = label_h
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var t := notice.create_tween()
	t.tween_interval(1.6)
	t.tween_property(notice, "modulate:a", 0.0, 0.3)
	t.tween_callback(notice.queue_free)


func open_game_end() -> void:
	var v := _new_view()
	var row := RPGUIConfig.row
	var win_w := 320.0
	var win_h := 24.0 + 2 * row
	var w := make_window(Rect2((RPGUIConfig.area_width - win_w) / 2.0, (RPGUIConfig.area_height - win_h) / 2.0, win_w, win_h), v)
	end_list = make_list(w, Rect2(12, 12, win_w - 24, 2 * row))
	end_list.row_h = row
	end_list.set_items([{"text": term("to_title", "To Title")}, {"text": term("cancel", "Cancel")}])
	mode = "end"
	commands.active = false


func open_equip(b: Object) -> void:
	equip_actor = b
	var v := _new_view()
	var margin := 24.0
	var row := RPGUIConfig.row
	# Top help line.
	var help_h := 48.0
	var hw := make_window(Rect2(margin, margin, RPGUIConfig.area_width - margin * 2.0, help_h), v)
	help = make_label(hw, Vector2(16, 0), "", RPGUIConfig.font_size, null, hw.size.x - 32)
	help.size.y = help_h
	help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var body_y := margin + help_h + 12.0
	# Left: character stats/preview. Middle: equipment slots. Bottom: candidate items.
	var sw := make_window(Rect2(margin, body_y, HD_EQUIP_STAT_W, HD_EQUIP_TOP_H), v)
	stat_box = Control.new()
	stat_box.position = Vector2(12, 12)
	stat_box.size = Vector2(HD_EQUIP_STAT_W - 24, HD_EQUIP_TOP_H - 24)
	stat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw.add_child(stat_box)
	var slot_x := margin + HD_EQUIP_STAT_W + 12.0
	var slot_w := HD_EQUIP_SLOT_W
	var lw := make_window(Rect2(slot_x, body_y, slot_w, HD_EQUIP_TOP_H), v)
	slot_ids = []
	for e in record("types", "equip_slots").get("entries", []):
		slot_ids.append(str(e.get("id", "")))
	for s in b.equips:
		if not slot_ids.has(str(s)):
			slot_ids.append(str(s))
	slot_list = make_list(lw, Rect2(12, 12, slot_w - 24, HD_EQUIP_TOP_H - 24))
	slot_list.row_h = row
	slot_list.show_inactive_cursor = true
	var cand_y := body_y + HD_EQUIP_TOP_H + 12.0
	var cand_h := RPGUIConfig.area_height - margin - cand_y
	var cw := make_window(Rect2(margin, cand_y, RPGUIConfig.area_width - margin * 2.0, cand_h), v)
	cand_list = make_list(cw, Rect2(12, 12, cw.size.x - 24, cand_h - 24), 2)
	cand_list.row_h = row
	cand_list.active = false
	mode = "equip_slots"
	party_cursor.visible = false
	_refresh_slots()
	_refresh_candidates()
	_refresh_equip_stats()


func _refresh_equip_stats(preview_id: Variant = null) -> void:
	for c in stat_box.get_children():
		c.queue_free()
	var b := equip_actor
	var w := stat_box.size.x
	make_label(stat_box, Vector2(0, 0), b.name, RPGUIConfig.font_size, status_colour(b), w)
	var after := {}
	if preview_id != null:
		var slot := current_slot()
		var old: Variant = b.equips.get(slot, "")
		b.equips[slot] = str(preview_id)
		for s in rules().stats():
			after[s.id] = rules().effective_stat(b, s.id)
		b.equips[slot] = old
	var y := 40.0
	var shown: Array = rules().stats().filter(func(s): return not (str(s.id) in ["mhp", "msp", "mmp"]))
	var box_h: float = stat_box.size.y
	var step := clampf((box_h - y) / maxf(1.0, shown.size()), 26.0, 48.0)
	for s in shown:
		var sid := str(s.id)
		var cur: Variant = rules().effective_stat(b, sid)
		make_label(stat_box, Vector2(0, y), stat_label(sid), RPGUIConfig.small_font_size, system_colour(), 120)
		make_label(stat_box, Vector2(120, y), str(cur), RPGUIConfig.font_size, null, 70, HORIZONTAL_ALIGNMENT_RIGHT)
		if after.has(sid):
			var nv: Variant = after[sid]
			var c := colour(0)
			if nv > cur:
				c = colour(C_GOOD)
			elif nv < cur:
				c = colour(C_BAD)
			make_label(stat_box, Vector2(204, y), ">", RPGUIConfig.small_font_size, Color(1, 1, 1, 0.6))
			make_label(stat_box, Vector2(224, y), str(nv), RPGUIConfig.font_size, c, 70, HORIZONTAL_ALIGNMENT_RIGHT)
		y += step


func open_status(i: int) -> void:
	status_actor = i
	var b: Object = party()[i]
	var v := _new_view()
	mode = "status"
	party_cursor.visible = false

	var margin := 24.0
	var win_w := RPGUIConfig.area_width - margin * 2.0
	var top := make_window(Rect2(margin, margin, win_w, HD_STATUS_TOP_H), v)
	top.name = "HDStatusTop"
	make_face(top, Vector2(12, (HD_STATUS_TOP_H - HD_FACE) / 2.0), b.id, HD_FACE)
	var x := 12.0 + HD_FACE + 20.0
	make_label(top, Vector2(x, 8), b.name, RPGUIConfig.font_size, status_colour(b), 320.0)
	make_label(top, Vector2(x, 42), str(record("classes", b.class_id).get("name", "")), RPGUIConfig.small_font_size, Color(1, 1, 1, 0.8), 320.0)
	make_label(top, Vector2(x, 72), term("level", "Lv"), RPGUIConfig.small_font_size, system_colour(), 60.0)
	make_label(top, Vector2(x + 60.0, 70), str(b.level), RPGUIConfig.font_size, null, 100.0)
	var st := state_names(b)
	if st != "":
		make_states(top, Vector2(x, 100), b, 320.0, RPGUIConfig.small_font_size, colour(C_BAD))
	else:
		make_label(top, Vector2(x, 100), term("status_normal", "Normal"), RPGUIConfig.small_font_size, colour(0), 320.0)
	var res_x := win_w - 390.0
	var res_w := 360.0
	var ry := 12.0
	var shown := 0
	for res in resource_ids():
		if shown >= 2:
			break
		var m := max_res(b, res)
		var value := int(b.get_resource(res))
		make_label(top, Vector2(res_x, ry), res_label(res), RPGUIConfig.small_font_size, system_colour(), 100.0)
		make_label(top, Vector2(res_x + 100.0, ry - 2), "%d/%d" % [value, m], RPGUIConfig.font_size, null, 250.0, HORIZONTAL_ALIGNMENT_RIGHT)
		make_gauge(top, Rect2(res_x, ry + 34.0, res_w, 12.0), float(value) / float(maxi(m, 1)), HP_COLOUR if shown == 0 else SP_COLOUR)
		ry += 56.0
		shown += 1

	var body_y := margin + HD_STATUS_TOP_H + 12.0
	var body_h := RPGUIConfig.area_height - margin - body_y
	var sw := make_window(Rect2(margin, body_y, HD_STATUS_PARAM_W, body_h), v)
	sw.name = "HDStatusParams"
	make_label(sw, Vector2(12, 10), term("parameters", "Parameters"), RPGUIConfig.small_font_size, system_colour())
	var stats: Array = rules().stats()
	var step := clampf((body_h - 56.0) / maxf(1.0, float(stats.size())), 34.0, 56.0)
	var sy := 48.0
	for s in stats:
		var sid := str(s.get("id", ""))
		make_label(sw, Vector2(16, sy), stat_label(sid), RPGUIConfig.small_font_size, system_colour(), 160.0)
		make_label(sw, Vector2(180, sy - 4), str(rules().effective_stat(b, sid)), RPGUIConfig.font_size, null, HD_STATUS_PARAM_W - 196.0, HORIZONTAL_ALIGNMENT_RIGHT)
		sy += step

	var right_x := margin + HD_STATUS_PARAM_W + 12.0
	var right_w := win_w - HD_STATUS_PARAM_W - 12.0
	var ew := make_window(Rect2(right_x, body_y, right_w, HD_STATUS_EXP_H), v)
	ew.name = "HDStatusExp"
	var next_total: int = rules().exp_for_level(b.class_id, b.level + 1)
	var at_max: bool = b.level >= rules().max_level(b)
	make_label(ew, Vector2(16, 12), term("exp", "EXP"), RPGUIConfig.small_font_size, system_colour(), 160.0)
	make_label(ew, Vector2(176, 8), str(b.exp), RPGUIConfig.font_size, null, 260.0, HORIZONTAL_ALIGNMENT_RIGHT)
	make_label(ew, Vector2(16, 56), term("next_level", "Next level"), RPGUIConfig.small_font_size, system_colour(), 180.0)
	make_label(ew, Vector2(196, 52), "-" if at_max else str(maxi(0, next_total - b.exp)), RPGUIConfig.font_size, null, 240.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var prev_total: int = rules().exp_for_level(b.class_id, b.level)
	var ratio := 1.0 if at_max else float(b.exp - prev_total) / float(maxi(1, next_total - prev_total))
	make_gauge(ew, Rect2(16, 108, right_w - 32.0, 16.0), ratio, Color(0.7, 0.55, 1.0))

	var equip_y := body_y + HD_STATUS_EXP_H + 12.0
	var equip_h := RPGUIConfig.area_height - margin - equip_y
	var qw := make_window(Rect2(right_x, equip_y, right_w, equip_h), v)
	qw.name = "HDStatusEquip"
	make_label(qw, Vector2(16, 12), term("equipment", "Equipment"), RPGUIConfig.small_font_size, system_colour(), 200.0)
	var slots := []
	for e in record("types", "equip_slots").get("entries", []):
		slots.append(str(e.get("id", "")))
	for s in b.equips:
		if not slots.has(str(s)):
			slots.append(str(s))
	var qstep := clampf((equip_h - 64.0) / maxf(1.0, float(slots.size())), 30.0, 52.0)
	var qy := 52.0
	for s in slots:
		var slot := str(s)
		var id := str(b.equips.get(slot, ""))
		make_label(qw, Vector2(16, qy), _slot_name(slot), RPGUIConfig.small_font_size, Color(1, 1, 1, 0.7), 180.0)
		make_label(qw, Vector2(200, qy - 4), str(record(_slot_kind(slot), id).get("name", "-")) if id != "" else "-", RPGUIConfig.font_size, null, right_w - 216.0)
		qy += qstep

	var hint_y := RPGUIConfig.area_height - margin - 32.0
	if party().size() > 1:
		make_label(v, Vector2(margin, hint_y), "< >", RPGUIConfig.small_font_size, Color(1, 1, 1, 0.5), HD_STATUS_PARAM_W, HORIZONTAL_ALIGNMENT_CENTER)
	var desc := str(record("actors", b.id).get("description", "")).strip_edges()
	profile_win = null
	if desc != "":
		profile_win = make_window(Rect2(margin, body_y, win_w, body_h), v)
		profile_win.name = "HDStatusProfile"
		make_label(profile_win, Vector2(16, 12), term("profile", "Profile"), RPGUIConfig.small_font_size, system_colour(), 200.0)
		var lab := make_label(profile_win, Vector2(16, 52), desc, RPGUIConfig.small_font_size, null, win_w - 32.0)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.size.y = body_h - 72.0
		profile_win.visible = false
		make_label(v, Vector2(right_x, hint_y), term("profile_ok", "OK: profile"), RPGUIConfig.small_font_size, Color(1, 1, 1, 0.5), right_w, HORIZONTAL_ALIGNMENT_CENTER)
