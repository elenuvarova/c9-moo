extends SceneTree
## Prints a quick summary of user://sessions.csv for a playtest review.

const SessionsReport = preload("res://scripts/app/sessions_report.gd")


func _initialize() -> void:
	var report := SessionsReport.summarize(SessionsReport.read("user://sessions.csv"))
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