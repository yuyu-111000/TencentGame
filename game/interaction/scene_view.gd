class_name SceneView
extends RefCounted

## Data for one fixed first-person composition.

var view_id: StringName
var title: String
var description: String
var required_flag: StringName
var actions: Array[Dictionary]


func _init(
	configured_id: StringName,
	configured_title: String,
	configured_description: String,
	configured_actions: Array[Dictionary] = [],
	configured_required_flag: StringName = &""
) -> void:
	view_id = configured_id
	title = configured_title
	description = configured_description
	actions = configured_actions.duplicate(true)
	required_flag = configured_required_flag


func is_valid() -> bool:
	return not String(view_id).strip_edges().is_empty() and not title.strip_edges().is_empty()


func can_enter(state: Object) -> bool:
	if not is_valid() or not is_instance_valid(state):
		return false
	if String(required_flag).is_empty():
		return true
	return state.has_method("has_flag") and bool(state.call("has_flag", required_flag))
