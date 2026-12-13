@tool
class_name RPGI18n
extends RefCounted
## UI text tables for the editor and runtime.
##
## English source text is the key: a table maps it to one language. res://addons/rpg/i18n/locales.json
## is the registry of languages (code -> display name, table path, summary separator) and names the
## default. Tables are generated from res://addons/rpg/i18n/ui_text.tsv by tools/build_i18n.gd, one
## column per language. A language without a table (the source language) shows the source unchanged.
## Game terms live in rpg/database/terms.json; this class covers the strings hard-coded in the editor
## and UI. The headless test runner pins en (tests/run_tests.gd), so English assertions keep passing.

const LOCALES_PATH := "res://addons/rpg/i18n/locales.json"
const RULES_PATH := "res://addons/rpg/i18n/summary_rules.json"

static var _locale := ""
static var _pinned := false
static var _registry_loaded := false
static var _locales: Dictionary = {}
static var _default_locale := ""
static var _source_locale := "en"
static var _table: Dictionary = {}
static var _table_locale := ""
static var _warned_missing := ""
static var _rules: Array = []
static var _timers: Array = []
static var _placeholder_re: RegEx = null
static var _message_patterns: Array = []
static var _message_patterns_locale := ""
static var _message_cache: Dictionary = {}
const MESSAGE_CACHE_LIMIT := 1024


## Sets the UI language (a code registered in locales.json). An empty or unknown code falls
## back to the registry default. RPG.boot calls this with the project's fallback_locale.
static func set_language(code: String) -> void:
	if _pinned:
		return
	_apply_language(code)


## Pins the language and ignores later set_language() calls. The headless test runner pins
## "en" so project boot (which asks for zh_CN) cannot turn test labels Chinese.
static func pin_language(code: String) -> void:
	_pinned = true
	_apply_language(code)


## The fallback language a project.json declares for text the game builds in code (command
## errors, extension labels): "fallback_locale", or the older "ui_locale" name, or the
## registry default. Game content and terms.json never go through it.
static func project_fallback(project: Dictionary) -> String:
	var code := str(project.get("fallback_locale", project.get("ui_locale", "")))
	return resolve_locale(code) if code != "" else default_locale()


## True while a caller (the test runner) owns the language.
static func is_pinned() -> bool:
	return _pinned


static func _apply_language(code: String) -> void:
	_locale = resolve_locale(code)


## The registered code for `code`, or the default when it is unknown. The usual spellings
## ("zh-CN", "zh_cn") resolve to a registered "zh_CN" instead of silently falling back.
static func resolve_locale(code: String) -> String:
	_load_registry()
	var c := code.strip_edges()
	if _locales.is_empty():
		return c if c != "" else "en"
	if _locales.has(c):
		return c
	var key := _matching_locale(c)
	if key != "":
		return key
	return default_locale()


## The UI language for a Godot editor interface language ("en", "zh_CN", ...): the registered
## code when the kit has a table for it, else the source language (English), so a Chinese-only
## kit does not show Chinese to someone whose editor is in Japanese. An empty code returns ""
## and the caller decides (the editor plugin then falls back to the project's fallback_locale).
## Godot reports CJK editor languages at language level ("zh_Hans", "zh_Hant"), not as a
## registered code, so the same-language table is tried before falling back.
static func for_editor(code: String) -> String:
	var c := code.strip_edges()
	if c == "":
		return ""
	if has_locale(c):
		return resolve_locale(c)
	var m := _matching_locale(c)
	if m != "":
		return m
	var lang := _language_part(c)
	for known in _locales:
		if _language_part(str(known)) == lang:
			return str(known)
	return source_locale()


## "zh_Hans" -> "zh", "zh-CN" -> "zh", "en" -> "en".
static func _language_part(code: String) -> String:
	var parts := code.to_lower().replace("-", "_").split("_")
	return parts[0] if parts.size() > 0 else ""


static func _matching_locale(code: String) -> String:
	var want := code.to_lower().replace("-", "_")
	for known in _locales:
		if str(known).to_lower().replace("-", "_") == want:
			return str(known)
	return ""


static func language() -> String:
	if _locale == "":
		_locale = default_locale()
	return _locale


## Every registered language code, in registry order (new-project dialogs list it as-is).
static func locales() -> Array:
	_load_registry()
	return _locales.keys()


static func has_locale(code: String) -> bool:
	_load_registry()
	return _locales.has(code)


## The language the source strings are written in; T() returns their text unchanged.
static func source_locale() -> String:
	_load_registry()
	return _source_locale


static func default_locale() -> String:
	_load_registry()
	if _default_locale != "" and _locales.has(_default_locale):
		return _default_locale
	if _locales.has(_source_locale):
		return _source_locale
	return "en"


static func locale_name(code: String) -> String:
	_load_registry()
	if _locales.has(code):
		return str((_locales[code] as Dictionary).get("name", code))
	return code


