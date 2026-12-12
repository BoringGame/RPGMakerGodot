extends "res://addons/rpg/runtime/ui/game_over.gd"
## 1280x720-native game over screen for the "godot" style. Behaviour (music, fade, input, close) is
## inherited from the default game_over.gd; only _build's layout is rebuilt for the large canvas.

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var sys: Dictionary = rpg.data.system if rpg and rpg.data else {}
	var img := str(sys.get("gameover_image", ""))
	var tex: Texture2D = rpg.ui.load_texture("gameover", img) if rpg and rpg.ui and img != "" else null
	if tex != null:
		full_rect_texture(tex)
	else:
		full_rect_texture(gradient_texture(Color(0, 0, 0), Color(0, 0, 0), Color(0.28, 0.02, 0.04)))
		var l := make_label(self, Vector2(0, RPGUIConfig.area_height * 0.38), term("game_over", "Game Over"), 72, Color(0.95, 0.85, 0.85), RPGUIConfig.area_width, HORIZONTAL_ALIGNMENT_CENTER)
		l.size.y = 96
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0.35, 0, 0))
		l.add_theme_constant_override("outline_size", 12)
	_hint = make_label(self, Vector2(0, RPGUIConfig.area_height * 0.62), term("press_button", "Press a button"), RPGUIConfig.small_font_size, Color(1, 1, 1, 0.7), RPGUIConfig.area_width, HORIZONTAL_ALIGNMENT_CENTER)
	_hint.size.y = 48
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.visible = false
	var music: Variant = system_music("game_over")
	if music == null:
		music = system_music("defeat")
	if rpg and rpg.audio:
		rpg.audio.stop_bgm()
		if rpg.audio.has_method("stop_bgs"):
			rpg.audio.stop_bgs()
		if music != null:
			rpg.audio.play_me(music)
		else:
			play("game_over")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.6)
	if auto_mode():
		close.call_deferred()
