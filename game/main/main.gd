extends Node

const TEST_MEMORY_ID: StringName = &"memory.prototype.unlocked"
const SAVE_SERVICE_SCRIPT := preload("res://game/state/save_service.gd")

@onready var _status_label: Label = %Status
@onready var _game_state = get_node("/root/GameState")

var _save_service


func _ready() -> void:
	_save_service = SAVE_SERVICE_SCRIPT.new(_game_state)
	_refresh_status("Project booted successfully.")


func _on_toggle_memory_pressed() -> void:
	var should_unlock: bool = not _game_state.call("has_flag", TEST_MEMORY_ID)
	_game_state.call("set_flag", TEST_MEMORY_ID, should_unlock)
	_refresh_status("Test memory state changed.")


func _on_save_pressed() -> void:
	var save_error: Error = _save_service.save_game()
	if save_error == OK:
		_refresh_status("State saved to the local user folder.")
	else:
		_refresh_status("Save failed: %s" % error_string(save_error))


func _on_load_pressed() -> void:
	var load_error: Error = _save_service.load_game()
	if load_error == OK:
		_refresh_status("State loaded from the local user folder.")
	elif load_error == ERR_FILE_NOT_FOUND:
		_refresh_status("No save exists yet.")
	else:
		_refresh_status("Load failed: %s" % error_string(load_error))


func _on_reset_state_pressed() -> void:
	_game_state.call("reset_state")
	_refresh_status("Runtime state cleared; the save file was not changed.")


func _refresh_status(message: String) -> void:
	var memory_state := (
		"unlocked" if _game_state.call("has_flag", TEST_MEMORY_ID) else "locked"
	)
	_status_label.text = "%s\nTest memory: %s" % [message, memory_state]