## The generated table for a language, or "" when it uses the source text.
static func table_path(code: String) -> String:
	_load_registry()
	if _locales.has(code):
		return str((_locales[code] as Dictionary).get("table", ""))
	return ""


static func has_table(code := "") -> bool:
	var c := code if code != "" else language()
	var path := table_path(c)
	return path != "" and FileAccess.file_exists(path)


static func _load_registry() -> void:
	if _registry_loaded:
		return
	_registry_loaded = true
	_locales.clear()
	_source_locale = "en"
	_default_locale = ""
	if not FileAccess.file_exists(LOCALES_PATH):
		return
	var f := FileAccess.open(LOCALES_PATH, FileAccess.READ)
	if f == null:
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not d is Dictionary:
		push_error("RPGI18n: cannot parse " + LOCALES_PATH)
		return
	_source_locale = str(d.get("source", "en"))
	_default_locale = str(d.get("default", ""))
	var list: Variant = d.get("locales", {})
	if not list is Dictionary:
		return
	for code in list:
		var raw: Variant = list[code]
		var cfg: Dictionary = raw if raw is Dictionary else {}
		_locales[str(code)] = {
			"name": str(cfg.get("name", code)),
			"table": str(cfg.get("table", "")),
			"separator": str(cfg.get("separator", ": ")),
		}


## What TS() joins "Label" and value with. Chinese uses the full-width colon.
static func _separator() -> String:
	_load_registry()
	var c := language()
	if _locales.has(c):
		return str((_locales[c] as Dictionary).get("separator", ": "))
	return ": "


## Translates one exact source string. Unknown strings (player names, map names, authored
## text) are returned unchanged.
static func T(text: String) -> String:
	if text == "" or language() == _source_locale:
		return text
	_load_table()
	return str(_table.get(text, text))


## Translates a format string and fills it: TF("Saved %s", [name]). The table must keep
## the same % placeholders as the source.
static func TF(template: String, args: Array) -> String:
	var fmt := T(template)
	if args.is_empty():
		return fmt
	return fmt % args


## Translates a command summary. Whole summaries are looked up first ("Erase Event"),
## then the part before the first ": " ("Text: hello" -> "文本：hello"). Values after the
## colon (names, numbers, file names) are never touched. Summaries built from a template
## without a colon (a condition branch, Switch 3 = ON, Timer 2: Start) go through the
## pattern table below, so the 94 command files stay unchanged.
static func TS(text: String) -> String:
	if text == "" or language() == _source_locale:
		return text
	_load_table()
	# A declared language with no table yet (or an unreadable one) must not half-rewrite
	# summaries: show the source text until its table is built.
	if _table.is_empty():
		return text
	# Comment summaries are "// <authored text>": never rewrite player-written words.
	if text.begins_with("//"):
		return text
	if has(text):
		return T(text)
	# Timers build "Timer 1: Start", which the colon rule would leave half English.
	if text.begins_with("Timer "):
		for rule in _timer_rules():
			var tre: RegEx = rule[0]
			if tre.search(text) != null:
				return tre.sub(text, rule[1], true)
	var i := text.find(": ")
	if i > 0:
		var head := text.substr(0, i)
		var value := text.substr(i + 2)
		if has(head):
			# A condition branch is "If: <sentence>". The sentence (Switch [x] is ON,
			# Party has [x], ...) is described by summary_rules; translate it before
			# joining, otherwise the colon path leaves it in English.
			var translated := _apply_rules(value)
			if translated != value:
				return T(head) + _separator() + translated
			return T(head) + _separator() + value
	for rule in _summary_rules():
		var re: RegEx = rule[0]
		if re.search(text) != null:
			return re.sub(text, rule[1], true)
	return text


## Applies the sentence pattern table to one string, or returns it unchanged.
static func _apply_rules(text: String) -> String:
	for rule in _summary_rules():
		var re: RegEx = rule[0]
		if re.search(text) != null:
			return re.sub(text, rule[1], true)
	return text


## Translates a message whose values are already substituted: "Slot 3 is empty." matches the
## table template "Slot %d is empty." and keeps the 3. Exact entries win. This is the path for
## validator problems and RPGResult errors, which build their text at the call site; the table
## still owns the wording, and check_i18n requires every literal at those calls to be in it.
## Unknown text, the source language and a missing table all return the text unchanged.
static func TM(text: String) -> String:
	if text == "" or language() == _source_locale:
		return text
	_load_table()
	if _table.is_empty():
		return text
	if _table.has(text):
		return str(_table[text])
	if _message_cache.has(text):
		return str(_message_cache[text])
	var out := _match_message(text)
	if _message_cache.size() >= MESSAGE_CACHE_LIMIT:
		_message_cache.clear()
	_message_cache[text] = out
	return out


static func _match_message(text: String) -> String:
	_build_message_patterns()
	for entry in _message_patterns:
		var re: RegEx = entry[0]
		var m := re.search(text)
		if m != null:
			return _fill_message(str(entry[1]), m, int(entry[2]))
	return text


