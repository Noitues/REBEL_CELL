extends GutTest
## RQ1 readability-quiz tooling: the grader (option letter / number within tolerance) and the batch cost cap. The checks live in
## tools/quiz/test_quiz_tools.py (no API, no game).


func test_quiz_tools_unit_tests_pass() -> void:
	var out: Array = []
	var code := OS.execute("python", [ProjectSettings.globalize_path("res://tools/quiz/test_quiz_tools.py")], out, true)
	if code == -1:
		pending("python is not on PATH here: run tools/quiz/test_quiz_tools.py by hand")
		return
	var text := "\n".join(out)
	assert_eq(code, 0, "tools/quiz/test_quiz_tools.py passes:\n%s" % text)
	assert_true(text.contains("OK"), "unittest says OK")
