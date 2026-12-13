extends SceneTree
## Rebuilds one JSON table per language column from the human-editable TSV source table.
## Edit the TSV in a spreadsheet, then run:
##   godot --headless --path . --script res://tools/build_i18n.gd
##
## TSV columns are "source<TAB>zh_CN[<TAB>ja...]": the English source text is the key and
## every other column is a locale code, written to addons/rpg/i18n/<code>.json. Newlines are
## stored as the two characters \n (\r for carriage returns) so an entry stays on one line,
## and a literal backslash is doubled. Every row must have one value per language column.
## TSV is used instead of CSV so Godot does not import it as a translation resource.

const SOURCE := "res://addons/rpg/i18n/ui_text.tsv"
const OUT_DIR := "res://addons/rpg/i18n"
const SENTINEL := "\u0001"


func _initialize() -> void:
	var f := FileAccess.open(SOURCE, FileAccess.READ)
	if f == null:
		push_error("Cannot open " + SOURCE)
		quit(1)
		return
	var header := f.get_csv_line("\t")
	if header.size() < 2 or header[0] != "source":
		push_error("Unexpected TSV header: %s" % str(header))
		quit(1)
		return
	var codes: Array = []
	for i in range(1, header.size()):
		var code := str(header[i]).strip_edges()
		if code.is_empty():
			push_error("Empty locale column %d in TSV header" % i)
			quit(1)
			return
		codes.append(code)
	var rows: Array = []
	var seen := {}
	var line_no := 1
	while not f.eof_reached():
		var row := f.get_csv_line("\t")
		line_no += 1
		if row.is_empty():
			continue
		var key := _unescape(str(row[0]))
		if key.is_empty():
			continue
		if seen.has(key):
			push_warning("Duplicate source at TSV line %d: %s" % [line_no, key.substr(0, 60)])
		seen[key] = true
		var values: Array = []
		for i in codes.size():
			var col := i + 1
			values.append(_unescape(str(row[col])) if row.size() > col else "")
		rows.append([key, values])
	f.close()
	for i in codes.size():
		var code: String = codes[i]
		var out_path := OUT_DIR.path_join(code + ".json")
		var g := FileAccess.open(out_path, FileAccess.WRITE)
		if g == null:
			push_error("Cannot write " + out_path)
			quit(1)
			return
		# Write in TSV order: JSON.stringify on the Dictionary would reorder keys and turn
		# every regeneration into a noisy full-file diff.
		g.store_string("{\n")
		for r in rows.size():
			var row: Array = rows[r]
			var comma := "," if r + 1 < rows.size() else ""
			g.store_string("\t%s: %s%s\n" % [JSON.stringify(str(row[0])), JSON.stringify(str(row[1][i])), comma])
		g.store_string("}\n")
		g.close()
		print("%d entries written to %s" % [rows.size(), out_path])
	quit(0)


## Reverses the TSV escaping: \\ -> \, \n -> newline, \r -> carriage return.
static func _unescape(s: String) -> String:
	return s.replace("\\\\", SENTINEL).replace("\\n", "\n").replace("\\r", "\r").replace(SENTINEL, "\\")