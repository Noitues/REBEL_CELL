extends SceneTree
## RQ1 (readability quizzes): started through tools/run_windowed.py. Loads tools/quiz/capture_quiz_runner.gd once the autoloads exist
## (a `-s` script cannot name them itself, see tools/parse_check.gd). Args after the second "--": --seeds=1,2,3 --out=<dir>. Not game code.


func _initialize() -> void:
	var runner: Node = (load("res://tools/quiz/capture_quiz_runner.gd") as Script).new()
	runner.name = "CaptureQuizRunner"
	root.add_child.call_deferred(runner)
