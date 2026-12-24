extends GdUnitTestSuite
## Summarizes playtest session lengths and causes of lost lives.

const SessionsReport = preload("res://scripts/app/sessions_report.gd")


func test_odd_run_count_uses_middle_duration_and_counts_causes() -> void:
	var csv := "unix_time,duration_s,score,level,end_cause,lives_lost_to\n1,10.0,0,1,idle,cursor;cursor\n2,30.0,0,1,idle,build_failed\n3,20.0,0,1,idle,cursor"
	var report := SessionsReport.summarize(csv)
	assert_int(report["run_count"]).is_equal(3)
	assert_float(report["median_duration"]).is_equal(20.0)
	assert_int(report["life_loss_causes"]["cursor"]).is_equal(3)
	assert_int(report["life_loss_causes"]["build_failed"]).is_equal(1)


func test_even_run_count_averages_the_middle_durations() -> void:
	var csv := "unix_time,duration_s,score,level,end_cause,lives_lost_to\n1,10.0,0,1,idle,\n2,30.0,0,1,idle,"
	var report := SessionsReport.summarize(csv)
	assert_int(report["run_count"]).is_equal(2)
	assert_float(report["median_duration"]).is_equal(20.0)


func test_empty_or_garbage_csv_has_no_runs() -> void:
	for csv in ["", "garbage\nnot,a,session"]:
		var report := SessionsReport.summarize(csv)
		assert_int(report["run_count"]).is_equal(0)
		assert_float(report["median_duration"]).is_equal(0.0)
		assert_dict(report["life_loss_causes"]).is_empty()

func test_a_broken_row_is_skipped_and_the_others_still_count() -> void:
	var header := "unix_time,duration_s,score,hour,end_cause,lives_lost_to"
	var csv := header + "\n1,10.0,0,1,idle,farmer\n176518,83\n2,9\n3,30.0,0,1,idle,4,40.0,0,1,idle,\n5,20.0,0,1,idle,farmer"
	var report := SessionsReport.summarize(csv)
	assert_int(report["run_count"]).is_equal(2)
	assert_float(report["median_duration"]).is_equal(15.0)
	assert_dict(report["life_loss_causes"]).is_equal({"farmer": 2})


func test_a_log_without_its_header_is_still_read() -> void:
	# Older builds gave an empty file no header.
	var report := SessionsReport.summarize("1,10.0,0,1,idle,farmer\n2,30.0,0,1,dawn,")
	assert_int(report["run_count"]).is_equal(2)
	assert_float(report["median_duration"]).is_equal(20.0)


func test_zeros_left_by_a_power_cut_do_not_end_the_report() -> void:
	var path := "user://test_sessions_report_zeros.csv"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_line(SessionLog.HEADER)
	f.store_line("1,30.0,5,1,dawn,")
	f.store_buffer(PackedByteArray([0, 0, 0, 0]))
	f.store_line("")
	f.store_line("2,50.0,5,1,dawn,farmer")
	f.close()
	var report := SessionsReport.summarize(SessionsReport.read(path))
	DirAccess.remove_absolute(path)
	assert_int(report["run_count"]).is_equal(2)
	assert_float(report["median_duration"]).is_equal(40.0)


func test_no_log_reads_as_nothing() -> void:
	assert_str(SessionsReport.read("user://no_such_log.csv")).is_empty()
