extends "res://addons/rpg/runtime/ui/battle/battle_scene.gd"
## 1280x720-native battle scene for the "godot" style. All battle logic (turns, events, ATB,
## transforms, audio) is inherited from the default battle_scene.gd. The stage, command/status
## windows and status rows are rebuilt for the large canvas; character formations use the base
## scene's layout helpers, so figures stand in the upper part of a taller field.

const HD_FIELD_H := 420.0
const HD_GROUND_TOP := 260.0
const HD_ENEMY_Y := 220.0
const HD_ENEMY_SPACING := 180.0
const HD_BATTLER_MIN_SCALE := 1.5
const HD_SMALL_BATTLER_SCALE := 2.5
const HD_SIDE_TOP := 72.0
const HD_SIDE_FLOOR := HD_FIELD_H - 8.0
const HD_CMD_W := 260.0
const HD_STATUS_ROW_H := 64.0
const HD_NAME_W := 160.0
const HD_RES_W := [180.0, 150.0]


func _build() -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	stage = Control.new()
	stage.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	field = Control.new()
	field.size = Vector2(RPGUIConfig.area_width, HD_FIELD_H)
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(field)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.size = Vector2(RPGUIConfig.area_width, HD_FIELD_H)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(flash_rect)
	popups = Control.new()
	popups.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	popups.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popups.z_index = 5
	log_win = make_window(Rect2(0, 0, RPGUIConfig.area_width, 56))
	log_label = make_label(log_win, Vector2(16, 0), "", RPGUIConfig.font_size, null, RPGUIConfig.area_width - 32)
	log_label.size.y = 56
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	log_win.visible = false
	var win_y := HD_FIELD_H
	var win_h := RPGUIConfig.area_height - HD_FIELD_H
	var cw := make_window(Rect2(0, win_y, HD_CMD_W, win_h))
	cmd_list = make_list(cw, Rect2(12, 16, HD_CMD_W - 24, win_h - 32))
	cmd_list.row_h = RPGUIConfig.row
	cmd_win = cw
	cmd_win.visible = true
	var status_w := RPGUIConfig.area_width - HD_CMD_W
	status_win = make_window(Rect2(HD_CMD_W, win_y, status_w, win_h))
	status_cursor = Panel.new()
	if has_theme_stylebox("cursor", "RPGWindow"):
		status_cursor.add_theme_stylebox_override("panel", get_theme_stylebox("cursor", "RPGWindow"))
	else:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.15)
		sb.border_color = Color(1, 1, 1, 0.85)
		sb.set_border_width_all(1)
		status_cursor.add_theme_stylebox_override("panel", sb)
	status_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_cursor.visible = false
	status_win.add_child(status_cursor)
	status_rows = Control.new()
	status_rows.position = Vector2(12, 12)
	status_rows.size = Vector2(status_w - 24, win_h - 24)
	status_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_win.add_child(status_rows)
	select_win = make_window(Rect2(0, win_y, RPGUIConfig.area_width, win_h))
	select_list = make_list(select_win, Rect2(12, 16, RPGUIConfig.area_width - 24, win_h - 32), 2)
	select_list.row_h = RPGUIConfig.row
	select_win.visible = false
	battler_layer = Control.new()
	battler_layer.name = "BattlerNodes"
	battler_layer.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	battler_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(battler_layer)
	target_arrow = Control.new()
	target_arrow.size = Vector2(16, 14)
	target_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_arrow.draw.connect(func():
		target_arrow.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(16, 0), Vector2(8, 12)]), Color(1, 1, 0.6))
		target_arrow.draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(16, 0), Vector2(8, 12), Vector2(0, 0)]), Color(0, 0, 0, 0.8), 1.0))
	target_arrow.visible = false
	target_arrow.z_index = 6
	add_child(target_arrow)
	add_child(popups)
	if rpg != null and rpg.state != null:
		var timer_display := RPGTimerDisplay.new()
		timer_display.name = "TimerDisplay"
		timer_display.state = rpg.state
		timer_display.service = rpg
		timer_display.z_index = 10
		add_child(timer_display)


