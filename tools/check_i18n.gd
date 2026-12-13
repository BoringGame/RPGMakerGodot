extends SceneTree
## Checks the translation tables and their usage. Run after editing ui_text.tsv or UI text:
##   godot --headless --path . --script res://tools/check_i18n.gd
##
## Reports problems and exits non-zero for any of them:
##   1. a translation whose % placeholders differ from the English source;
##   2. a locale table out of sync with its ui_text.tsv column (run tools/build_i18n.gd);
##   3. a TSV language column that is not registered, or a registered table with no column;
##   4. UI-looking string literals assigned in editor/runtime code without RPGI18n.T().

const TSV_PATH := "res://addons/rpg/i18n/ui_text.tsv"
const SOURCE_DIRS := ["res://addons/rpg", "res://scenes"]
const SENTINEL := "\u0001"

var _errors := 0
var _tsv: Dictionary = {}


func _initialize() -> void:
	if not _read_tsv():
		quit(1)
		return
	var tables := {}
	for code in RPGI18n.locales():
		var path := RPGI18n.table_path(str(code))
		if path == "":
			continue
		var loaded := _load_json(path)
		if loaded.is_empty():
			quit(1)
			return
		tables[str(code)] = loaded
		_check_placeholders(loaded, str(code))
		_check_tsv_sync(str(code), loaded)
	_check_tsv_columns()
	if tables.is_empty():
		_fail("no language table is registered in locales.json")
		quit(1)
		return
	var table: Dictionary = _primary_table(tables)
	_check_direct_literals(table)
	_check_message_sinks(table)
	_check_message_calls(table)
	_check_unwired_table_keys(table)
	_check_concatenated_literals(table)
	_check_empty_hint_wiring()
	_check_translated_args(table)
	_check_choice_labels(table)
	print("%d problem(s) found in %d entries" % [_errors, table.size()])
	quit(1 if _errors > 0 else 0)


## The table the literal scans compare against: the default language, else the first one.
func _primary_table(tables: Dictionary) -> Dictionary:
	var d := RPGI18n.default_locale()
	if tables.has(d):
		return tables[d]
	return tables.values()[0]


## Reads ui_text.tsv once into {locale: {source: translation}} and validates its columns.
func _read_tsv() -> bool:
	if not FileAccess.file_exists(TSV_PATH):
		_fail("missing " + TSV_PATH)
		return false
	var f := FileAccess.open(TSV_PATH, FileAccess.READ)
	if f == null:
		_fail("cannot open " + TSV_PATH)
		return false
	var header := f.get_csv_line("\t")
	if header.size() < 2 or str(header[0]) != "source":
		_fail("bad TSV header: %s" % str(header))
		f.close()
		return false
	var codes: Array = []
	for i in range(1, header.size()):
		var code := str(header[i]).strip_edges()
		if code.is_empty():
			_fail("empty language column %d in the TSV header" % i)
			continue
		if not RPGI18n.has_locale(code):
			_fail("TSV column %s is not registered in locales.json" % code)
			continue
		if _tsv.has(code):
			_fail("duplicate TSV column " + code)
			continue
		_tsv[code] = {}
		codes.append(code)
	while not f.eof_reached():
		var row := f.get_csv_line("\t")
		if row.is_empty():
			continue
		var key := _unescape(str(row[0]))
		if key.is_empty():
			continue
		for i in codes.size():
			var col := i + 1
			var value := _unescape(str(row[col])) if row.size() > col else ""
			_tsv[codes[i]][key] = value
	f.close()
	if codes.is_empty():
		_fail("the TSV has no language columns")
		return false
	return true


## Every registered table needs a TSV column, otherwise regeneration silently drops it.
func _check_tsv_columns() -> void:
	for code in RPGI18n.locales():
		var path := RPGI18n.table_path(str(code))
		if path != "" and not _tsv.has(str(code)):
			_fail("locale %s has a table but no TSV column" % code)


