extends "res://addons/rpg/runtime/ui/save_screen.gd"
## 1280x720-native save/load screen for the "godot" style. Behaviour (setup, save/load, input) is
## inherited from the default save_screen.gd; the help bar, slot list and slot panels are rebuilt
## for the large canvas. Font sizes come from Database > System 2 (RPGUIConfig).

const HD_SLOT_H := 150.0
const HD_VISIBLE := 3


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.94)
	dim.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var margin := 40.0
	var win_w := RPGUIConfig.area_width - margin * 2.0
	var head_h := 56.0
	var hw := make_window(Rect2(margin, margin, win_w, head_h))
	help = make_label(hw, Vector2(16, 0), "", RPGUIConfig.font_size, null, win_w - 32)
	help.size.y = head_h
	help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot_root = Control.new()
	slot_root.position = Vector2(margin, margin + head_h + 16)
	slot_root.size = Vector2(win_w, HD_SLOT_H * HD_VISIBLE)
	slot_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_root.clip_contents = true
	add_child(slot_root)
	_after_setup()


func _redraw_slots() -> void:
	top = clampi(top, 0, maxi(0, slot_count() - HD_VISIBLE))
	if index < top:
		top = index
	elif index >= top + HD_VISIBLE:
		top = index - HD_VISIBLE + 1
	for p in slot_panels:
		p.queue_free()
	slot_panels.clear()
	for k in HD_VISIBLE:
		var i := top + k
		if i >= slot_count():
			break
		slot_panels.append(_slot_panel(i + 1, Rect2(0, k * HD_SLOT_H, slot_root.size.x, HD_SLOT_H)))


func pointer_targets() -> Array:
	var out := []
	var xf := local_xform(slot_root)
	for k in HD_VISIBLE:
		var i := top + k
		if i >= slot_count():
			break
		var idx := i
		out.append({"rect": xf * Rect2(0, k * HD_SLOT_H, slot_root.size.x, HD_SLOT_H), "selected": index == i, "select": func() -> void: _point_slot(idx)})
	return out


func _slot_panel(slot: int, rect: Rect2) -> Panel:
	var p := make_window(rect, slot_root)
	var info := describe(slot)
	var selected := slot - 1 == index
	if selected:
		var cur := Panel.new()
		var sb: StyleBox = null
		if has_theme_stylebox("cursor", "RPGWindow"):
			sb = get_theme_stylebox("cursor", "RPGWindow")
		else:
			var f := StyleBoxFlat.new()
			f.bg_color = Color(1, 1, 1, 0.15)
			f.border_color = Color(1, 1, 1, 0.85)
			f.set_border_width_all(1)
			f.set_corner_radius_all(2)
			sb = f
		cur.add_theme_stylebox_override("panel", sb)
		cur.position = Vector2(8, 4)
		cur.size = Vector2(132, maxf(48.0, RPGUIConfig.font_size + 22.0))
		cur.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(cur)
	var is_auto: bool = rpg != null and rpg.saves.has_method("is_autosave_slot") and rpg.saves.is_autosave_slot(slot)
	make_label(p, Vector2(16, 8), term("save_auto", "Auto") if is_auto else term("save_file", "File %02d") % slot, RPGUIConfig.font_size, system_colour())
	if not info.get("exists", false):
		make_label(p, Vector2(16, 56), term("save_empty", "Empty"), RPGUIConfig.font_size, Color(1, 1, 1, 0.5))
		return p
	if info.has("error"):
		make_label(p, Vector2(16, 56), str(info.error), RPGUIConfig.font_size, colour(C_BAD))
		return p
	var members: Array = info.get("party", [])
	var saved: Array = info.get("members", [])
	var x := 156.0
	for k in mini(members.size(), 4):
		make_face(p, Vector2(x, 12), str(members[k]), 88, saved[k] if k < saved.size() else {})
		x += 96.0
	var leader := ""
	if not saved.is_empty() and str(saved[0].get("name", "")) != "":
		leader = str(saved[0].name)
	elif not members.is_empty():
		leader = actor_name(str(members[0]))
	make_label(p, Vector2(16, 48), leader, RPGUIConfig.font_size)
	var desc := str(info.get("header", {}).get("description", "")) if info.get("header") is Dictionary else ""
	make_label(p, Vector2(16, 76), desc if desc != "" else str(info.get("map_name", "")), RPGUIConfig.small_font_size, null, 560)
	make_label(p, Vector2(rect.size.x - 240, 100), term("save_time", "Time %s") % format_time(float(info.get("play_time", 0))), RPGUIConfig.small_font_size, null, 224, HORIZONTAL_ALIGNMENT_RIGHT)
	var ts := str(info.get("local_time", ""))
	if ts == "":
		ts = str(info.get("timestamp", "")).replace("T", " ").substr(0, 16)
	make_label(p, Vector2(16, 104), ts, RPGUIConfig.small_font_size, Color(1, 1, 1, 0.75))
	return p