func _refresh_status() -> void:
	if status_rows == null or core == null:
		return
	for c in status_rows.get_children():
		c.queue_free()
	_atb_fills.clear()
	var y := 0.0
	var fs := RPGUIConfig.font_size
	var sfs := RPGUIConfig.small_font_size
	for b in core.party:
		var row := Control.new()
		row.position = Vector2(0, y)
		row.size = Vector2(status_rows.size.x, HD_STATUS_ROW_H)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_rows.add_child(row)
		make_label(row, Vector2(0, 2), b.name, fs, status_colour(b), HD_NAME_W - 2)
		if battle_system == "atb":
			_atb_fills[b] = make_gauge(row, Rect2(0, HD_STATUS_ROW_H - 20.0, HD_NAME_W - 6, 8.0), core.gauge(b), ATB_COLOUR)
		var x := HD_NAME_W
		var k := 0
		for res in resource_ids().slice(0, 2):
			var m := max_res(b, res)
			var v: int = b.get_resource(res)
			var w: float = HD_RES_W[k]
			make_label(row, Vector2(x, 2), res_label(res), sfs, system_colour())
			var vc := colour(0)
			if k == 0 and v * 4 <= m:
				vc = colour(C_CRISIS) if v > 0 else colour(C_BAD)
			make_label(row, Vector2(x + 24, 0), str(v) if k > 0 else "%d/%d" % [v, m], sfs if k == 0 else fs, vc, w - 28, HORIZONTAL_ALIGNMENT_RIGHT)
			make_gauge(row, Rect2(x, HD_STATUS_ROW_H - 20.0, w - 6, 8.0), float(v) / float(maxi(m, 1)), HP_COLOUR if k == 0 else SP_COLOUR)
			x += w + 8
			k += 1
		if not b.states.is_empty():
			make_states(row, Vector2(x, 4), b, status_rows.size.x - x, sfs, colour(C_BAD))
		y += HD_STATUS_ROW_H
	_refresh_actor_motions()
	_refresh_order_strip()


func _make_order_strip() -> void:
	_order_strip = Control.new()
	_order_strip.position = Vector2(8, 64)
	_order_strip.size = Vector2((RPGUIConfig.area_width * 0.6 if battle_view == "side" else RPGUIConfig.area_width) - 16, 32)
	_order_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_order_strip.z_index = 4
	stage.add_child(_order_strip)


func _make_backdrop(bg_name: String) -> void:
	var tex: Texture2D = null
	if bg_name != "" and rpg and rpg.ui:
		tex = rpg.ui.load_texture("backdrop", bg_name)
	if tex == null:
		var sky := full_rect_texture(gradient_texture(Color(0.22, 0.38, 0.72), Color(0.18, 0.32, 0.14), Color(0.62, 0.78, 0.95)), stage, Rect2(0, 0, RPGUIConfig.area_width, HD_FIELD_H))
		stage.move_child(sky, 0)
		var ground := full_rect_texture(gradient_texture(Color(0.36, 0.55, 0.25), Color(0.16, 0.28, 0.1)), stage, Rect2(0, HD_GROUND_TOP, RPGUIConfig.area_width, HD_FIELD_H - HD_GROUND_TOP))
		stage.move_child(ground, 1)
		var bottom := ColorRect.new()
		bottom.color = Color(0.05, 0.07, 0.05)
		bottom.position = Vector2(0, HD_FIELD_H)
		bottom.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height - HD_FIELD_H)
		bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(bottom)
		stage.move_child(bottom, 2)
		return
	var rect := Rect2(0, 0, RPGUIConfig.area_width, RPGUIConfig.area_height) if tex.get_height() > HD_FIELD_H else Rect2(0, 0, RPGUIConfig.area_width, HD_FIELD_H)
	var tr := full_rect_texture(tex, stage, rect)
	stage.move_child(tr, 0)


func stage_width() -> float:
	return float(RPGUIConfig.area_width)


func battler_scale(battler: String) -> float:
	var k := super.battler_scale(battler)
	return maxf(k, HD_BATTLER_MIN_SCALE) if RPGUIConfig.area_width >= 1024 else k


