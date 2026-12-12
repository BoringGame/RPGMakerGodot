extends "res://addons/rpg/runtime/ui/rpg_ui_screen.gd"
## Title screen laid out natively for the 1280x720 "godot" style. Same behaviour as the default
## title_screen.gd, but coordinates and fonts are sized for the large canvas instead of the 320x240
## base. Enabled for a project by pointing project.json "scenes".title here.
## List row height and font size come from Database > System 2 (RPGUIConfig.row / .font_size).

signal chosen(choice: String)

const CHOICES := ["new_game", "continue", "options"]
const TITLE_FONT := 72

var list: Control
var has_saves := false
var _name_label: Label


func _build() -> void:
	var sys: Dictionary = rpg.data.system if rpg and rpg.data else {}
	var img := str(sys.get("title_image", ""))
	var tex: Texture2D = rpg.ui.load_texture("title", img) if rpg and rpg.ui and img != "" else null
	var draw_title := bool(sys.get("draw_title", true))
	if tex != null:
		full_rect_texture(tex)
		if draw_title:
			_title(sys)
	else:
		var bg := ColorRect.new()
		bg.color = Color.BLACK
		bg.size = Vector2(RPGUIConfig.area_width, RPGUIConfig.area_height)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
		if draw_title:
			_title(sys)
	has_saves = _any_save()
	# Command window centred on the canvas: width 240, centred at x = area_width / 2.
	var win_w := 240.0
	var win_h := 24.0 + CHOICES.size() * RPGUIConfig.row
	var win := make_window(Rect2((RPGUIConfig.area_width - win_w) / 2.0, 464, win_w, win_h))
	list = make_list(win, Rect2(12, 12, win_w - 24, CHOICES.size() * RPGUIConfig.row))
	list.row_h = RPGUIConfig.row
	list.set_items([
		{"text": term("new_game", "New Game")},
		{"text": term("continue", "Continue"), "enabled": has_saves},
		{"text": term("options", "Options")},
	])
	if has_saves:
		list.select(1)
	var music: Variant = system_music("title")
	if music != null and rpg and rpg.audio:
		rpg.audio.play_bgm(music)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)


## Game name centred near the top of the 1280x720 canvas.
func _title(sys: Dictionary) -> void:
	var title := str(sys.get("title", ""))
	if title == "" and rpg and rpg.data:
		title = str(rpg.data.project.get("name", "")) if rpg.data.project.get("name", "") != "" else "RPG"
	_name_label = make_label(self, Vector2(0, 169), title, TITLE_FONT, Color.WHITE, RPGUIConfig.area_width, HORIZONTAL_ALIGNMENT_CENTER)


func _any_save() -> bool:
	if rpg == null or rpg.saves == null:
		return false
	for i in range(1, rpg.saves.MAX_SLOTS + 1):
		if rpg.saves.exists(i):
			return true
	return false


func handle_action(a: String) -> void:
	match a:
		"up", "down":
			if list.move(0, -1 if a == "up" else 1):
				play("cursor")
		"ok":
			choose(CHOICES[list.index])


## Picks a command as if the player pressed OK on it.
func choose(choice: String) -> void:
	if not input_enabled:
		return
	if choice == "continue" and not has_saves:
		play("buzzer")
		return
	play("decision")
	if choice == "options":
		input_enabled = false
		var node := open_sub("options")
		if node != null and node.has_signal("closed"):
			await node.closed
			close_sub(node)
		input_enabled = true
		return
	input_enabled = false
	chosen.emit(choice)
