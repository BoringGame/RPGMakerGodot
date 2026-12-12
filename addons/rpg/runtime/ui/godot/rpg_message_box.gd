extends "res://addons/rpg/runtime/ui/rpg_message_box.gd"
## 1280x720-native message box for the "godot" style. Text reveal, choices, items, number entry,
## input and audio are inherited from RPGMessageBox; only the control construction and the dynamic
## positioning are rebuilt for the large canvas. HD_* constants avoid redeclaring the base consts.

const HD_BOX_H := 200.0
const HD_FACE := 144.0
const HD_ITEM_ROWS := 4  # must match base ITEM_ROWS: base _move_item/pointer_targets paginate by it


func _ready() -> void:
	panel = Panel.new()
	panel.position = Vector2(0, RPGUIConfig.area_height - HD_BOX_H)
	panel.size = Vector2(RPGUIConfig.area_width, HD_BOX_H)
	add_child(panel)
	face_rect = TextureRect.new()
	face_rect.position = Vector2(24, (HD_BOX_H - HD_FACE) / 2.0)
	face_rect.size = Vector2(HD_FACE, HD_FACE)
	face_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_child(face_rect)
	name_label = Label.new()
	name_label.position = Vector2(24, -40)
	name_label.add_theme_font_size_override("font_size", RPGUIConfig.font_size)
	panel.add_child(name_label)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.scroll_active = false
	text_label.fit_content = false
	text_label.add_theme_font_size_override("normal_font_size", RPGUIConfig.font_size)
	text_label.add_theme_constant_override("line_separation", 2)
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(text_label)
	arrow = Label.new()
	arrow.text = "▼"
	arrow.add_theme_font_size_override("font_size", 20)
	arrow.position = Vector2(RPGUIConfig.area_width - 48, HD_BOX_H - 32)
	panel.add_child(arrow)
	choice_panel = Panel.new()
	choice_panel.visible = false
	add_child(choice_panel)
	choice_box = VBoxContainer.new()
	choice_box.position = Vector2(24, 16)
	choice_box.add_theme_constant_override("separation", 4)
	choice_panel.add_child(choice_box)
	item_panel = Panel.new()
	item_panel.visible = false
	add_child(item_panel)
	item_box = VBoxContainer.new()
	item_box.position = Vector2(24, 16)
	item_box.add_theme_constant_override("separation", 4)
	item_panel.add_child(item_box)
	number_label = Label.new()
	number_label.visible = false
	number_label.add_theme_font_size_override("font_size", RPGUIConfig.font_size + 6)
	panel.add_child(number_label)
	gold_panel = Panel.new()
	gold_panel.position = Vector2(RPGUIConfig.area_width - 240, 12)
	gold_panel.size = Vector2(216, 52)
	gold_panel.visible = false
	add_child(gold_panel)
	gold_label = Label.new()
	gold_label.position = Vector2(12, 6)
	gold_label.size = Vector2(192, 40)
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gold_label.add_theme_font_size_override("font_size", RPGUIConfig.font_size)
	gold_panel.add_child(gold_label)
	visible = false


func _layout(params: Dictionary) -> void:
	var pos: String = params.get("position", "bottom")
	if _avoid_player(params) and (pos == "top" or pos == "bottom"):
		var py := _player_screen_y()
		if py >= 0.0 and (py < 360.0) == (pos == "top"):
			pos = "bottom" if pos == "top" else "top"
	var y := RPGUIConfig.area_height - HD_BOX_H
	if pos == "top":
		y = 0
	elif pos == "middle":
		y = (RPGUIConfig.area_height - HD_BOX_H) / 2
	panel.position.y = y
	match params.get("background", "window"):
		"transparent":
			panel.self_modulate.a = 0.0
		"dim":
			panel.self_modulate = Color(0, 0, 0, 0.6)
		_:
			panel.self_modulate = Color.WHITE
	var face: Variant = params.get("face")
	var tex: Texture2D = null
	if face is Dictionary and str(face.get("sheet", "")) != "" and rpg and rpg.ui:
		tex = rpg.ui.face_texture(face.sheet, int(face.get("index", 0)))
	face_rect.texture = tex
	face_rect.visible = tex != null
	face_rect.size = Vector2(HD_FACE, HD_FACE)
	face_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if tex != null and tex.get_width() > HD_FACE else CanvasItem.TEXTURE_FILTER_NEAREST
	var left: float = 24 + (HD_FACE + 24 if tex != null else 0)
	text_label.position = Vector2(left, 16)
	text_label.size = Vector2(RPGUIConfig.area_width - left - 24, HD_BOX_H - 32)
	var nm: String = str(params.get("name", ""))
	name_label.text = nm
	name_label.visible = nm != ""
	gold_panel.visible = bool(params.get("gold_window", false))
	if gold_panel.visible:
		gold_panel.position.y = 12 if y > 120 else RPGUIConfig.area_height - 64
		_update_gold()
	panel.visible = true


