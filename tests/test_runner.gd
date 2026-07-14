extends SceneTree

const GAME_STATE_SCRIPT := preload("res://game/state/game_state.gd")
const SAVE_SERVICE_SCRIPT := preload("res://game/state/save_service.gd")
const MAIN_SCENE := preload("res://game/main/main.tscn")
const TEST_SAVE_PATH := "user://tencent_game_2026_test_save.json"

var _assertion_count := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_flags_and_signals()
	_test_values_and_validation()
	_test_snapshots()
	_test_save_round_trip_and_errors()
	await _test_main_scene_smoke()

	if _failures.is_empty():
		print("PASS: %d assertions" % _assertion_count)
		quit(0)
		return

	printerr("FAIL: %d of %d assertions failed" % [_failures.size(), _assertion_count])
	for failure in _failures:
		printerr("  - %s" % failure)
	quit(1)


func _test_flags_and_signals() -> void:
	var state := GAME_STATE_SCRIPT.new()
	var observed := {"count": 0, "id": StringName(), "enabled": false}
	state.flag_changed.connect(
		func(flag_id: StringName, enabled: bool) -> void:
			observed["count"] += 1
			observed["id"] = flag_id
			observed["enabled"] = enabled
	)

	_expect_false(state.has_flag(&"memory.first"), "flags default to false")
	_expect_true(state.set_flag(&"memory.first"), "a valid flag can be enabled")
	_expect_true(state.has_flag(&"memory.first"), "enabled flag can be queried")
	_expect_equal(observed["count"], 1, "enabling a flag emits once")
	_expect_equal(observed["id"], &"memory.first", "signal includes the flag ID")
	_expect_true(observed["enabled"], "signal includes the enabled state")

	_expect_true(state.set_flag(&"memory.first"), "repeated enable is idempotent")
	_expect_equal(observed["count"], 1, "idempotent enable emits no signal")
	_expect_true(state.set_flag(&"memory.first", false), "a flag can be disabled")
	_expect_false(state.has_flag(&"memory.first"), "disabled flag is removed")
	_expect_equal(observed["count"], 2, "disabling emits once")
	_expect_false(state.set_flag(&""), "an empty flag ID is rejected")
	state.free()


func _test_values_and_validation() -> void:
	var state := GAME_STATE_SCRIPT.new()
	var observed := {"count": 0}
	state.value_changed.connect(
		func(_value_id: StringName, _value: Variant) -> void:
			observed["count"] += 1
	)

	_expect_false(state.has_value(&"puzzle.attempts"), "values are absent by default")
	_expect_equal(state.get_value(&"puzzle.attempts", 7), 7, "default value is returned")
	_expect_true(state.set_value(&"puzzle.attempts", 3), "an integer value can be stored")
	_expect_true(state.has_value(&"puzzle.attempts"), "stored value can be detected")
	_expect_equal(state.get_value(&"puzzle.attempts"), 3, "stored value can be read")
	_expect_equal(observed["count"], 1, "setting a value emits once")
	_expect_true(state.set_value(&"puzzle.attempts", 3), "repeated value is idempotent")
	_expect_equal(observed["count"], 1, "idempotent value emits no signal")
	_expect_true(state.set_value(&"puzzle.attempts", 3.0), "same number can change to float")
	_expect_equal(
		typeof(state.get_value(&"puzzle.attempts")),
		TYPE_FLOAT,
		"int-to-float change keeps the new type"
	)
	_expect_equal(observed["count"], 2, "int-to-float change emits once")
	_expect_true(state.set_value(&"puzzle.attempts", 3), "same number can change back to int")
	_expect_equal(
		typeof(state.get_value(&"puzzle.attempts")),
		TYPE_INT,
		"float-to-int change keeps the new type"
	)
	_expect_equal(observed["count"], 3, "float-to-int change emits once")
	_expect_false(state.set_value(&"puzzle.position", Vector2.ONE), "complex JSON value is rejected")
	_expect_false(state.set_value(&"puzzle.nan", NAN), "NaN is rejected")
	_expect_false(state.set_value(&"puzzle.positive_inf", INF), "positive infinity is rejected")
	_expect_false(state.set_value(&"puzzle.negative_inf", -INF), "negative infinity is rejected")
	_expect_false(state.set_value(&"", 1), "an empty value ID is rejected")
	_expect_true(state.clear_value(&"puzzle.attempts"), "a value can be cleared")
	_expect_false(state.has_value(&"puzzle.attempts"), "cleared value is absent")
	_expect_equal(observed["count"], 4, "clearing a value emits once")
	_expect_true(state.clear_value(&"puzzle.attempts"), "clearing an absent value is idempotent")
	state.free()