func _build_enemy_sprite(e: RPGBattler) -> TextureRect:
	var rec := record("enemies", e.id)
	var battler_name := str(rec.get("battler", ""))
	var tex: Texture2D = rpg.ui.load_texture("battler", battler_name) if rpg.ui and battler_name != "" else null
	if tex != null and RPGAssets.sheet_profile("battler", battler_name, str(rpg.data.profile.get("profile", "rm2k"))) == "rm2k":
		# 2000/2003 Monster graphics copied in by hand (not through the importer) have no alpha:
		# their background is palette colour 0, which is the top-left pixel. Key it.
		tex = RPGCharset.prepared_texture(tex)
	if tex == null:
		tex = _silhouette(e.id)
	var spr := TextureRect.new()
	spr.texture = tex
	var k := battler_scale(battler_name)
	if tex.get_width() <= 64:
		k = maxf(k, HD_SMALL_BATTLER_SCALE)
	spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spr.stretch_mode = TextureRect.STRETCH_SCALE
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if k >= 1.0 else CanvasItem.TEXTURE_FILTER_LINEAR
	var max_h := HD_FIELD_H - 16.0
	if tex.get_height() * k > max_h:
		k = max_h / float(tex.get_height())
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spr.size = (tex.get_size() * k).round()
	var c: Vector2 = e.screen_position
	if c == Vector2.ZERO:
		c = Vector2(RPGUIConfig.area_width / 2.0 + (e.index - (core.enemies.size() - 1) / 2.0) * HD_ENEMY_SPACING, HD_ENEMY_Y)
	c = condition_enemy_position(c, e.index, core.advantage, float(RPGUIConfig.area_width))
	if battle_view == "side":
		c = side_enemy_position(c)
	var top := clampf(c.y - spr.size.y / 2.0, 8.0, maxf(8.0, HD_FIELD_H - 8.0 - spr.size.y))
	spr.position = Vector2(round(c.x - spr.size.x / 2.0), round(top))
	if condition_mirrored(e.index, core.advantage):
		spr.flip_h = true
	spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spr.visible = not e.hidden
	var hue := float(rec.get("battler_hue", 0))
	if hue != 0.0:
		spr.self_modulate = Color.from_hsv(fposmod(hue / 360.0, 1.0), 0.35, 1.0)
	return spr


static func side_enemy_position(c: Vector2) -> Vector2:
	return Vector2(round(RPGUIConfig.area_width * 0.04 + c.x * 0.42), c.y)


static func side_layout(heights: Array, widths: Array = []) -> Dictionary:
	var n := heights.size()
	if n == 0:
		return {"homes": [], "scale": 1.0}
	var avail := HD_SIDE_FLOOR - HD_SIDE_TOP
	var scale := 1.0
	var feet := _side_feet(heights, SIDE_COVER)
	if _side_span(heights, feet) > avail:
		feet = _side_feet(heights, SIDE_COVER_TIGHT)
	var span := _side_span(heights, feet)
	if span > avail:
		scale = avail / span
		for i in n:
			feet[i] = float(feet[i]) * scale
		span = avail
	var top := 0.0
	for i in n:
		top = minf(top, float(feet[i]) - float(heights[i]) * scale)
	var y0 := HD_SIDE_TOP + (avail - span) * 0.5 - top
	var avg_w := 48.0
	if not widths.is_empty():
		avg_w = 0.0
		for w in widths:
			avg_w += float(w)
		avg_w = avg_w * scale / widths.size()
	var dx := clampf(avg_w * 0.65, 32.0, 64.0)
	var homes := []
	for i in n:
		homes.append(Vector2(round(RPGUIConfig.area_width * 0.68 + i * dx), round(y0 + float(feet[i]))))
	return {"homes": homes, "scale": scale}


func battler_rect(b: RPGBattler) -> Rect2:
	var off := stage.position + field.position
	if b.is_enemy() and enemy_nodes.has(b):
		var s: TextureRect = enemy_nodes[b]
		return Rect2(off + s.position, s.size)
	if actor_nodes.has(b):
		var r: Rect2 = actor_nodes[b].figure_rect()
		return Rect2(off + r.position, r.size)
	var i := core.party.find(b) if core != null else -1
	return Rect2(status_win.position + status_rows.position + Vector2(0, maxi(i, 0) * HD_STATUS_ROW_H), Vector2(status_rows.size.x, HD_STATUS_ROW_H))


func _row_center(b: RPGBattler) -> Vector2:
	var i := core.party.find(b) if core != null else -1
	return status_win.position + status_rows.position + Vector2(status_rows.size.x / 2.0, maxi(i, 0) * HD_STATUS_ROW_H + HD_STATUS_ROW_H / 2.0)


func _place_status_cursor(i: int) -> void:
	status_cursor.visible = i >= 0
	status_cursor.position = status_rows.position + Vector2(-3.0, -3.0 + i * HD_STATUS_ROW_H)
	status_cursor.size = Vector2(status_rows.size.x + 6.0, HD_STATUS_ROW_H)


