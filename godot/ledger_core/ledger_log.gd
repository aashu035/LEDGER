class_name LedgerLog
extends RefCounted
## L1 storage: an append-only NDJSON file, one MemoryEvent per line, each line
## ended by "\n". It never rewrites a complete line.
##
## Persistence contract (Aashu, 2026-10-03, refined 2026-10-06): after every
## append the file is read back, and the event counts as saved exactly when the
## next load would see it (the whole line and its "\n", nothing else). Anything
## that went wrong on the way is still reported, so writing can stop. Godot has
## no fsync, so a power cut can still lose the last confirmed event; that is an
## accepted limit, not a guarantee. Deciding what may be appended is Ledger's job.

## What append() found on disk afterwards. The running game and the next load
## must agree on whether an event exists, so the outcome comes from reading the
## file back, never from write/flush return codes alone.
enum { SAVED, NOT_SAVED, UNKNOWN }

var path: String
## Why the last append was not clean ("" if it was). Can be set even when the
## line is SAVED (e.g. the OS reported an error but every byte landed).
var last_problem := ""
## Test-only fault injection: when >= 0, the next append writes only this many
## bytes and reports success, like a disk that fails without saying so.
var fault_write_bytes := -1
## Test-only: the next append writes every byte but reports a write error.
var fault_report_error := false
## Test-only: after the next append the file can't be read back.
var fault_unreadable := false
## Test-only: these bytes land right after the next appended line, as if
## something else wrote to the save at the same moment.
var fault_extra_bytes := PackedByteArray()
## Test-only: the next scan() can't read the existing save, as if another
## process held it open without sharing.
var fault_read_fails := false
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


## Appends one event as a line. Returns:
## - SAVED: the whole line and its "\n" are on disk right after the old end, and
##   nothing else, so the next load will have it;
## - NOT_SAVED: nothing landed, or only part of the line without its "\n", which
##   the next load sets aside as an unconfirmed tail;
## - UNKNOWN: neither can be shown (unreadable, other bytes appeared, ...).
## A line contains no "\n" except its last byte (JSON escapes newlines), so a
## fragment can never pass for a whole line.
func append(event: MemoryEvent) -> int:
	last_problem = ""
	if _expected_size < 0:
		# Only a successful load (or a confirmed append) sets it; without it a
		# write could land on history this game never read.
		last_problem = "the save has not been loaded, so its size is unknown"
		return NOT_SAVED
	var data := (event.to_json_line() + "\n").to_utf8_buffer()
	var dir := path.get_base_dir()
	if not dir.is_empty() and not DirAccess.dir_exists_absolute(dir):
		var dir_err := DirAccess.make_dir_recursive_absolute(dir)
		if dir_err != OK:
			last_problem = "could not create the save folder (%s)" % error_string(dir_err)
			return NOT_SAVED
	var before := size_on_disk()
	if before < 0:
		last_problem = "could not read the save's size"
		return NOT_SAVED
	if before != _expected_size:
		last_problem = "the save changed outside this game (%d bytes, expected %d)" % [before, _expected_size]
		return NOT_SAVED
	var file := FileAccess.open(path, FileAccess.READ_WRITE if exists() else FileAccess.WRITE)
	if file == null:
		last_problem = "could not open the save (%s)" % error_string(FileAccess.get_open_error())
		return NOT_SAVED
	file.seek_end()
	var payload := data
	if fault_write_bytes >= 0:
		payload = data.slice(0, fault_write_bytes)
		fault_write_bytes = -1
	var stored := file.store_buffer(payload + fault_extra_bytes)
	fault_extra_bytes = PackedByteArray()
	file.flush()
	var err := file.get_error()
	file.close()
	if fault_report_error:
		fault_report_error = false
		err = ERR_FILE_CANT_WRITE
	var reported := ""
	if not stored or err != OK:
		reported = "the write reported %s" % error_string(err if err != OK else FAILED)
	var outcome := _read_back(before, data)
	if outcome == SAVED:
		_expected_size = before + data.size()
		last_problem = reported
	elif outcome == NOT_SAVED:
		last_problem = reported if not reported.is_empty() else "the line did not reach the save"
	else:
		last_problem = "could not read back what reached the save" + ("; " + reported if not reported.is_empty() else "")
	return outcome


## Compares what is on disk after `before` with the line just written.
func _read_back(before: int, data: PackedByteArray) -> int:
	if fault_unreadable:
		fault_unreadable = false
		return UNKNOWN
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return UNKNOWN
	var size := f.get_length()
	if size < before:
		f.close()
		return UNKNOWN
	f.seek(before)
	var tail := f.get_buffer(size - before)
	f.close()
	if tail.size() != size - before:
		return UNKNOWN
	if tail == data:
		return SAVED
	if tail == data.slice(0, tail.size()):
		return NOT_SAVED
	return UNKNOWN


## Reads the raw file without changing it. Complete lines are the ones ended by
## "\n"; anything after the last "\n" is an unconfirmed tail.
## Returns {"entries": [{"line": int, "event": MemoryEvent}], "tail_offset": int
## (-1 if none), "bytes": PackedByteArray, "read_error": String}. Unreadable lines
## come back as events with a shape_error, so nothing is silently dropped. A save
## that exists but can't be read fully sets read_error and returns no entries:
## a failed read is never an empty save.
func scan() -> Dictionary:
	var bytes := PackedByteArray()
	var read_error := ""
	if exists():
		var f: FileAccess = null if fault_read_fails else FileAccess.open(path, FileAccess.READ)
		var why := "test fault" if fault_read_fails else ""
		fault_read_fails = false
		if f == null:
			if why.is_empty():
				why = error_string(FileAccess.get_open_error())
		else:
			var size := f.get_length()
			bytes = f.get_buffer(size)
			if bytes.size() != size:
				why = "read %d of %d bytes" % [bytes.size(), size]
			f.close()
		if not why.is_empty():
			read_error = "could not read the existing save (%s)" % why
			return {"entries": [] as Array[Dictionary], "tail_offset": -1, "bytes": PackedByteArray(), "read_error": read_error}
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
	return {"entries": entries, "tail_offset": start if start < bytes.size() else -1, "bytes": bytes, "read_error": ""}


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
