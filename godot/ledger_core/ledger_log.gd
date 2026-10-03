class_name LedgerLog
extends RefCounted
## L1 storage: an append-only NDJSON file, one MemoryEvent per line, each line
## ended by "\n". It never rewrites a complete line.
##
## Persistence contract (Aashu, 2026-10-03): an append counts only if the whole
## line and its "\n" were handed to the OS with no reported error and the file
## grew by exactly that many bytes. Godot has no fsync, so a power cut can still
## lose the last confirmed event; that is an accepted limit, not a guarantee.
## Deciding what may be appended is Ledger's job.

var path: String
## Test-only fault injection: when >= 0, the next append writes only this many
## bytes and reports success, like a disk that fails without saying so.
var fault_write_bytes := -1
## File size after the last load or confirmed append; -1 = not known yet.
## An append refuses to run if the file is not this size (an earlier write left
## bytes behind, or something else wrote to the save).
var _expected_size := -1


func _init(p_path: String) -> void:
	path = p_path


func exists() -> bool:
	return FileAccess.file_exists(path)


## Current size in bytes; 0 if the file does not exist, -1 if it can't be read.
func size_on_disk() -> int:
	return _size_of(path)


## Records the size the next append must find (called after a successful load).
func mark_loaded() -> void:
	_expected_size = size_on_disk()


func append(event: MemoryEvent) -> Error:
	var data := (event.to_json_line() + "\n").to_utf8_buffer()
	var dir := path.get_base_dir()
	if not dir.is_empty() and not DirAccess.dir_exists_absolute(dir):
		var dir_err := DirAccess.make_dir_recursive_absolute(dir)
		if dir_err != OK:
			return dir_err
	var before := size_on_disk()
	if before < 0:
		return ERR_FILE_CANT_READ
	if _expected_size >= 0 and before != _expected_size:
		return ERR_FILE_CORRUPT
	var file := FileAccess.open(path, FileAccess.READ_WRITE if exists() else FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.seek_end()
	var payload := data
	if fault_write_bytes >= 0:
		payload = data.slice(0, fault_write_bytes)
		fault_write_bytes = -1
	var stored := file.store_buffer(payload)
	file.flush()
	var err := file.get_error()
	file.close()
	if not stored or err != OK:
		return err if err != OK else FAILED
	# close() and flush() report nothing, so confirm the bytes actually landed.
	if size_on_disk() != before + data.size():
		return ERR_FILE_CORRUPT
	_expected_size = before + data.size()
	return OK


## Reads the raw file without changing it. Complete lines are the ones ended by
## "\n"; anything after the last "\n" is an unconfirmed tail.
## Returns {"entries": [{"line": int, "event": MemoryEvent}], "tail_offset": int
## (-1 if none), "bytes": PackedByteArray}. Unreadable lines come back as events
## with a shape_error, so nothing is silently dropped.
func scan() -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(path) if exists() else PackedByteArray()
	var entries: Array[Dictionary] = []
	var start := 0
	var line_no := 0
	var newline := bytes.find(10)
	while newline != -1:
		line_no += 1
		var event := _parse_line(bytes.slice(start, newline))
		if event != null:
			entries.append({"line": line_no, "event": event})
		start = newline + 1
		newline = bytes.find(10, start)
	return {"entries": entries, "tail_offset": start if start < bytes.size() else -1, "bytes": bytes}


## Moves the unconfirmed tail (bytes from `offset`, exactly as on disk) to
## <path>.torn and cuts the save back to `offset`. Every write is checked; the
## save is only replaced once the shortened copy is verified. Returns "" or why
## it stopped (in which case the save itself is untouched).
func quarantine_tail(offset: int, bytes: PackedByteArray) -> String:
	var fragment := bytes.slice(offset) + PackedByteArray([10])
	var torn_path := path + ".torn"
	var torn_before := maxi(_size_of(torn_path), 0)
	var torn := FileAccess.open(torn_path, FileAccess.READ_WRITE if FileAccess.file_exists(torn_path) else FileAccess.WRITE)
	if torn == null:
		return "could not open %s (%s)" % [torn_path.get_file(), error_string(FileAccess.get_open_error())]
	torn.seek_end()
	var stored := torn.store_buffer(fragment)
	torn.flush()
	var err := torn.get_error()
	torn.close()
	if not stored or err != OK or _size_of(torn_path) != torn_before + fragment.size():
		return "could not save the unconfirmed line to %s" % torn_path.get_file()

	var tmp := path + ".tmp"
	var out := FileAccess.open(tmp, FileAccess.WRITE)
	if out == null:
		return "could not open %s (%s)" % [tmp.get_file(), error_string(FileAccess.get_open_error())]
	stored = out.store_buffer(bytes.slice(0, offset))
	out.flush()
	err = out.get_error()
	out.close()
	if not stored or err != OK or _size_of(tmp) != offset:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "could not write the repaired copy %s" % tmp.get_file()
	err = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if err != OK:
		return "could not replace the save with the repaired copy (%s)" % error_string(err)
	if size_on_disk() != offset:
		return "the repaired save has the wrong size"
	return ""


static func _size_of(file_path: String) -> int:
	if not FileAccess.file_exists(file_path):
		return 0
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return -1
	var n := f.get_length()
	f.close()
	return n


## One line's bytes (without its "\n") -> event, or null for a blank line.
## Bytes are checked before decoding, so bad bytes are reported, not replaced.
static func _parse_line(raw: PackedByteArray) -> MemoryEvent:
	if not _is_valid_utf8(raw):
		return MemoryEvent.unreadable("line is not valid UTF-8")
	var text := raw.get_string_from_utf8().strip_edges()
	if text.is_empty():
		return null
	return MemoryEvent.from_json_line(text)


## Strict UTF-8 check (no overlongs, no surrogates, no NUL, nothing past U+10FFFF).
static func _is_valid_utf8(b: PackedByteArray) -> bool:
	var i := 0
	var n := b.size()
	while i < n:
		var c := b[i]
		if c == 0:
			return false
		if c < 0x80:
			i += 1
			continue
		var need := 0
		var cp := 0
		var min_cp := 0
		if c >= 0xC2 and c <= 0xDF:
			need = 1
			cp = c & 0x1F
			min_cp = 0x80
		elif c >= 0xE0 and c <= 0xEF:
			need = 2
			cp = c & 0x0F
			min_cp = 0x800
		elif c >= 0xF0 and c <= 0xF4:
			need = 3
			cp = c & 0x07
			min_cp = 0x10000
		else:
			return false
		if i + need >= n:
			return false
		for k in range(1, need + 1):
			var cc := b[i + k]
			if cc & 0xC0 != 0x80:
				return false
			cp = (cp << 6) | (cc & 0x3F)
		if cp < min_cp or cp > 0x10FFFF or (cp >= 0xD800 and cp <= 0xDFFF):
			return false
		i += need + 1
	return true
