class_name StoryDirector
extends Node

## Applies narrative events to the shared game state.

signal event_completed(event_id: StringName, message: String)
signal event_rejected(event_id: StringName, reason: String)

var _state: Object
var _events: Dictionary = {}


func setup(state: Object) -> bool:
	if (
		not is_instance_valid(state)
		or not state.has_method("has_flag")
		or not state.has_method("set_flag")
		or not state.has_method("set_value")
	):
		return false
	_state = state
	return true


func register_event(event_id: StringName, definition: Dictionary) -> bool:
	if String(event_id).strip_edges().is_empty() or _events.has(event_id):
		return false
	_events[event_id] = definition.duplicate(true)
	return true


func trigger_event(event_id: StringName) -> bool:
	if not is_instance_valid(_state) or not _events.has(event_id):
		return _reject(event_id, "Unknown narrative event.")

	var definition: Dictionary = _events[event_id]
	var completion_flag := StringName(definition.get("completion_flag", ""))
	if not String(completion_flag).is_empty() and _state.call("has_flag", completion_flag):
		return _reject(event_id, String(definition.get("repeat_message", "Nothing else changes.")))

	for raw_flag in definition.get("required_flags", []):
		if not _state.call("has_flag", StringName(raw_flag)):
			return _reject(event_id, String(definition.get("blocked_message", "Something is missing.")))

	for raw_flag in definition.get("set_flags", []):
		_state.call("set_flag", StringName(raw_flag))
	for raw_flag in definition.get("clear_flags", []):
		_state.call("set_flag", StringName(raw_flag), false)
	for raw_value_id in definition.get("set_values", {}).keys():
		_state.call("set_value", StringName(raw_value_id), definition["set_values"][raw_value_id])
	if not String(completion_flag).is_empty():
		_state.call("set_flag", completion_flag)

	var message := String(definition.get("message", "The world has changed."))
	event_completed.emit(event_id, message)
	return true


func _reject(event_id: StringName, reason: String) -> bool:
	event_rejected.emit(event_id, reason)
	return false
