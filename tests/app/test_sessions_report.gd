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