func _refresh_order_strip() -> void:
	if _order_strip == null or core == null:
		return
	for c in _order_strip.get_children():
		c.queue_free()
	var x := 0.0
	var order := core.turn_order(ORDER_COUNT)
	_shown_count = 0
	for i in order.size():
		var b: RPGBattler = order[i]
		var w := 72.0 if i == 0 else 56.0
		var tag := ColorRect.new()
		tag.position = Vector2(x, 0)
		tag.size = Vector2(w, 26.0)
		tag.color = (Color(0.15, 0.3, 0.65, 0.85) if b.is_actor() else Color(0.6, 0.15, 0.15, 0.85))
		if i == 0:
			tag.color = tag.color.lightened(0.25)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_order_strip.add_child(tag)
		var lab := make_label(tag, Vector2(4, 0), b.name, RPGUIConfig.small_font_size, Color.WHITE, w - 8)
		lab.size.y = tag.size.y
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_shown_count += 1
		x += w + 6.0
		if x + 56.0 > _order_strip.size.x:
			break


func popup(b: RPGBattler, text: String, col: Color, style := "") -> void:
	var host := _ext_host() if style != "" else null
	if host != null:
		var made: Variant = host.run_hook("battle_popup", [b, text, style, null], "value").args[-1]
		if made is Control and is_instance_valid(made):
			made.position = battler_point(b).round()
			if made.get_parent() == null:
				popups.add_child(made)
			return
	var fs := RPGUIConfig.font_size
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(fs * 3.0, fs + 10.0)
	var p := battler_point(b)
	l.position = p - l.size / 2.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popups.add_child(l)
	var rise := 16.0 if b.is_enemy() or actor_nodes.has(b) else 8.0
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - rise, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(l, "position:y", l.position.y - rise / 2.0, 0.14).set_ease(Tween.EASE_IN)
	t.tween_interval(0.5)
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)


func _switch_targets() -> Array:
	var out := []
	if input_actor == null or not core.is_timed():
		return out
	for a in core.input_actors():
		if a == input_actor:
			continue
		var who: RPGBattler = a
		var i := core.party.find(a)
		var r := Rect2(status_rows.position + Vector2(0, i * HD_STATUS_ROW_H), Vector2(status_rows.size.x, HD_STATUS_ROW_H))
		var go := func() -> void:
			play("cursor")
			_switch_input(who)
		out.append({"rect": local_xform(status_win) * r, "selected": true, "ok": go})
		var spr: Control = actor_nodes.get(a)
		if spr != null and spr.visible:
			out.append({"rect": local_xform(field) * spr.figure_rect(), "selected": true, "ok": go})
	return out


func pointer_targets() -> Array:
	if phase != "target_ally" or core == null:
		return super.pointer_targets()
	var out := []
	for i in core.party.size():
		var idx := i
		var r := Rect2(status_rows.position + Vector2(0, i * HD_STATUS_ROW_H), Vector2(status_rows.size.x, HD_STATUS_ROW_H))
		out.append({"rect": local_xform(status_win) * r, "selected": target_index == i, "select": func() -> void: _point_ally(idx)})
		var spr: Control = actor_nodes.get(core.party[i])
		if spr != null and spr.visible:
			out.append({"rect": local_xform(spr) * Rect2(Vector2.ZERO, spr.size), "selected": target_index == i, "select": func() -> void: _point_ally(idx)})
	return out


func _ally_arrow() -> void:
	var b: RPGBattler = core.party[target_index] if target_index >= 0 and target_index < core.party.size() else null
	if b == null or not actor_nodes.has(b):
		return
	var p: Vector2 = actor_nodes[b].figure_rect().position
	target_arrow.position = Vector2(round(actor_nodes[b].point().x - target_arrow.size.x / 2.0), maxf(p.y - 16.0, HD_SIDE_TOP))
	target_arrow.set_meta("base_y", target_arrow.position.y)
	target_arrow.visible = true
	target_arrow.queue_redraw()


func _show_enemy_target() -> void:
	var e: RPGBattler = core.enemies[target_index]
	var s: TextureRect = enemy_nodes.get(e)
	if s != null:
		target_arrow.position = Vector2(round(s.position.x + s.size.x / 2.0 - target_arrow.size.x / 2.0), maxf(s.position.y - 16.0, HD_SIDE_TOP))
		target_arrow.set_meta("base_y", target_arrow.position.y)
		target_arrow.visible = true
		target_arrow.queue_redraw()
	log_win.visible = true
	log_label.text = e.name
	select_win.visible = false
	cmd_win.visible = true


func _update(delta: float) -> void:
	super._update(delta)
	if target_arrow != null and target_arrow.visible:
		target_arrow.position.y = target_arrow.get_meta("base_y", 0.0) + (2.0 if int(_t * 4) % 2 == 0 else 0.0)
