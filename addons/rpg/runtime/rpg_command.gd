@tool
class_name RPGCommand
extends RefCounted
## Base class for every event command, built-in or custom.
## A command is a descriptor (form + JSON shape) plus a run function. See the spec's Extension API.
##
##   static func descriptor() -> Dictionary   # {type, schema_version, category, label, fields}
##   func summary(args: Dictionary) -> String
##   func run(ctx: RPGContext, args: Dictionary) -> RPGResult   # may await; must honour ctx cancellation

## Filled by the registry from descriptor().
var desc: Dictionary = {}
## The extension that provides this command ("builtin" for the addon's own commands).
var extension_id := "builtin"


static func descriptor() -> Dictionary:
	return {}


func summary(args: Dictionary) -> String:
	return "%s" % desc.get("label", args.get("type", "?"))


func run(_ctx: RPGContext, _args: Dictionary) -> RPGResult:
	return RPGResult.ok()


## Nested command lists this command owns, as [{label, list}] (used by the editor tree and validator).
func child_lists(args: Dictionary) -> Array:
	var out := []
	for f in desc.get("fields", []):
		if f.get("kind", "") == "commands" and args.get(f.key) is Array:
			out.append({"label": f.get("label", f.key), "key": f.key, "list": args[f.key]})
	return out


## Fills missing fields with descriptor defaults (never removes unknown fields).
func with_defaults(args: Dictionary) -> Dictionary:
	return RPGCommand.apply_defaults(desc, args)


## The fields of a command the editor has just inserted: the descriptor defaults, except where
## a field names another starting value for new commands ("new_default"). "default" stays what a
## missing field means, so stored commands keep their behaviour when only the starting value
## of new ones should change (Show Choices' "When cancelled", issue #157).
func new_args() -> Dictionary:
	var out := {"type": str(desc.get("type", ""))}
	for f in desc.get("fields", []):
		var k: String = f.get("key", "")
		if k != "" and f.has("new_default"):
			out[k] = RPGJson.deep_copy(f.new_default)
	return with_defaults(out)


static func apply_defaults(d: Dictionary, args: Dictionary) -> Dictionary:
	var out := args.duplicate()
	for f in d.get("fields", []):
		var k: String = f.get("key", "")
		if k != "" and not out.has(k) and f.has("default"):
			out[k] = RPGJson.deep_copy(f.default)
	return out


## Structural checks against the descriptor. Returns an Array of {severity, field, message}.
func validate(args: Dictionary) -> Array:
	var problems := []
	var fields: Array = desc.get("fields", [])
	for f in fields:
		var k: String = f.get("key", "")
		if not _visible(f, args, fields):
			continue
		var has := args.has(k) and args[k] != null
		if f.get("required", false) and not has:
			problems.append({"severity": "error", "field": k, "message": RPGI18n.TF("'%s' is required.", [RPGI18n.T(str(f.get("label", k)))])})
			continue
		if not has:
			continue
		var v: Variant = args[k]
		match f.get("kind", ""):
			"int", "float":
				if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT and not (v is Dictionary and (v.has("variable") or v.has("pointer") or v.has("random") or v.has("game_data"))):
					problems.append({"severity": "error", "field": k, "message": RPGI18n.TF("'%s' must be a number.", [RPGI18n.T(str(f.get("label", k)))])})
				elif typeof(v) != TYPE_DICTIONARY:
					if f.has("min") and float(v) < float(f.min):
						problems.append({"severity": "error", "field": k, "message": RPGI18n.TF("'%s' must be at least %s.", [RPGI18n.T(str(f.get("label", k))), f.min])})
					if f.has("max") and float(v) > float(f.max):
						problems.append({"severity": "error", "field": k, "message": RPGI18n.TF("'%s' must be at most %s.", [RPGI18n.T(str(f.get("label", k))), f.max])})
			"bool":
				if typeof(v) != TYPE_BOOL:
					problems.append({"severity": "error", "field": k, "message": RPGI18n.TF("'%s' must be true or false.", [RPGI18n.T(str(f.get("label", k)))])})
			"text", "multiline", "tile_key":
				if typeof(v) != TYPE_STRING:
					problems.append({"severity": "error", "field": k, "message": RPGI18n.TF("'%s' must be text.", [RPGI18n.T(str(f.get("label", k)))])})
			"choice":
				if not f.get("options", []).has(v):
					problems.append({"severity": "error", "field": k, "message": RPGI18n.TF("'%s' must be one of %s.", [RPGI18n.T(str(f.get("label", k))), ", ".join(PackedStringArray(f.get("options", [])))])})
			"commands":
				if typeof(v) != TYPE_ARRAY:
					problems.append({"severity": "error", "field": k, "message": RPGI18n.TF("'%s' must be a command list.", [RPGI18n.T(str(f.get("label", k)))])})
			"location":
				if not (v is Dictionary and v.has("map") and v.get("position") is Array and v.position.size() == 2):
					problems.append({"severity": "error", "field": k, "message": RPGI18n.TF("'%s' must be {map, position: [x, y]}.", [RPGI18n.T(str(f.get("label", k)))])})
	return problems


