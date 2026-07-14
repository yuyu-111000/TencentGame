extends Node

## Cross-scene narrative state.
##
## IDs use dotted namespaces such as `quest.old_photo.completed` and
## `memory.childhood.photo_unlocked`. Values are deliberately limited to JSON
## primitives so save data remains predictable and easy to inspect.

signal flag_changed(flag_id: StringName, enabled: bool)
signal value_changed(value_id: StringName, value: Variant)
signal state_replaced

var _flags: Dictionary = {}
var _values: Dictionary = {}


func has_flag(flag_id: StringName) -> bool:
	return bool(_flags.get(flag_id, false))


func set_flag(flag_id: StringName, enabled: bool = true) -> bool:
	if not _is_valid_id(flag_id):
		push_warning("GameState.set_flag requires a non-empty state ID.")
		return false

	if has_flag(flag_id) == enabled:
		return true

	if enabled:
		_flags[flag_id] = true
	else:
		_flags.erase(flag_id)

	flag_changed.emit(flag_id, enabled)
	return true


func has_value(value_id: StringName) -> bool:
	return _values.has(value_id)


func get_value(value_id: StringName, default_value: Variant = null) -> Variant:
	return _values.get(value_id, default_value)


func set_value(value_id: StringName, value: Variant) -> bool:
	if not _is_valid_id(value_id):
		push_warning("GameState.set_value requires a non-empty state ID.")
		return false

	if not _is_supported_value(value):
		push_warning(
			"GameState values must be finite JSON primitives: null, bool, number, or String."
		)
		return false

	if _values.has(value_id) and is_same(_values[value_id], value):
		return true

	_values[value_id] = value
	value_changed.emit(value_id, value)
	return true


func clear_value(value_id: StringName) -> bool:
	if not _is_valid_id(value_id):
		push_warning("GameState.clear_value requires a non-empty state ID.")
		return false

	if not _values.has(value_id):
		return true

	_values.erase(value_id)
	value_changed.emit(value_id, null)
	return true


func create_snapshot() -> Dictionary:
	var serialized_flags: Array[String] = []
	for flag_id in _flags.keys():
		serialized_flags.append(String(flag_id))
	serialized_flags.sort()

	var serialized_values: Dictionary = {}
	for value_id in _values.keys():
		serialized_values[String(value_id)] = _encode_value(_values[value_id])

	return {
		"flags": serialized_flags,
		"values": serialized_values,
	}


func restore_snapshot(snapshot: Dictionary) -> bool:
	if not snapshot.has("flags") or typeof(snapshot["flags"]) != TYPE_ARRAY:
		push_warning("GameState snapshot has an invalid or missing 'flags' array.")
		return false

	if not snapshot.has("values") or typeof(snapshot["values"]) != TYPE_DICTIONARY:
		push_warning("GameState snapshot has an invalid or missing 'values' dictionary.")
		return false

	var restored_flags: Dictionary = {}
	for raw_flag_id in snapshot["flags"]:
		if typeof(raw_flag_id) != TYPE_STRING and typeof(raw_flag_id) != TYPE_STRING_NAME:
			push_warning("GameState snapshot contains a non-text flag ID.")
			return false

		var flag_id := StringName(raw_flag_id)
		if not _is_valid_id(flag_id):
			push_warning("GameState snapshot contains an empty flag ID.")
			return false
		restored_flags[flag_id] = true

	var restored_values: Dictionary = {}
	for raw_value_id in snapshot["values"].keys():
		if typeof(raw_value_id) != TYPE_STRING and typeof(raw_value_id) != TYPE_STRING_NAME:
			push_warning("GameState snapshot contains a non-text value ID.")
			return false

		var value_id := StringName(raw_value_id)
		var decoded_value := _decode_value(snapshot["values"][raw_value_id])
		if not _is_valid_id(value_id) or not decoded_value["ok"]:
			push_warning("GameState snapshot contains an invalid state value.")
			return false
		restored_values[value_id] = decoded_value["value"]

	_flags = restored_flags
	_values = restored_values
	state_replaced.emit()
	return true


func reset_state() -> void:
	_flags.clear()
	_values.clear()
	state_replaced.emit()


func _is_valid_id(state_id: StringName) -> bool:
	return not String(state_id).strip_edges().is_empty()


func _is_supported_value(value: Variant) -> bool:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return true
		TYPE_FLOAT:
			return is_finite(float(value))
		_:
			return false


func _encode_value(value: Variant) -> Dictionary:
	match typeof(value):
		TYPE_NIL:
			return {"type": "null", "value": null}
		TYPE_BOOL:
			return {"type": "bool", "value": value}
		TYPE_INT:
			# JSON numbers lose integer type and may lose 64-bit precision.
			return {"type": "int", "value": str(value)}
		TYPE_FLOAT:
			return {"type": "float", "value": value}
		TYPE_STRING:
			return {"type": "string", "value": value}
		_:
			return {}


func _decode_value(encoded_value: Variant) -> Dictionary:
	if typeof(encoded_value) != TYPE_DICTIONARY:
		return {"ok": false, "value": null}
	if not encoded_value.has("type") or not encoded_value.has("value"):
		return {"ok": false, "value": null}
	if typeof(encoded_value["type"]) != TYPE_STRING:
		return {"ok": false, "value": null}

	var raw_value: Variant = encoded_value["value"]
	match encoded_value["type"]:
		"null":
			return {"ok": typeof(raw_value) == TYPE_NIL, "value": null}
		"bool":
			return {"ok": typeof(raw_value) == TYPE_BOOL, "value": raw_value}
		"int":
			if typeof(raw_value) != TYPE_STRING or not String(raw_value).is_valid_int():
				return {"ok": false, "value": null}
			return {"ok": true, "value": int(raw_value)}
		"float":
			if typeof(raw_value) != TYPE_FLOAT and typeof(raw_value) != TYPE_INT:
				return {"ok": false, "value": null}
			var float_value := float(raw_value)
			return {"ok": is_finite(float_value), "value": float_value}
		"string":
			return {"ok": typeof(raw_value) == TYPE_STRING, "value": raw_value}
		_:
			return {"ok": false, "value": null}
