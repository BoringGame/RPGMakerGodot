extends SceneTree
## Rebuilds addons/rpg/i18n/zh_CN.json from the human-editable TSV source table.
## Edit the TSV in a spreadsheet, then run:
##   godot --headless --path . --script res://tools/build_i18n.gd
##
## TSV columns are "source<TAB>translation"; the English source text is the key. Newlines
## are stored as the two characters \n (\r for carriage returns) so an entry stays on one
## line, and a literal backslash is doubled. The header and every row must have both columns.
## TSV is used instead of CSV so Godot does not import it as a translation resource.

const SOURCE := "res://addons/rpg/i18n/zh_CN.source.tsv"
const OUTPUT := "res://addons/rpg/i18n/zh_CN.json"
const SENTINEL := "\u0001"


func _initialize() -> void:
	var f := FileAccess.open(SOURCE, FileAccess.READ)
	if f == null:
		push_error("Cannot open " + SOURCE)
		quit(1)
		return
	var header := f.get_csv_line("\t")
	if header.size() < 2 or header[0] != "source" or header[1] != "translation":
		push_error("Unexpected TSV header: %s" % str(header))
		quit(1)
		return
	var entries: Array = []
	var seen := {}
	var line_no := 1
	while not f.eof_reached():
		var row := f.get_csv_line("\t")
		line_no += 1
		if row.size() < 2:
			continue
		var key := _unescape(row[0])
		var value := _unescape(row[1])
		if key.is_empty():
			continue
		if seen.has(key):
			push_warning("Duplicate source at TSV line %d: %s" % [line_no, key.substr(0, 60)])
		seen[key] = true
		entries.append([key, value])
	f.close()
	var g := FileAccess.open(OUTPUT, FileAccess.WRITE)
	if g == null:
		push_error("Cannot write " + OUTPUT)
		quit(1)
		return
	# Write in TSV order: JSON.stringify on the Dictionary would reorder keys and turn
	# every regeneration into a noisy full-file diff.
	g.store_string("{\n")
	for i in entries.size():
		var e: Array = entries[i]
		var comma := "," if i + 1 < entries.size() else ""
		g.store_string("\t%s: %s%s\n" % [JSON.stringify(str(e[0])), JSON.stringify(str(e[1])), comma])
	g.store_string("}\n")
	g.close()
	print("%d entries written to %s" % [entries.size(), OUTPUT])
	quit(0)


## Reverses the TSV escaping: \\ -> \, \n -> newline, \r -> carriage return.
static func _unescape(s: String) -> String:
	return s.replace("\\\\", SENTINEL).replace("\\n", "\n").replace("\\r", "\r").replace(SENTINEL, "\\")
