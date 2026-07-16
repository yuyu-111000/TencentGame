class_name Hotspot
extends Button

## Click target inside a fixed first-person view.

signal action_requested(hotspot_id: StringName, action: StringName, target_id: StringName)

var hotspot_id: StringName
var action: StringName
var target_id: StringName
var required_flag: StringName


func configure(definition: Dictionary) -> bool:
	if not String(hotspot_id).is_empty():
		return false
	var configured_id := StringName(definition.get("id", ""))
	var configured_action := StringName(definition.get("action", ""))
	var configured_label := String(definition.get("label", ""))
	if (
		String(configured_id).strip_edges().is_empty()
		or String(configured_action).strip_edges().is_empty()
		or configured_label.strip_edges().is_empty()
	):
		return false

	hotspot_id = configured_id
	action = configured_action
	target_id = StringName(definition.get("target", ""))
	required_flag = StringName(definition.get("required_flag", ""))
	text = configured_label
	tooltip_text = String(definition.get("tooltip", configured_label))
	pressed.connect(_emit_action)
	return true


func refresh_availability(state: Object) -> void:
	if String(required_flag).is_empty():
		disabled = false
		return
	disabled = (
		not is_instance_valid(state)
		or not state.has_method("has_flag")
		or not bool(state.call("has_flag", required_flag))
	)


func _emit_action() -> void:
	action_requested.emit(hotspot_id, action, target_id)
