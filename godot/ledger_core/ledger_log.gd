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