func _test_snapshots() -> void:
	var state := GAME_STATE_SCRIPT.new()
	state.set_flag(&"memory.second")
	state.set_flag(&"memory.first")
	state.set_value(&"quest.current", "prologue")
	state.set_value(&"puzzle.large_counter", 9223372036854775807)

	var snapshot := state.create_snapshot()
	_expect_equal(
		snapshot["flags"],
		["memory.first", "memory.second"],
		"snapshot flags are deterministic"
	)
	var detached_flags: Array = snapshot["flags"]
	detached_flags.append("memory.external_mutation")
	_expect_false(
		state.has_flag(&"memory.external_mutation"),
		"mutating a snapshot does not mutate live state"
	)

	var round_trip_json := JSON.stringify(state.create_snapshot())
	var parsed_snapshot: Variant = JSON.parse_string(round_trip_json)
	state.reset_state()
	_expect_true(state.restore_snapshot(parsed_snapshot), "JSON snapshot can be restored")
	_expect_true(state.has_flag(&"memory.first"), "restored flag is available")
	_expect_equal(state.get_value(&"quest.current"), "prologue", "restored value is available")
	_expect_equal(
		state.get_value(&"puzzle.large_counter"),
		9223372036854775807,
		"large integer keeps its value through JSON"
	)
	_expect_equal(
		typeof(state.get_value(&"puzzle.large_counter")),
		TYPE_INT,
		"large integer keeps its type through JSON"
	)

	var before_invalid_restore := state.create_snapshot()
	_expect_false(
		state.restore_snapshot({"flags": "invalid", "values": {}}),
		"invalid snapshot shape is rejected"
	)
	_expect_equal(
		state.create_snapshot(),
		before_invalid_restore,
		"invalid restore leaves live state unchanged"
	)
	_expect_false(
		state.restore_snapshot({"flags": [], "values": {"broken": {"value": 1}}}),
		"value without a type marker is rejected"
	)
	state.free()


