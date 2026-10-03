class_name LedgerLog
extends RefCounted
## L1 storage: an append-only NDJSON file, one MemoryEvent per line.
## It only ever appends. Deciding what may be appended is Ledger's job.

var path: String


func _init(p_path: String) -> void:
	path = p_path


func exists() -> bool:
	return FileAccess.file_exists(path)


func append(event: MemoryEvent) -> Error:
	var dir := path.get_base_dir()
	if not dir.is_empty() and not DirAccess.dir_exists_absolute(dir):
		var dir_err := DirAccess.make_dir_recursive_absolute(dir)
		if dir_err != OK:
			return dir_err
	var mode := FileAccess.READ_WRITE if exists() else FileAccess.WRITE
	var file := FileAccess.open(path, mode)
	if file == null:
		return FileAccess.get_open_error()
	file.seek_end()
	var written := file.store_line(event.to_json_line())
	var err := file.get_error()
	file.close()
	if not written:
		return err if err != OK else FAILED
	return OK


## Repairs a write interrupted by a crash. append() always ends a line with
## "\n", so only a final line without one can be torn:
## - if it still parses as a well-formed event, the missing "\n" is added;
## - otherwise the fragment is moved to <path>.torn (kept, not deleted) and the
##   file is cut back to its last complete line.
## Broken lines that do end in "\n" are left alone; load_from_log() refuses them.
## Returns "" if nothing was done, else what was done.
func recover_torn_tail() -> String:
	if not exists():
		return ""
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty() or text.ends_with("\n"):
		return ""
	var cut := text.rfind("\n") + 1 # 0 when the whole file is one torn line
	var fragment := text.substr(cut)
	if MemoryEvent.from_json_line(fragment.strip_edges()).shape_error().is_empty():
		var file := FileAccess.open(path, FileAccess.READ_WRITE)
		if file == null:
			return "could not repair torn tail: %s" % error_string(FileAccess.get_open_error())
		file.seek_end()
		file.store_string("\n")
		file.close()
		return "completed a final line that was missing its newline"
	var torn := FileAccess.open(path + ".torn", FileAccess.READ_WRITE if FileAccess.file_exists(path + ".torn") else FileAccess.WRITE)
	if torn == null:
		return "could not save torn fragment: %s" % error_string(FileAccess.get_open_error())
	torn.seek_end()
	torn.store_line(fragment)
	torn.close()
	# Write the intact part to a temp file, then swap it in, so a second crash
	# here can't lose the complete lines.
	var tmp := path + ".tmp"
	var out := FileAccess.open(tmp, FileAccess.WRITE)
	if out == null:
		return "could not repair torn tail: %s" % error_string(FileAccess.get_open_error())
	out.store_string(text.substr(0, cut))
	out.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if err != OK:
		return "could not repair torn tail: %s" % error_string(err)
	return "moved a torn final line (%d bytes) to %s.torn" % [fragment.length(), path.get_file()]


## Every non-empty line, parsed, with its 1-based line number:
## [{ "line": int, "event": MemoryEvent }]. Malformed lines are returned too
## (their event has a shape_error), so nothing in the log is silently dropped.
func read_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if not exists():
		return entries
	var lines := FileAccess.get_file_as_string(path).split("\n")
	for i in lines.size():
		var text := lines[i].strip_edges()
		if text.is_empty():
			continue
		entries.append({"line": i + 1, "event": MemoryEvent.from_json_line(text)})
	return entries
