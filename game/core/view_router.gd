class_name ViewRouter
extends Node

## Routes between fixed first-person views without player movement.

signal view_changed(previous_view_id: StringName, current_view_id: StringName)

var current_view_id: StringName
var _state: Object
var _views: Dictionary = {}


func setup(state: Object) -> bool:
	if (
		not is_instance_valid(state)
		or not state.has_method("has_flag")
		or not state.has_method("get_value")
		or not state.has_method("set_value")
	):
		return false
	_state = state
	return true


func register_view(view: SceneView) -> bool:
	if view == null or not view.is_valid() or _views.has(view.view_id):
		return false
	_views[view.view_id] = view
	return true


func has_view(view_id: StringName) -> bool:
	return _views.has(view_id)


func get_current_view() -> SceneView:
	return _views.get(current_view_id) as SceneView


func open_view(view_id: StringName) -> bool:
	var target := _views.get(view_id) as SceneView
	if target == null or not target.can_enter(_state):
		return false
	if current_view_id == view_id:
		_state.call("set_value", &"world.current_view", String(view_id))
		return true

	var previous_id := current_view_id
	current_view_id = view_id
	if _state.has_method("set_value"):
		_state.call("set_value", &"world.current_view", String(view_id))
	view_changed.emit(previous_id, current_view_id)
	return true


func restore_saved_view(fallback_view_id: StringName) -> bool:
	var saved_id := fallback_view_id
	if is_instance_valid(_state) and _state.has_method("get_value"):
		saved_id = StringName(_state.call("get_value", &"world.current_view", String(fallback_view_id)))
	if open_view(saved_id):
		return true
	return open_view(fallback_view_id)
