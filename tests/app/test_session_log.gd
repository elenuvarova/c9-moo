extends GdUnitTestSuite
## One CSV line per run, for tuning from real play.

const PATH := "user://test_sessions.csv"
const SessionsReport = preload("res://scripts/app/sessions_report.gd")


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_row_lists_the_run() -> void:
	var row := SessionLog.format_row(1765180800, 83.456, 41, 5, &"no_lives", [&"farmer", &"grandma", &"farmer"])
	assert_str(row).is_equal("1765180800,83.5,41,5,no_lives,farmer;grandma;farmer")


func test_first_append_writes_the_header() -> void:
	SessionLog.append(PATH, "1,2.0,3,1,idle,")
	SessionLog.append(PATH, "4,5.0,6,2,dawn,farmer")
	var lines := FileAccess.get_file_as_string(PATH).strip_edges().split("\n")
	assert_array(Array(lines)).is_equal([SessionLog.HEADER, "1,2.0,3,1,idle,", "4,5.0,6,2,dawn,farmer"])


func _write(text: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _lines() -> Array:
	return Array(FileAccess.get_file_as_string(PATH).strip_edges().split("\n"))


func test_a_row_cut_off_does_not_take_the_next_night_with_it() -> void:
	_write(SessionLog.HEADER + "\n1,2.0,3,1,idle,\n4,5.0,6,2,no_lives,farm")
	SessionLog.append(PATH, "7,8.0,9,2,dawn,farmer")
	# The half row is closed with a mark that makes it one column too long for the report.
	assert_array(_lines()).is_equal([SessionLog.HEADER, "1,2.0,3,1,idle,", "4,5.0,6,2,no_lives,farm,cut", "7,8.0,9,2,dawn,farmer"])
	var report := SessionsReport.summarize(FileAccess.get_file_as_string(PATH))
	assert_int(report["run_count"]).is_equal(2)
	assert_dict(report["life_loss_causes"]).is_equal({"farmer": 1})


func test_an_empty_file_or_half_a_header_gets_the_header() -> void:
	for left in ["", "unix_time,dur", SessionLog.HEADER]:
		_write(left)
		SessionLog.append(PATH, "1,2.0,3,1,idle,")
		assert_array(_lines()).override_failure_message("after '%s'" % left).is_equal([SessionLog.HEADER, "1,2.0,3,1,idle,"])


func test_zeros_left_by_a_power_cut_do_not_hide_the_nights_after_them() -> void:
	# A disk can come back with the new length and zeros for the bytes; reading
	# the file as text stops at the first one.
	for tail: int in [1, 40, 5000]:
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(SessionLog.HEADER + "\n1,2.0,3,1,idle,\n")
		var zeros := PackedByteArray()
		zeros.resize(tail)
		file.store_buffer(zeros)
		file.close()
		SessionLog.append(PATH, "7,8.0,9,2,dawn,farmer")
		assert_array(_lines()).override_failure_message("%d zeros" % tail).is_equal([SessionLog.HEADER, "1,2.0,3,1,idle,", "7,8.0,9,2,dawn,farmer"])