## Whether a field shows for these args. A show_if key the args do not carry falls back to that
## field's descriptor default, so commands saved before a gated field existed still check the
## branch the default picks (same as with_defaults).
static func _visible(f: Dictionary, args: Dictionary, fields: Array = []) -> bool:
	if not f.has("show_if"):
		return true
	var cond: Dictionary = f.show_if
	var gate := str(cond.get("key", ""))
	var actual: Variant = args.get(gate)
	if not args.has(gate):
		for s in fields:
			if s is Dictionary and str(s.get("key", "")) == gate and s.has("default"):
				actual = s.default
				break
	if cond.has("equals"):
		if cond.equals is Array:
			return cond.equals.has(actual)
		return actual == cond.equals
	return true


## Helper for summaries: short text for sounds, operands, locations.
static func describe_operand(v: Variant) -> String:
	if v is Dictionary and v.has("variable"):
		return "[%s]" % v.variable
	if v is Dictionary and v.has("pointer"):
		return "[*%s]" % v.pointer
	if v is Dictionary and v.get("self_variable") is Dictionary:
		var sv: Dictionary = v.self_variable
		var who := str(sv.get("event", "this"))
		if str(sv.get("map", "")) != "":
			who = "%s@%s" % [who, sv.map]
		return "%s.%s" % [who, sv.get("name", "?")]
	if v is Dictionary and v.get("random") is Array and v.random.size() == 2:
		return "random %s..%s" % [v.random[0], v.random[1]]
	if v is Dictionary and v.get("game_data") is Dictionary:
		var g: Dictionary = v.game_data
		var bits := PackedStringArray([str(g.get("kind", ""))])
		for k in ["id", "target", "index", "slot", "what", "which", "timer", "field"]:
			if str(g.get(k, "")) != "":
				bits.append(str(g[k]))
		return "(%s)" % " ".join(bits)
	return str(v)


static func describe_location(v: Variant) -> String:
	if v is Dictionary and v.has("map"):
		var p: Array = v.get("position", [0, 0])
		return "%s (%s, %s)" % [describe_operand(v.map), describe_operand(p[0]), describe_operand(p[1])]
	return str(v)


## Shared description of one move-route step, used by the command summary and the editor.
## Values that are author data (sheet names, file names, coordinates) stay untouched.
static func describe_route_step(s: Variant) -> String:
	if not (s is Dictionary):
		return "? %s" % str(s)
	if s.has("step"):
		return RPGI18n.TF("Move %s", [RPGI18n.T(str(s.step).replace("_", " "))])
	if s.has("turn"):
		return RPGI18n.TF("Turn %s", [RPGI18n.T(str(s.turn).replace("_", " "))])
	if s.has("jump"):
		return RPGI18n.TF("Jump %s", [str(s.jump)])
	if s.has("wait"):
		return RPGI18n.TF("Wait %s s", [str(s.wait)])
	if s.has("speed"):
		var n: Variant = s.speed
		if typeof(n) in [TYPE_INT, TYPE_FLOAT] and int(n) >= 1 and int(n) <= 6:
			return RPGI18n.TF("Speed %s", [RPGI18n.T(str(RPGCharacter.SPEED_LABELS[int(n) - 1]))])
		return RPGI18n.TF("Speed %s", [str(n)])
	if s.has("frequency"):
		return RPGI18n.TF("Frequency %s", [str(s.frequency)])
	if s.has("graphic"):
		var g: Variant = s.graphic
		return RPGI18n.TF("Graphic %s", [("%s #%s" % [g.get("sheet", ""), g.get("index", 0)]) if g is Dictionary else RPGI18n.T("none")])
	if s.has("opacity"):
		return RPGI18n.TF("Opacity %s", [str(s.opacity)])
	if s.has("switch"):
		return RPGI18n.TF("Switch [%s] %s", [s.switch, RPGI18n.T("ON" if s.get("value", true) else "OFF")])
	if s.has("sound"):
		var snd: Variant = s.sound
		return RPGI18n.TF("Sound %s", [snd.get("file", snd.get("role", "")) if snd is Dictionary else str(snd)])
	if s.has("slide"):
		return RPGI18n.TF("Slide %s", [RPGI18n.T(str(s.slide).replace("_", " "))])
	if s.has("move_to"):
		var target: Variant = s.move_to
		return RPGI18n.TF("Move to %s", [("(%d, %d)" % [target[0], target[1]]) if target is Array and target.size() >= 2 else str(target)])
	if s.has("call"):
		var c: Variant = s.call
		return RPGI18n.TF("Call %s", [str(c.get("method", "")) if c is Dictionary else str(c)])
	if s.has("speed_up"):
		return RPGI18n.T("Speed up")
	if s.has("speed_down"):
		return RPGI18n.T("Speed down")
	if s.has("frequency_up"):
		return RPGI18n.T("Frequency up")
	if s.has("frequency_down"):
		return RPGI18n.T("Frequency down")
	if s.has("opacity_up"):
		return RPGI18n.T("Opacity up")
	if s.has("opacity_down"):
		return RPGI18n.T("Opacity down")
	for k in ["walk_anim", "step_anim", "direction_fix", "through"]:
		if s.has(k):
			return RPGI18n.TF("%s %s", [RPGI18n.T(str(k).replace("_", " ").capitalize()), RPGI18n.T("ON" if s[k] else "OFF")])
	if s.has("hide"):
		return RPGI18n.T("Hide" if s.hide else "Show")
	return "? %s" % JSON.stringify(s)
