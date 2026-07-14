extends RefCounted

## Versioned JSON persistence for the small cross-scene narrative state.

# Version 1 is the first committed schema and already contains typed values.
const CURRENT_VERSION := 1
const DEFAULT_SAVE_PATH := "user://savegame.json"
const TEMPORARY_SUFFIX := ".tmp"
const BACKUP_SUFFIX := ".bak"

var _state
var _save_path: String


func _init(state: Object, save_path: String = DEFAULT_SAVE_PATH) -> void:
	_state = state
	_save_path = save_path


func has_save() -> bool:
	return (
		not _save_path.is_empty()
		and (
			FileAccess.file_exists(_save_path)
			or FileAccess.file_exists(_backup_save_path())
		)
	)


func save_game() -> Error:
	if not _is_state_compatible() or _save_path.is_empty():
		push_warning("SaveService requires a valid state object and save path.")
		return ERR_INVALID_PARAMETER

	var state_snapshot: Variant = _state.call("create_snapshot")
	if typeof(state_snapshot) != TYPE_DICTIONARY:
		push_warning("SaveService received an invalid state snapshot.")
		return ERR_INVALID_DATA

	var temporary_path := _temporary_save_path()
	var stale_temporary_error := _remove_file_if_exists(temporary_path)
	if stale_temporary_error != OK:
		push_warning("SaveService could not clear a stale temporary save file.")
		return stale_temporary_error

	var save_file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if save_file == null:
		var open_error := FileAccess.get_open_error()
		push_warning("SaveService could not open a temporary save file for writing.")
		return open_error

	var payload := {
		"version": CURRENT_VERSION,
		"state": state_snapshot,
	}
	save_file.store_string(JSON.stringify(payload, "\t"))
	save_file.flush()
	var write_error := save_file.get_error()
	save_file.close()

	if write_error != OK:
		_remove_file_if_exists(temporary_path)
		push_warning("SaveService could not finish writing the temporary save file.")
		return write_error

	var promote_error := _promote_temporary_save(temporary_path)
	if promote_error != OK:
		push_warning("SaveService could not replace the previous save file safely.")
	return promote_error


func load_game() -> Error:
	if not _is_state_compatible() or _save_path.is_empty():
		push_warning("SaveService requires a valid state object and save path.")
		return ERR_INVALID_PARAMETER

	var source_path := _save_path
	var recovering_backup := false
	if not FileAccess.file_exists(source_path):
		source_path = _backup_save_path()
		recovering_backup = true

	if not FileAccess.file_exists(source_path):
		return ERR_FILE_NOT_FOUND

	var save_file := FileAccess.open(source_path, FileAccess.READ)
	if save_file == null:
		var open_error := FileAccess.get_open_error()
		push_warning("SaveService could not open the configured save file for reading.")
		return open_error

	var serialized_payload := save_file.get_as_text()
	var read_error := save_file.get_error()
	save_file.close()
	if read_error != OK:
		push_warning("SaveService could not finish reading the save file.")
		return read_error

	var json := JSON.new()
	if json.parse(serialized_payload) != OK:
		push_warning(
			"SaveService found invalid JSON at line %d: %s"
			% [json.get_error_line(), json.get_error_message()]
		)
		return ERR_PARSE_ERROR

	var payload: Variant = json.data
	if typeof(payload) != TYPE_DICTIONARY:
		push_warning("SaveService expected a dictionary at the root of the save file.")
		return ERR_INVALID_DATA

	var version: Variant = payload.get("version", null)
	if not _is_current_version(version):
		push_warning("SaveService does not recognize this save file version.")
		return ERR_FILE_UNRECOGNIZED

	var state_snapshot: Variant = payload.get("state", null)
	if typeof(state_snapshot) != TYPE_DICTIONARY:
		push_warning("SaveService found an invalid state payload.")
		return ERR_INVALID_DATA

	var restored: Variant = _state.call("restore_snapshot", state_snapshot)
	if typeof(restored) != TYPE_BOOL or not restored:
		push_warning("SaveService could not restore the saved state.")
		return ERR_INVALID_DATA

	if recovering_backup:
		var recovery_error := DirAccess.rename_absolute(
			ProjectSettings.globalize_path(source_path),
			ProjectSettings.globalize_path(_save_path)
		)
		if recovery_error != OK:
			push_warning("SaveService loaded the backup but could not restore its primary filename.")

	return OK


func delete_save() -> Error:
	if _save_path.is_empty():
		return ERR_INVALID_PARAMETER

	var first_error: Error = OK
	for path in [_save_path, _temporary_save_path(), _backup_save_path()]:
		var remove_error := _remove_file_if_exists(path)
		if remove_error != OK and first_error == OK:
			first_error = remove_error

	if first_error != OK:
		push_warning("SaveService could not remove every configured save file.")
	return first_error


func _is_state_compatible() -> bool:
	return (
		is_instance_valid(_state)
		and _state.has_method("create_snapshot")
		and _state.has_method("restore_snapshot")
	)


func _is_current_version(version: Variant) -> bool:
	if typeof(version) == TYPE_INT:
		return version == CURRENT_VERSION
	if typeof(version) == TYPE_FLOAT:
		var numeric_version := float(version)
		return (
			is_finite(numeric_version)
			and numeric_version == floorf(numeric_version)
			and numeric_version == float(CURRENT_VERSION)
		)
	return false


func _temporary_save_path() -> String:
	return _save_path + TEMPORARY_SUFFIX


func _backup_save_path() -> String:
	return _save_path + BACKUP_SUFFIX


func _remove_file_if_exists(path: String) -> Error:
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _promote_temporary_save(temporary_path: String) -> Error:
	var primary_absolute_path := ProjectSettings.globalize_path(_save_path)
	var temporary_absolute_path := ProjectSettings.globalize_path(temporary_path)
	var backup_path := _backup_save_path()
	var backup_absolute_path := ProjectSettings.globalize_path(backup_path)

	if FileAccess.file_exists(_save_path):
		var stale_backup_error := _remove_file_if_exists(backup_path)
		if stale_backup_error != OK:
			_remove_file_if_exists(temporary_path)
			return stale_backup_error

		var backup_error := DirAccess.rename_absolute(
			primary_absolute_path,
			backup_absolute_path
		)
		if backup_error != OK:
			_remove_file_if_exists(temporary_path)
			return backup_error

	var promote_error := DirAccess.rename_absolute(
		temporary_absolute_path,
		primary_absolute_path
	)
	if promote_error != OK:
		if FileAccess.file_exists(backup_path) and not FileAccess.file_exists(_save_path):
			var restore_error := DirAccess.rename_absolute(
				backup_absolute_path,
				primary_absolute_path
			)
			if restore_error != OK:
				push_warning("SaveService could not restore the previous backup after replacement failed.")
		_remove_file_if_exists(temporary_path)
		return promote_error

	var backup_cleanup_error := _remove_file_if_exists(backup_path)
	if backup_cleanup_error != OK:
		push_warning("SaveService kept a stale backup after a successful save.")
	return OK
