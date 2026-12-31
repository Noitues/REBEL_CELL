extends GutTest
## KVG3: FwSpraySplit keeps ancestors and sprayed elements apart: the crisp part has no f14 group, each variant part keeps its
## ancestors' transforms and only its own elements; the parts together hold every leaf once.

const DOC := "<svg><defs><filter id=\"f14_sp1\"/></defs><g transform=\"translate(5,5)\"><g><path d=\"A\"/></g><g filter=\"url(#f14_sp1)\"><path d=\"B\"/><text>7</text></g><g filter=\"url(#f14_sp2)\"><path d=\"C\"/></g></g></svg>"


func test_split_parts() -> void:
	var r: Dictionary = FwSpraySplit.split(DOC)
	var crisp: String = r["crisp"]
	assert_true(crisp.contains("\"A\"") and not crisp.contains("\"B\"") and not crisp.contains("\"C\""))
	assert_false(crisp.contains("f14_sp1)"))
	var sp: Array = r["spray"]
	assert_eq(sp[0], "")
	assert_true(String(sp[1]).contains("translate(5,5)") and String(sp[1]).contains("\"B\"") and String(sp[1]).contains(">7</text>"))
	assert_false(String(sp[1]).contains("\"A\"") or String(sp[1]).contains("\"C\""))
	assert_true(String(sp[2]).contains("\"C\"") and not String(sp[2]).contains("\"B\""))
	assert_eq(r["count"], 2)


func test_no_spray_is_identity() -> void:
	var plain := "<svg><g><path d=\"A\"/></g></svg>"
	var r: Dictionary = FwSpraySplit.split(plain)
	assert_eq(r["crisp"], plain)
	assert_eq(r["count"], 0)
