@tool
class_name RPGI18n
extends RefCounted
## Editor and runtime UI text table (phase 1: English source -> Simplified Chinese).
##
## The table is generated from res://addons/rpg/i18n/zh_CN.source.tsv into
## res://addons/rpg/i18n/zh_CN.json (tools/build_i18n.gd). English source text is the key,
## so a missing entry simply shows the original English. Game terms stay in
## rpg/database/terms.json; this table covers the strings hard-coded in the editor and UI.
##
## The default language is zh_CN when the table exists, otherwise en. The headless test
## runner pins en (tests/run_tests.gd), so English assertions keep passing.

const TABLE_PATH := "res://addons/rpg/i18n/zh_CN.json"
const RULES_PATH := "res://addons/rpg/i18n/summary_rules.json"
const DEFAULT_LOCALE := "zh_CN"

static var _locale := ""
static var _pinned := false
static var _table: Dictionary = {}
static var _table_loaded := false
static var _rules: Array = []
static var _timers: Array = []


## Sets the UI language ("en" or "zh_CN"). An empty or unknown code falls back to the
## default for this build. RPG.boot calls this with the project's ui_locale.
static func set_language(code: String) -> void:
	if _pinned:
		return
	_apply_language(code)


## Pins the language and ignores later set_language() calls. The headless test runner pins
## "en" so project boot (which asks for zh_CN) cannot turn test labels Chinese.
static func pin_language(code: String) -> void:
	_pinned = true
	_apply_language(code)


## True while a caller (the test runner) owns the language.
static func is_pinned() -> bool:
	return _pinned


static func _apply_language(code: String) -> void:
	var c := code.strip_edges()
	if c == "" or (c != "en" and c != "zh_CN"):
		c = DEFAULT_LOCALE if available() else "en"
	_locale = c


static func language() -> String:
	if _locale == "":
		_locale = DEFAULT_LOCALE if available() else "en"
	return _locale


static func available() -> bool:
	return FileAccess.file_exists(TABLE_PATH)


## Translates one exact source string. Unknown strings (player names, map names, authored
## text) are returned unchanged.
static func T(text: String) -> String:
	if text == "" or language() == "en":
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
	if text == "" or language() == "en":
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
				return T(head) + "：" + translated
			return T(head) + "：" + value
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


static func _load_table() -> void:
	if _table_loaded:
		return
	_table_loaded = true
	if not FileAccess.file_exists(TABLE_PATH):
		return
	var f := FileAccess.open(TABLE_PATH, FileAccess.READ)
	if f == null:
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		for k in d:
			_table[str(k)] = str(d[k])