func _test_save_round_trip_and_errors() -> void:
	var state := GAME_STATE_SCRIPT.new()
	var service := SAVE_SERVICE_SCRIPT.new(state, TEST_SAVE_PATH)
	_expect_equal(service.delete_save(), OK, "test save cleanup is idempotent")
	_expect_false(service.has_save(), "save is absent after cleanup")
	_expect_equal(service.load_game(), ERR_FILE_NOT_FOUND, "missing save returns a clear error")

	state.set_flag(&"memory.saved")
	state.set_value(&"quest.chapter", 2)
	_expect_equal(service.save_game(), OK, "state can be saved")
	_expect_true(service.has_save(), "saved file can be detected")
	state.reset_state()
	_expect_equal(service.load_game(), OK, "state can be loaded")
	_expect_true(state.has_flag(&"memory.saved"), "saved flag survives a round trip")
	_expect_equal(state.get_value(&"quest.chapter"), 2, "saved value survives a round trip")
	_expect_equal(
		typeof(state.get_value(&"quest.chapter")),
		TYPE_INT,
		"saved integer keeps its type"
	)
	_expect_false(
		FileAccess.file_exists(TEST_SAVE_PATH + ".tmp"),
		"successful save leaves no temporary file"
	)
	_expect_false(
		FileAccess.file_exists(TEST_SAVE_PATH + ".bak"),
		"successful save leaves no backup file"
	)
	state.set_value(&"quest.chapter", 3)
	_expect_equal(service.save_game(), OK, "existing save can be replaced safely")
	_expect_false(
		FileAccess.file_exists(TEST_SAVE_PATH + ".bak"),
		"safe replacement cleans its backup"
	)
	state.reset_state()
	_expect_equal(service.load_game(), OK, "replacement save can be loaded")
	_expect_equal(state.get_value(&"quest.chapter"), 3, "replacement contains new state")

	var backup_path := TEST_SAVE_PATH + ".bak"
	_expect_equal(
		DirAccess.rename_absolute(
			ProjectSettings.globalize_path(TEST_SAVE_PATH),
			ProjectSettings.globalize_path(backup_path)
		),
		OK,
		"backup-recovery fixture can be prepared"
	)
	_expect_true(service.has_save(), "backup-only save can be detected")
	state.reset_state()
	_expect_equal(service.load_game(), OK, "backup-only save can be loaded")
	_expect_true(state.has_flag(&"memory.saved"), "backup recovery restores state")
	_expect_true(FileAccess.file_exists(TEST_SAVE_PATH), "backup recovery restores primary filename")
	_expect_false(FileAccess.file_exists(backup_path), "recovered backup is promoted")

	_expect_equal(_write_test_file("{invalid json"), OK, "corrupt fixture can be written")
	var state_before_corrupt_load := state.create_snapshot()
	_expect_equal(service.load_game(), ERR_PARSE_ERROR, "corrupt JSON is rejected")
	_expect_equal(
		state.create_snapshot(),
		state_before_corrupt_load,
		"corrupt save does not mutate live state"
	)

	_expect_equal(
		_write_test_file(JSON.stringify({"version": 999, "state": {"flags": [], "values": {}}})),
		OK,
		"unknown-version fixture can be written"
	)
	_expect_equal(
		service.load_game(),
		ERR_FILE_UNRECOGNIZED,
		"unknown save version is rejected"
	)
	_expect_equal(
		_write_test_file(JSON.stringify({"version": 1.5, "state": {"flags": [], "values": {}}})),
		OK,
		"fractional-version fixture can be written"
	)
	_expect_equal(
		service.load_game(),
		ERR_FILE_UNRECOGNIZED,
		"fractional save version is rejected"
	)

	var invalid_state := Node.new()
	var invalid_service := SAVE_SERVICE_SCRIPT.new(invalid_state, TEST_SAVE_PATH)
	_expect_equal(
		invalid_service.save_game(),
		ERR_INVALID_PARAMETER,
		"incompatible state object is rejected"
	)
	_expect_equal(service.delete_save(), OK, "test save is removed")
	invalid_state.free()
	state.free()


func _test_main_scene_smoke() -> void:
	var autoload_state := GAME_STATE_SCRIPT.new()
	autoload_state.name = "GameState"
	root.add_child(autoload_state)

	var main := MAIN_SCENE.instantiate()
	root.add_child(main)
	await process_frame
	_expect_true(main.get_script() != null, "main scene keeps its script attached")
	_expect_true(main.is_inside_tree(), "main scene enters the scene tree")
	_expect_true(main.has_node("RoomRoot"), "main scene exposes a room root")
	_expect_true(main.has_node("UIRoot/Screen"), "main scene exposes a UI root")
	_expect_true(main.get_node_or_null("%Status") is Label, "main status label is available")
	_expect_true(
		"Project booted successfully." in main.get_node("%Status").text,
		"main scene completes its ready path"
	)
	main.queue_free()
	autoload_state.queue_free()
	await process_frame


func _write_test_file(contents: String) -> Error:
	var file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(contents)
	var write_error := file.get_error()
	file.close()
	return write_error


func _expect_true(value: bool, message: String) -> void:
	_assertion_count += 1
	if not value:
		_failures.append(message)


func _expect_false(value: bool, message: String) -> void:
	_expect_true(not value, message)


func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	_assertion_count += 1
	if actual != expected:
		_failures.append("%s (expected %s, got %s)" % [message, expected, actual])
