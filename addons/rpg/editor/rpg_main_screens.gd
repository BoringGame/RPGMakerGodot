@tool
extends RefCounted
## The kit's main screens, by tab id ("RPG", "Database").
##
## Godot 4.8 gives every main screen its own dock: add_child on
## EditorInterface.get_editor_main_screen() still works, but that call now returns a
## compatibility container with no children, so one screen can no longer find its sibling by
## node name. Both plugins register their screen here in _enter_tree and look each other up by
## id. Every lookup still has to cope with null: the companion plugin may be off, or already
## gone at shutdown.

const KEY := "rpg_main_screens"


static func register(id: String, node: Node) -> void:
	var reg: Dictionary = Engine.get_meta(KEY, {})
	reg[id] = node
	Engine.set_meta(KEY, reg)


static func unregister(id: String) -> void:
	if not Engine.has_meta(KEY):
		return
	var reg: Dictionary = Engine.get_meta(KEY, {})
	reg.erase(id)
	if reg.is_empty():
		Engine.remove_meta(KEY)


## The screen registered for id, or null when its plugin is off (or has already left).
static func screen(id: String) -> Node:
	var reg: Dictionary = Engine.get_meta(KEY, {})
	var node: Variant = reg.get(id)
	return node if is_instance_valid(node) else null