func open_choices(labels: Array, params: Dictionary = {}) -> void:
	_choices = labels
	_choice_info = {"params": params}
	_choice_index = clampi(int(params.get("default", 0)), 0, maxi(labels.size() - 1, 0))
	_cancel_index = int(params.get("cancel_index", -1))
	_disabled.clear()
	for d in params.get("disabled", []):
		_disabled[int(d)] = true
	for c in choice_box.get_children():
		choice_box.remove_child(c)
		c.queue_free()
	var w := 200.0
	for l in labels:
		var lab := Label.new()
		lab.text = "  " + RPGText.expand_plain(str(l), rpg, _choice_info)
		lab.add_theme_font_size_override("font_size", RPGUIConfig.font_size)
		choice_box.add_child(lab)
		w = maxf(w, 32 + lab.text.length() * RPGUIConfig.font_size * 0.62)
	var h := 40 + labels.size() * (RPGUIConfig.font_size + 16)
	choice_panel.size = Vector2(minf(w + 64, 720.0), h)
	var base_y := panel.position.y if mode == "text" or panel.visible else RPGUIConfig.area_height
	choice_panel.position = Vector2(RPGUIConfig.area_width - choice_panel.size.x - 16, base_y - h - 8)
	if choice_panel.position.y < 0:
		choice_panel.position.y = panel.position.y + HD_BOX_H + 8
	choice_panel.visible = true
	visible = true
	mode = "choices"
	_held.clear()
	_refresh_choice_cursor()
	if auto_advance:
		_pick.call_deferred(clampi(auto_choice, 0, labels.size() - 1))


func open_number(digits: int, initial := 0) -> void:
	_digits = clampi(digits, 1, 8)
	_number = clampi(initial, 0, int(pow(10, _digits)) - 1)
	_number_pos = _digits - 1
	_held.clear()
	number_label.visible = true
	number_label.position = Vector2(RPGUIConfig.area_width * 0.5 - 160, HD_BOX_H - 80)
	number_label.size = Vector2(320, 48)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visible = true
	panel.visible = true
	mode = "number"
	_refresh_number()
	if auto_advance:
		_submit_number.call_deferred()


func open_items(entries: Array) -> void:
	_items = entries
	_item_index = 0
	_item_page = 0
	var h := 40 + HD_ITEM_ROWS * (RPGUIConfig.font_size + 16)
	item_panel.size = Vector2(480.0, h)
	var base_y := panel.position.y if panel.visible else RPGUIConfig.area_height
	item_panel.position = Vector2(RPGUIConfig.area_width - item_panel.size.x - 16, base_y - h - 8)
	if item_panel.position.y < 0:
		item_panel.position.y = panel.position.y + HD_BOX_H + 8 if panel.visible else RPGUIConfig.area_height - h
	item_panel.visible = true
	visible = true
	mode = "items"
	_held.clear()
	_refresh_items()
	if auto_advance:
		var pick := -1
		if auto_item >= 0 and not _items.is_empty():
			pick = clampi(auto_item, 0, _items.size() - 1)
		_pick_item.call_deferred(pick)


func _refresh_items() -> void:
	for c in item_box.get_children():
		item_box.remove_child(c)
		c.queue_free()
	var start := _item_page * HD_ITEM_ROWS
	for i in range(start, mini(start + HD_ITEM_ROWS, _items.size())):
		var it: Dictionary = _items[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var name := Label.new()
		name.text = ("▶ " if i == _item_index else "  ") + str(it.get("name", it.get("id", "")))
		name.add_theme_font_size_override("font_size", RPGUIConfig.font_size)
		row.add_child(name)
		if int(it.get("count", 1)) > 1:
			var spacer := Control.new()
			spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(spacer)
			var n := Label.new()
			n.text = "×%d" % int(it.count)
			n.add_theme_font_size_override("font_size", RPGUIConfig.font_size)
			row.add_child(n)
		row.modulate = Color(1, 1, 0.6) if i == _item_index else Color.WHITE
		item_box.add_child(row)