func _fail(msg: String) -> void:
	_errors += 1
	print("FAIL ", msg)


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		_fail("missing " + path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not d is Dictionary:
		_fail("not a JSON object: " + path)
		return {}
	return d


static func _placeholders(s: String) -> Array:
	# %% is a literal percent, not a placeholder. Drop it before matching.
	var re := RegEx.new()
	re.compile("%(?:\\d+\\$)?[sdfv]")
	var out: Array = []
	for m in re.search_all(s.replace("%%", "")):
		out.append(m.get_string())
	out.sort()
	return out


func _check_placeholders(table: Dictionary, code: String) -> void:
	for key in table:
		var a := _placeholders(str(key))
		var b := _placeholders(str(table[key]))
		if a != b:
			_fail("[%s] placeholders %s -> %s in %s" % [code, str(a), str(b), str(key).substr(0, 70)])


## Compares one locale's table with its TSV column (both were read above).
func _check_tsv_sync(code: String, table: Dictionary) -> void:
	if not _tsv.has(code):
		_fail("no TSV column for locale " + code)
		return
	var from_tsv: Dictionary = _tsv[code]
	if from_tsv.size() != table.size():
		_fail("[%s] TSV has %d entries, JSON has %d (run tools/build_i18n.gd)" % [code, from_tsv.size(), table.size()])
	for key in from_tsv:
		if not table.has(key):
			_fail("[%s] TSV source not in JSON: %s" % [code, str(key).substr(0, 70)])
		elif from_tsv[key] != table[key]:
			_fail("[%s] TSV/JSON translation differs: %s" % [code, str(key).substr(0, 70)])
	for key in table:
		if not from_tsv.has(key):
			_fail("[%s] JSON source not in TSV: %s" % [code, str(key).substr(0, 70)])


static func _unescape(s: String) -> String:
	return s.replace("\\\\", SENTINEL).replace("\\n", "\n").replace("\\r", "\r").replace(SENTINEL, "\\")


## Heuristic scan for UI text written straight into a property instead of through T().
## Format strings, symbols and resource paths are excluded; only human-readable English
## sentences are reported. False positives are possible, so inspect before translating.
func _check_direct_literals(table: Dictionary) -> void:
	var re := RegEx.new()
	re.compile("(?:\\.text|\\.tooltip_text|\\.placeholder_text|\\.hint_tooltip|\\.title|\\.empty_hint|\\.prefix)\\s*=\\s*\"([^\"\\n]+)\"|(?:add_item|set_item_text|set_tab_title|OS\\.alert|accept_dialog)\\([^\\n]*?\"([^\"\\n]+)\"|\\bmake_label\\([^\"\\n]*?,\\s*\"([^\"\\n]+)\"\\s*[,)]|draw_string\\([^\\n]*?\"([^\"\\n]+)\"|(?:_toast|show_toast)\\(\"([^\"\\n]+)\"")
	for dir in SOURCE_DIRS:
		for path in _gd_files(dir):
			var f := FileAccess.open(path, FileAccess.READ)
			var lines := f.get_as_text().split("\n")
			f.close()
			for i in lines.size():
				var line: String = lines[i]
				if line.strip_edges().begins_with("#") or "RPGI18n.T" in line:
					continue
				for m in re.search_all(line):
					var s := ""
					for gi in range(1, m.get_group_count() + 1):
						var grp := m.get_string(gi)
						if grp != "":
							s = grp
							break
					if _looks_like_ui_text(s, table):
						_fail("untranslated UI literal %s:%d: %s" % [path.trim_prefix("res://"), i + 1, s.substr(0, 70)])


## True for a human-readable English sentence that is shown to the user but has no table
## entry. Format-only templates, symbols, paths and short labels are ignored.
static func _looks_like_ui_text(s: String, table: Dictionary) -> bool:
	if s.is_empty() or table.has(s):
		return false
	var fmt := RegEx.new()
	fmt.compile("%[-+ #0]*[0-9]*(?:\\.[0-9]+)?[sdifvx]")
	var words := fmt.sub(s, "", true)
	# BBCode tags such as [color=%s] and short prefixes such as "RPG: " are layout, not text.
	var bbcode := RegEx.new()
	bbcode.compile("\\[/?[a-zA-Z][^\\]]*\\]")
	words = bbcode.sub(words, "", true)
	words = words.replace("⚠", "").strip_edges()
	if words.replace(" ", "").replace(".", "").replace("—", "").replace("#", "").replace("(", "").replace(")", "").replace(":", "").is_empty():
		return false
	if words.length() < 4 or not s.contains(" "):
		return false
	if words.ends_with(":") and words.length() < 12:
		return false
	# No English letters at all after stripping placeholders/symbols: a layout template
	# such as "#%d  %s  [%s]  (%d, %d)".
	var letters := RegEx.new()
	letters.compile("[A-Za-z]{2,}")
	if letters.search(words) == null:
		return false
	# A short path / file name is technical; a long sentence that merely mentions a
	# .gd file is still UI text (e.g. the icon-picker hint names generate_icons.gd).
	if s.begins_with("res://") or ((s.contains(".gd") or s.contains(".json")) and not s.contains(" ")):
		return false
	return true


## Catches user-facing messages returned or stored without T() -- the sinks that the
## property check above misses: `return "..."`, `.append("...")`, create_action and
## "message"/"error" fields. Only editor code is scanned: runtime command summaries go
## through TS() and debug/log strings are not UI. Form field label/help dictionaries are
## translated by rpg_form_builder at the point of use, so they are intentionally excluded.
func _check_message_sinks(table: Dictionary) -> void:
	var re := RegEx.new()
	re.compile("\\breturn\\s+\"([^\"\\n]+)\"|\\.append\\(\"([^\"\\n]+)\"|create_action\\(\"([^\"\\n]+)\"|\"(?:message|error)\"\\s*:\\s*\"([^\"\\n]+)\"")
	for path in _gd_files("res://addons/rpg/editor"):
		var f := FileAccess.open(path, FileAccess.READ)
		var lines := f.get_as_text().split("\n")
		f.close()
		for i in lines.size():
			var line: String = lines[i]
			if line.strip_edges().begins_with("#") or "RPGI18n.T" in line:
				continue
			for m in re.search_all(line):
				var s := ""
				for gi in range(1, m.get_group_count() + 1):
					var grp := m.get_string(gi)
					if grp != "":
						s = grp
						break
				if _looks_like_ui_text(s, table):
					_fail("untranslated message sink %s:%d: %s" % [path.trim_prefix("res://"), i + 1, s.substr(0, 70)])
	# core/ builds the user-facing validation messages shown in dialogs, but its plain
	# `return "..."` values are technical IDs/data. Check only the explicit message/error
	# sinks there, so quick-event errors cannot silently stay English again.
	var core_re := RegEx.new()
	core_re.compile("\"(?:message|error)\"\\s*:\\s*\"([^\"\\n]+)\"")
	for path in _gd_files("res://addons/rpg/core"):
		var f := FileAccess.open(path, FileAccess.READ)
		var lines := f.get_as_text().split("\n")
		f.close()
		for i in lines.size():
			var line: String = lines[i]
			if line.strip_edges().begins_with("#") or "RPGI18n.T" in line:
				continue
			for m in core_re.search_all(line):
				var s := m.get_string(1)
				if _looks_like_ui_text(s, table):
					_fail("untranslated message sink %s:%d: %s" % [path.trim_prefix("res://"), i + 1, s.substr(0, 70)])


## A literal that IS in the table but is written straight into a UI sink without T() is
## the "translated but never wired" bug: the Chinese entry exists yet the user still sees
## English. This complements _check_direct_literals, which only reports keys absent from
## the table. Only explicit UI sinks are scanned (no `return`/`.append`, which are ambiguous
## and full of command summaries and data values); runtime command summaries use TS() and
## must not be flagged here.
func _check_unwired_table_keys(table: Dictionary) -> void:
	var re := RegEx.new()
	re.compile("(?:\\.text|\\.tooltip_text|\\.placeholder_text|\\.hint_tooltip|\\.title|\\.empty_hint|\\.prefix)\\s*=\\s*\"([^\"\\n]+)\"|(?:add_item|set_item_text|set_tab_title|OS\\.alert|accept_dialog|create_action|open_choices)\\([^\\n]*?\"([^\"\\n]+)\"|\\bmake_label\\([^\"\\n]*?,\\s*\"([^\"\\n]+)\"\\s*[,)]|\"(?:message|error)\"\\s*:\\s*\"([^\"\\n]+)\"|draw_string\\([^\\n]*?\"([^\"\\n]+)\"|\\bstatus\\s*=\\s*\"([^\"\\n]+)\"|(?:_toast|show_toast)\\(\"([^\"\\n]+)\"")
	for path in _gd_files("res://addons/rpg") + _gd_files("res://scenes"):
		var f := FileAccess.open(path, FileAccess.READ)
		var lines := f.get_as_text().split("\n")
		f.close()
		for i in lines.size():
			var line: String = lines[i]
			if line.strip_edges().begins_with("#") or "RPGI18n.T" in line or "RPGI18n.TF" in line:
				continue
			for m in re.search_all(line):
				var s := ""
				for gi in range(1, m.get_group_count() + 1):
					var grp := m.get_string(gi)
					if grp != "":
						s = grp
						break
				if s == "" or not table.has(s):
					continue
				# Entries whose translation equals the source (format tokens, bare X/Y, ids)
				# carry no translatable words. Skip punctuation-only keys such as ", " / "(%s)".
				if str(table[s]) == s:
					continue
				var fmt := RegEx.new()
				fmt.compile("%[-+ #0]*[0-9]*(?:\\.[0-9]+)?[sdifvx]")
				var core := fmt.sub(s, "", true)
				var letters := RegEx.new()
				letters.compile("[A-Za-z]")
				if letters.search(core) == null:
					continue
				_fail("table key written without T() at %s:%d: %s" % [path.trim_prefix("res://"), i + 1, s.substr(0, 70)])


## Table keys used as `prefix + "literal"` were missed by the assignment/call patterns
## above (e.g. a delete prompt built by appending a second sentence).
func _check_concatenated_literals(table: Dictionary) -> void:
	var re := RegEx.new()
	re.compile("\\+\\s*\"([^\"\\n]+)\"")
	var fmt := RegEx.new()
	fmt.compile("%[-+ #0]*[0-9]*(?:\\.[0-9]+)?[sdifvx]")
	var letters := RegEx.new()
	letters.compile("[A-Za-z]{2,}")
	for path in _gd_files("res://addons/rpg") + _gd_files("res://scenes"):
		var f := FileAccess.open(path, FileAccess.READ)
		var lines := f.get_as_text().split("\n")
		f.close()
		for i in lines.size():
			var line: String = lines[i]
			if line.strip_edges().begins_with("#") or "RPGI18n.T" in line or "RPGI18n.TF" in line:
				continue
			for m in re.search_all(line):
				var raw := m.get_string(1)
				# Source text keeps escapes literal; the JSON table has real newlines/quotes.
				var s := raw.replace("\\n", "\n").replace("\\t", "\t").replace("\\\"", "\"")
				if not table.has(s) or str(table[s]) == s:
					continue
				var core := fmt.sub(s, "", true).strip_edges()
				if letters.search(core) == null:
					continue
				_fail("table key written without T() at %s:%d: %s" % [path.trim_prefix("res://"), i + 1, raw.substr(0, 70)])


## Widget properties fed from schema dictionaries must translate at the consumption point;
## a translated const in the schema alone is not enough (e.g. empty_hint on the sheet picker).
func _check_empty_hint_wiring() -> void:
	var re := RegEx.new()
	re.compile("\\.empty_hint\\s*=\\s*")
	for path in _gd_files("res://addons/rpg"):
		var f := FileAccess.open(path, FileAccess.READ)
		var lines := f.get_as_text().split("\n")
		f.close()
		for i in lines.size():
			var line: String = lines[i]
			if line.strip_edges().begins_with("#") or "RPGI18n.T" in line:
				continue
			if re.search(line) != null:
				_fail("empty_hint assigned without T() at %s:%d" % [path.trim_prefix("res://"), i + 1])


## The format string can be translated while a %s argument carrying a field name is not,
## e.g. TF("Please answer \"%s\".", [a.get("label", key)]) -> 请填写 "Where does it lead?".
## Scan TF(...) calls and flag label arguments from fixed schema/descriptor sources that are
## not wrapped in T(). User data names (choices[i].get("label"), variable/item records) are
## deliberately excluded: those are author-written names and must not be translated.
func _check_translated_args(table: Dictionary) -> void:
	var tf := RegEx.new()
	tf.compile("RPGI18n\\.TF\\(")
	var label_src := RegEx.new()
	# Fixed UI field-name sources: a/f/d/config descriptors, _field(), cmd.desc, tab.config.
	label_src.compile("(?:\\b(?:a|f|d|v|w)\\b|_field\\([^)]*\\)|\\bconfig\\b|cmd\\.desc|\\btab\\.config)\\s*\\.\\s*get\\(\\s*\"label\"|\\b(?:config|tab\\.config)\\s*\\.\\s*label\\b")
	var wrapped := RegEx.new()
	wrapped.compile("RPGI18n\\.T\\(\\s*(?:str\\()?\\s*(?:[\\w]+|_field\\([^)]*\\)|config|tab\\.config|cmd\\.desc)\\b")
	for path in _gd_files("res://addons/rpg"):
		var f := FileAccess.open(path, FileAccess.READ)
		var lines := f.get_as_text().split("\n")
		f.close()
		for i in lines.size():
			var line: String = lines[i]
			if line.strip_edges().begins_with("#") or tf.search(line) == null:
				continue
			# Only inspect the argument list inside each TF(...) call on this line.
			for call in tf.search_all(line):
				var args := _paren_slice(line, call.get_end() - 1)
				for m in label_src.search_all(args):
					# If the label source itself is inside a T(...) call, it is translated.
					var start := m.get_start()
					var prefix := args.substr(0, start)
					if wrapped.search(prefix.substr(max(0, prefix.length() - 60))) != null:
						continue
					_fail("untranslated field name in TF argument at %s:%d: %s" % [path.trim_prefix("res://"), i + 1, line.strip_edges().substr(0, 90)])
					break


## OptionButton labels come from a descriptor's option_labels, or from capitalising the
## option values when no labels exist. The form builder feeds each through T(); a label
## missing from the table renders as English ("Increase", "Rain", ...). Flag those so the
## command editor's dropdowns stay Chinese as options are added.
func _check_choice_labels(table: Dictionary) -> void:
	var choice_re := RegEx.new()
	choice_re.compile("\"kind\"\\s*:\\s*\"choice\"")
	var labels_re := RegEx.new()
	labels_re.compile("\"option_labels\"\\s*:\\s*\\[([^\\[\\]]*)\\]")
	var opts_re := RegEx.new()
	opts_re.compile("\"options\"\\s*:\\s*\\[([^\\[\\]]*)\\]")
	var str_re := RegEx.new()
	str_re.compile("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var tech_re := RegEx.new()
	tech_re.compile("^(?:[0-9<>=≠≤≥+\\-]+|[A-Z]\\d?|)$")
	var letters := RegEx.new()
	letters.compile("[A-Za-z]{2,}")
	var helper_re := RegEx.new()
	helper_re.compile("\\b_c\\s*\\(")
	var reported := {}
	for path in _gd_files("res://addons/rpg"):
		var f := FileAccess.open(path, FileAccess.READ)
		var full := f.get_as_text()
		f.close()
		# Literal choice fields: the options or option_labels are right after "kind": "choice".
		for cm in choice_re.search_all(full):
			var window := full.substr(cm.get_end(), min(900, full.length() - cm.get_end()))
			var lm := labels_re.search(window)
			var om := opts_re.search(window)
			var source := ""
			if lm != null:
				source = lm.get_string(1)
			elif om != null:
				source = om.get_string(1)
			if source == "":
				continue
			for sm in str_re.search_all(source):
				var raw := sm.get_string(1)
				var shown := raw
				if lm == null:
					shown = raw.replace("_", " ").capitalize()
				_check_choice_label(path, shown, table, tech_re, letters, reported)
		# Helper-built choice fields: _c(key, label, options, default) has no literal kind.
		# The form builder shows option_labels when present, else options capitalized.
		for hm in helper_re.search_all(full):
			var open_pos: int = hm.get_end() - 1
			var call := _paren_slice(full, open_pos)
			if call.is_empty():
				continue
			var call_end: int = open_pos + call.length()
			var after := full.substr(call_end, min(400, full.length() - call_end))
			var lm2 := labels_re.search(call)
			var lm3 := labels_re.search(after)
			if lm2 != null or lm3 != null:
				var src := lm2.get_string(1) if lm2 != null else lm3.get_string(1)
				for sm in str_re.search_all(src):
					_check_choice_label(path, sm.get_string(1), table, tech_re, letters, reported)
				continue
			# _paren_slice includes the outer parentheses; strip them before splitting args.
			var inner := call.substr(1, call.length() - 2) if call.length() >= 2 else call
			var args := _split_top_args(inner)
			if args.size() < 3:
				continue
			for raw in _option_values(str(args[2]), full, str_re):
				_check_choice_label(path, str(raw).replace("_", " ").capitalize(), table, tech_re, letters, reported)


func _check_choice_label(path: String, shown: String, table: Dictionary, tech_re: RegEx, letters: RegEx, reported: Dictionary) -> void:
	if shown.is_empty() or table.has(shown) or tech_re.search(shown) != null:
		return
	if letters.search(shown) == null:
		return
	var key: String = str(path) + ":" + shown
	if reported.has(key):
		return
	reported[key] = true
	_fail("choice label missing from table at %s: %s" % [path.trim_prefix("res://"), shown])


## Splits comma-separated call arguments at top level, ignoring commas inside brackets/strings.
static func _split_top_args(s: String) -> Array:
	var out: Array = []
	var depth := 0
	var instr := false
	var esc := false
	var start := 0
	for i in range(s.length()):
		var c := s[i]
		if instr:
			if esc:
				esc = false
			elif c == "\\":
				esc = true
			elif c == "\"":
				instr = false
			continue
		if c == "\"":
			instr = true
		elif c == "(" or c == "[" or c == "{":
			depth += 1
		elif c == ")" or c == "]" or c == "}":
			depth -= 1
		elif c == "," and depth == 0:
			out.append(s.substr(start, i - start).strip_edges())
			start = i + 1
	out.append(s.substr(start).strip_edges())
	return out


## Display strings for an options expression: literal arrays, named const arrays, or `A + B`.
## Function calls (user-data IDs) yield nothing, so they are never treated as UI text.
static func _option_values(expr: String, full: String, str_re: RegEx) -> Array:
	var out: Array = []
	var parts := _split_top_args(expr.replace(" + ", ",").replace("+", ","))
	for part in parts:
		var p := str(part).strip_edges()
		if p.begins_with("["):
			for sm in str_re.search_all(p):
				out.append(sm.get_string(1))
		elif _is_const_name(p):
			var cre := RegEx.new()
			cre.compile("const\\s+" + p + "\\s*(?::[^=]+)?=\\s*\\[([^\\[\\]]*)\\]")
			var cm := cre.search(full)
			if cm != null:
				for sm in str_re.search_all(cm.get_string(1)):
					out.append(sm.get_string(1))
	return out


static func _is_const_name(s: String) -> bool:
	if s.is_empty():
		return false
	var re := RegEx.new()
	re.compile("^[A-Z][A-Z0-9_]*$")
	return re.search(s) != null


## Every literal message handed to problem() or RPGResult.error() must be in the table:
## both translate with TM() at runtime, so a missing row means the user still sees English.
## Arguments built elsewhere (variables, function calls) are skipped: they are translated
## where they are produced.
func _check_message_calls(table: Dictionary) -> void:
	var problem_re := RegEx.new()
	problem_re.compile("\\bproblem\\(")
	var error_re := RegEx.new()
	error_re.compile("\\bRPGResult\\.error\\(")
	for path in _gd_files("res://addons/rpg"):
		var full := FileAccess.get_file_as_string(path)
		_check_message_sites(path, full, problem_re, [5, 6], table)
		_check_message_sites(path, full, error_re, [0], table)


func _check_message_sites(path: String, full: String, re: RegEx, indices: Array, table: Dictionary) -> void:
	for m in re.search_all(full):
		var line_start := full.rfind("\n", m.get_start()) + 1
		var line_end := full.find("\n", m.get_start())
		var line := full.substr(line_start, (line_end if line_end >= 0 else full.length()) - line_start)
		if line.contains("func "):
			continue
		var call := _paren_slice(full, m.get_end() - 1)
		if call.is_empty():
			continue
		var args := _split_top_args(call.substr(1, call.length() - 2))
		var line_no := full.substr(0, m.get_start()).count("\n") + 1
		for idx in indices:
			if idx >= args.size():
				continue
			var lit := _message_literal(str(args[idx]))
			if lit == "":
				continue
			if not table.has(lit):
				_fail("message missing from table at %s:%d: %s" % [path.trim_prefix("res://"), line_no, lit.substr(0, 70)])


## The text of a string literal argument, or "" when the argument is not one (a variable,
## a call, or a literal followed by a non-% operator such as a join).
static func _message_literal(expr: String) -> String:
	var e := expr.strip_edges()
	if not e.begins_with("\""):
		return ""
	var out := ""
	var i := 1
	while i < e.length():
		var c := e[i]
		if c == "\\" and i + 1 < e.length():
			var n := e[i + 1]
			if n == "n":
				out += "\n"
			elif n == "t":
				out += "\t"
			elif n == "r":
				out += "\r"
			elif n == "\"":
				out += "\""
			elif n == "\\":
				out += "\\"
			else:
				out += n
			i += 2
			continue
		if c == "\"":
			var rest := e.substr(i + 1).strip_edges()
			if rest != "" and not rest.begins_with("%"):
				return ""
			return out
		out += c
		i += 1
	return ""


## Returns the balanced parenthesis slice starting at p_open (inclusive).
func _paren_slice(s: String, p_open: int) -> String:
	if p_open < 0 or p_open >= s.length() or s[p_open] != "(":
		return ""
	var depth := 0
	var instr := false
	var esc := false
	for j in range(p_open, s.length()):
		var c := s[j]
		if instr:
			if esc:
				esc = false
			elif c == "\\":
				esc = true
			elif c == "\"":
				instr = false
			continue
		if c == "\"":
			instr = true
		elif c == "(":
			depth += 1
		elif c == ")":
			depth -= 1
			if depth == 0:
				return s.substr(p_open, j - p_open + 1)
	return s.substr(p_open)


func _gd_files(dir_path: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for name in d.get_files():
		if name.ends_with(".gd"):
			out.append(dir_path.path_join(name))
	for sub in d.get_directories():
		if not sub.begins_with("."):
			out.append_array(_gd_files(dir_path.path_join(sub)))
	return out