## Compiles the table templates that contain placeholders into anchored RegExes, longest
## first so a specific message wins over a shorter one that happens to share a prefix.
## Keys without real words (e.g. "%s") are skipped: they would match anything.
static func _build_message_patterns() -> void:
	var code := language()
	if _message_patterns_locale == code:
		return
	_message_patterns_locale = code
	_message_patterns.clear()
	_message_cache.clear()
	var keys: Array = []
	for k in _table:
		var key := str(k)
		if not key.contains("%") or _literal_chars(key) < 8 or not _has_words(key):
			continue
		keys.append(key)
	keys.sort_custom(func(a, b): return str(a).length() > str(b).length())
	for key in keys:
		var built := _compile_message(str(key))
		if built.is_empty():
			continue
		var re := RegEx.new()
		if re.compile(str(built[0])) == OK:
			_message_patterns.append([re, str(_table[key]), int(built[1])])


static func _literal_chars(key: String) -> int:
	return _placeholder_regex().sub(key.replace("%%", ""), "", true).strip_edges().length()


static func _has_words(key: String) -> bool:
	var re := RegEx.new()
	re.compile("[A-Za-z]{2,}")
	return re.search(key) != null


## Turns "Slot %d is empty." into ^Slot ([\s\S]*?) is empty.$. A lone % (a percent sign that
## is not a placeholder) makes the key unusable as a template, so it is skipped.
static func _compile_message(key: String) -> Array:
	var pre := _placeholder_regex()
	var out := "^"
	var i := 0
	var count := 0
	while i < key.length():
		var c := key[i]
		if c == "%":
			if i + 1 < key.length() and key[i + 1] == "%":
				out += "%"
				i += 2
				continue
			var m := pre.search(key, i)
			if m == null or m.get_start() != i:
				return []
			out += "([\\s\\S]*?)"
			count += 1
			i = m.get_end()
			continue
		out += _regex_escape(c)
		i += 1
	if count == 0:
		return []
	return [out + "$", count]


## Puts the captured values back into the translation. Placeholders are filled in order;
## "%2$s" picks a specific captured value, so a translation may reorder the sentence.
static func _fill_message(translation: String, m: RegExMatch, count: int) -> String:
	var pre := _placeholder_regex()
	var out := ""
	var i := 0
	var next_group := 1
	while i < translation.length():
		var c := translation[i]
		if c == "%":
			if i + 1 < translation.length() and translation[i + 1] == "%":
				out += "%"
				i += 2
				continue
			var pm := pre.search(translation, i)
			if pm != null and pm.get_start() == i:
				var spec := pm.get_string()
				var group := next_group
				var dollar := spec.find("$")
				if dollar > 1:
					group = int(spec.substr(1, dollar - 1))
				if group >= 1 and group <= count:
					out += m.get_string(group)
				next_group += 1
				i = pm.get_end()
				continue
		out += c
		i += 1
	return out


static func _placeholder_regex() -> RegEx:
	if _placeholder_re == null:
		_placeholder_re = RegEx.new()
		_placeholder_re.compile("%(?:\\d+\\$)?[-+ #0]*\\d*(?:\\.\\d+)?[sdfvx]")
	return _placeholder_re


static func _regex_escape(c: String) -> String:
	if "\\^$.|?*+()[]{}".contains(c):
		return "\\" + c
	return c


## Pattern table for summaries that are sentences rather than "Label: value". The
## patterns live in summary_rules.json so a new command summary is a data edit, not code.
static func _summary_rules() -> Array:
	if not _rules.is_empty():
		return _rules
	_rules = _compile_rules("summary")
	return _rules


static func _timer_rules() -> Array:
	if not _timers.is_empty():
		return _timers
	_timers = _compile_rules("timer")
	return _timers


static func _compile_rules(section: String) -> Array:
	if not FileAccess.file_exists(RULES_PATH):
		return []
	var f := FileAccess.open(RULES_PATH, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not d is Dictionary or not d.has(section):
		return []
	var out: Array = []
	for r in d[section]:
		if not r is Array or r.size() < 2:
			continue
		var re := RegEx.new()
		if re.compile(str(r[0])) == OK:
			out.append([re, str(r[1])])
	return out


static func has(text: String) -> bool:
	_load_table()
	return _table.has(text)


## Loads the table for the current language, once per language switch. A missing or broken
## table is reported once instead of silently leaving every label in the source language.
static func _load_table() -> void:
	var code := language()
	if _table_locale == code:
		return
	_table_locale = code
	_table.clear()
	var path := table_path(code)
	if path == "":
		return
	if not FileAccess.file_exists(path):
		if _warned_missing != path:
			_warned_missing = path
			push_warning("RPGI18n: no text table for %s (%s)" % [code, path])
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary:
		if _warned_missing != path:
			_warned_missing = path
			push_error("RPGI18n: cannot parse " + path)
		return
	for k in d:
		_table[str(k)] = str(d[k])