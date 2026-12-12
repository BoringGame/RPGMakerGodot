extends "res://addons/rpg/runtime/ui/name_input.gd"
## 1280x720-native name input for the "godot" style. Behaviour (grid navigation, typing, mouse,
## finish/cancel) is inherited from the default name_input.gd; the letter grid, name field and their
## custom drawing are rebuilt for the large canvas. Cell/grid metrics are HD-only constants (the
## base class's CELL_W/CELL_H cannot be redeclared in a subclass).

const HD_CELL_W := 96.0
const HD_CELL_H := 44.0
const HD_FACE := 144.0
const HD_FONT := 34
const HD_NAME_FONT := 48
const HD_NAME_CELL := 40.0


func start(args: Dictionary, context: Variant = null) -> void:
	actor_id = str(args.get("actor", ""))
	max_length = clampi(int(args.get("max_length", 8)), 1, 16)
	text = str(args.get("name", "")).substr(0, max_length)
	if _face != null:
		_face.queue_free()
	_face = make_face(get_node("Top"), Vector2(16, 16), actor_id, HD_FACE)
	_title.text = term("name_for", "Name for %s") % actor_name(actor_id) if actor_id != "" else term("name_enter", "Enter a name")
	_redraw()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var top_h := 180.0
	var top := make_window(Rect2(0, 0, RPGUIConfig.area_width, top_h))
	top.name = "Top"
	_title = make_label(top, Vector2(180, 20), term("name_enter", "Enter a name"), RPGUIConfig.font_size, system_colour())
	name_box = Control.new()
	name_box.position = Vector2(180, 76)
	name_box.size = Vector2(HD_NAME_CELL * 16, HD_NAME_FONT + 24)
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_box.draw.connect(_draw_name)
	top.add_child(name_box)

	var grid_top := top_h + 16.0
	var gw := make_window(Rect2(0, grid_top, RPGUIConfig.area_width, RPGUIConfig.area_height - grid_top))
	grid = Control.new()
	grid.position = Vector2((RPGUIConfig.area_width - COLS * HD_CELL_W) / 2.0, 24)
	grid.size = Vector2(COLS * HD_CELL_W, 5 * HD_CELL_H + 60)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.draw.connect(_draw_grid)
	gw.add_child(grid)
	_hint = make_label(gw, Vector2(16, gw.size.y - 48), "", RPGUIConfig.small_font_size, Color(1, 1, 1, 0.6), RPGUIConfig.area_width - 32, HORIZONTAL_ALIGNMENT_CENTER)
	_hint.size.y = 32
	_hint.text = hint_text()


func _draw_name() -> void:
	var f := _font()
	var cw := HD_NAME_CELL
	var fs := HD_NAME_FONT
	for i in max_length:
		var x := i * cw
		var ch := text[i] if i < text.length() else ""
		var under := Color(1, 1, 1, 0.8) if i == text.length() and int(_t * 3) % 2 == 0 else Color(1, 1, 1, 0.35)
		name_box.draw_rect(Rect2(x + 2, fs + 8, cw - 6, 2), under)
		if ch != "":
			var gx := x + (cw - 2) / 2.0 - f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0
			name_box.draw_string(f, Vector2(gx + 2, fs + 2), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.7))
			name_box.draw_string(f, Vector2(gx, fs), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colour(0))


func _draw_grid() -> void:
	var f := _font()
	var rows: Array = PAGES[page]
	var shadow := Color(0, 0, 0, 0.7)
	for r in rows.size():
		var line: String = rows[r]
		for c in COLS:
			var ch := line[c] if c < line.length() else ""
			var rect := Rect2(c * HD_CELL_W, r * HD_CELL_H, HD_CELL_W, HD_CELL_H)
			if r == cy and c == cx and cy < 4:
				grid.draw_style_box(_cursor_style(), rect.grow(-2))
			var shown := ch
			var fs := HD_FONT
			if ch == " ":
				shown = "Spc"
				fs = HD_FONT - 12
			grid.draw_string(f, rect.position + Vector2(2, rect.size.y * 0.78 + 2), shown, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fs, shadow)
			grid.draw_string(f, rect.position + Vector2(0, rect.size.y * 0.78), shown, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fs, colour(0))
	var y := 4 * HD_CELL_H + 24
	grid.draw_rect(Rect2(0, y - 8, COLS * HD_CELL_W, 2), Color(1, 1, 1, 0.25))
	for k in COMMANDS.size():
		var rect2 := Rect2(k * HD_CELL_W * 2, y, HD_CELL_W * 2, HD_CELL_H)
		if cy == 4 and cx / 2 == k:
			grid.draw_style_box(_cursor_style(), rect2.grow(-2))
		var cmd: String = COMMANDS[k]
		var c2 := colour(4) if cmd == page else (colour(C_GOOD) if cmd == "ok" else system_colour())
		grid.draw_string(f, rect2.position + Vector2(2, rect2.size.y * 0.78 + 2), COMMAND_LABELS[cmd], HORIZONTAL_ALIGNMENT_CENTER, rect2.size.x, HD_FONT - 6, shadow)
		grid.draw_string(f, rect2.position + Vector2(0, rect2.size.y * 0.78), COMMAND_LABELS[cmd], HORIZONTAL_ALIGNMENT_CENTER, rect2.size.x, HD_FONT - 6, c2)


func pointer_targets() -> Array:
	if _done or grid == null:
		return []
	var out := []
	var xf := local_xform(grid)
	for r in 4:
		for c in COLS:
			var rr := r
			var cc := c
			out.append({"rect": xf * Rect2(c * HD_CELL_W, r * HD_CELL_H, HD_CELL_W, HD_CELL_H), "selected": cy == r and cx == c, "select": func() -> void: _point_cell(cc, rr)})
	var y := 4 * HD_CELL_H + 24
	for k in COMMANDS.size():
		var kk := k
		out.append({"rect": xf * Rect2(k * HD_CELL_W * 2, y, HD_CELL_W * 2, HD_CELL_H), "selected": cy == 4 and cx / 2 == k, "select": func() -> void: _point_cell(kk * 2, 4)})
	return out
