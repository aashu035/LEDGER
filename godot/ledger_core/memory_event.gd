class_name MemoryEvent
extends RefCounted
## One entry in the Ledger (TDD §3.1). Plain strings only, so the log stays
## engine-agnostic NDJSON. The Ledger stores copies, so a recorded event can't
## be changed by whoever created it.

const ACTIONS := ["extracted", "deposited", "bought_back", "stolen"]
const WEIGHT_TIERS := ["mundane", "significant", "core"]
const FIELDS := [
	"event_id", "timestamp", "actor", "target_id", "memory_tag",
	"weight_tier", "action", "district", "related_event_id",
]
const REQUIRED_TEXT := ["event_id", "timestamp", "actor", "target_id", "memory_tag", "district"]

var event_id: String = ""
var timestamp: String = ""
var actor: String = "player"
var target_id: String = ""
var memory_tag: String = ""
var weight_tier: String = ""
var action: String = ""
var district: String = ""
## Empty means "no related event"; written to the log as JSON null.
var related_event_id: String = ""

var _parse_error: String = ""


## Builds an event from a dictionary shaped like the log schema. Never returns
## null: a malformed input yields an event whose shape_error() explains why.
static func from_dict(data: Dictionary) -> MemoryEvent:
	var event := MemoryEvent.new()
	for key: Variant in data.keys():
		if not FIELDS.has(key):
			event._parse_error = "unknown field '%s'" % str(key)
			return event
	for field: String in FIELDS:
		if not data.has(field):
			event._parse_error = "missing field '%s'" % field
			return event
		var value: Variant = data[field]
		if field == "related_event_id" and typeof(value) == TYPE_NIL:
			continue
		if typeof(value) != TYPE_STRING:
			event._parse_error = "field '%s' must be a string" % field
			return event
		event.set(field, value)
	return event


## An event that only carries a reason it could not be read (e.g. bad bytes).
static func unreadable(reason: String) -> MemoryEvent:
	var bad := MemoryEvent.new()
	bad._parse_error = reason
	return bad


static func from_json_line(line: String) -> MemoryEvent:
	var json := JSON.new()
	if json.parse(line) != OK:
		var bad := MemoryEvent.new()
		bad._parse_error = "invalid JSON: %s" % json.get_error_message()
		return bad
	if typeof(json.data) != TYPE_DICTIONARY:
		var bad := MemoryEvent.new()
		bad._parse_error = "line is not a JSON object"
		return bad
	return from_dict(json.data)


## "" if the event is well-formed on its own. Rules that need other events
## (duplicate ids, buy-back links) live in Ledger.validate().
func shape_error() -> String:
	if not _parse_error.is_empty():
		return _parse_error
	for field: String in REQUIRED_TEXT:
		if (get(field) as String).is_empty():
			return "field '%s' is empty" % field
	if not ACTIONS.has(action):
		return "unknown action '%s'" % action
	if not WEIGHT_TIERS.has(weight_tier):
		return "unknown weight_tier '%s'" % weight_tier
	return ""


func to_dict() -> Dictionary:
	var related: Variant = null
	if not related_event_id.is_empty():
		related = related_event_id
	return {
		"event_id": event_id,
		"timestamp": timestamp,
		"actor": actor,
		"target_id": target_id,
		"memory_tag": memory_tag,
		"weight_tier": weight_tier,
		"action": action,
		"district": district,
		"related_event_id": related,
	}


func to_json_line() -> String:
	return JSON.stringify(to_dict())


func copy() -> MemoryEvent:
	return MemoryEvent.from_dict(to_dict())
