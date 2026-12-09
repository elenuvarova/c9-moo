extends SceneTree
## Prints a quick summary of user://sessions.csv for a playtest review.

const SessionsReport = preload("res://scripts/app/sessions_report.gd")


func _initialize() -> void:
	var csv := ""
	var file := FileAccess.open("user://sessions.csv", FileAccess.READ)
	if file != null:
		csv = file.get_as_text()
		file.close()
	var report := SessionsReport.summarize(csv)
	print("Runs: %d" % report["run_count"])
	print("Median duration: %.1f s" % report["median_duration"])
	print("Life losses:")
	var causes: Dictionary = report["life_loss_causes"]
	var names := causes.keys()
	names.sort()
	if names.is_empty():
		print("  none")
	else:
		for cause in names:
			print("  %s: %d" % [cause, causes[cause]])
	quit()