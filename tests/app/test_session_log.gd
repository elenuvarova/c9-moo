extends GdUnitTestSuite
## One CSV line per run, for tuning from real play.

const PATH := "user://test_sessions.csv"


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
