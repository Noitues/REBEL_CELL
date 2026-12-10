extends GutTest
## FWB27: corp chips in inverted mode: fill = the sticker's family color, outline / icon / count in the dark fill color; our chips unchanged.

const KINDS: Array[String] = ["VIRUS", "CORRODE", "EXPOSED", "TOXIN", "WEAKENED", "THORNS"]


func after_each() -> void:
	FwWheelKitSticker.corp_style = FwWheelKitSticker.CORP_CHIP_STYLE


func _body_rect(svg: String) -> String:
	var rx := RegEx.new()
	rx.compile("<rect[^>]*stroke=\"#[0-9a-fA-F]+\"[^>]*/>")
	var m: RegExMatch = rx.search(svg)
	return m.get_string() if m != null else ""


func test_default_is_inverted() -> void:
	assert_eq(FwWheelKitSticker.CORP_CHIP_STYLE, FwWheelKitSticker.CORP_STYLE_INVERTED)


func test_inverted_corp_swaps_fill_and_outline() -> void:
	for k in KINDS:
		var e: Dictionary = FwWheelKitSticker._entry(k, "print", true)
		var pal: Dictionary = FwWheelKitSticker._palette(e)
		FwWheelKitSticker.corp_style = FwWheelKitSticker.CORP_STYLE_INVERTED
		var inv: String = FwWheelKitSticker.sticker(k, 2, "print", 1.0, 0.0)
		var body: String = _body_rect(inv)
		assert_true(body.contains("fill=\"%s\"" % pal["family"]), "%s fill is the family color" % k)
		assert_true(body.contains("stroke=\"%s\"" % pal["dark"]), "%s outline is the dark color" % k)
		assert_true(inv.contains("fill=\"%s\"" % pal["dark"]), "%s icon / count draw dark" % k)
		FwWheelKitSticker.corp_style = FwWheelKitSticker.CORP_STYLE_PRINT
		var pr: String = FwWheelKitSticker.sticker(k, 2, "print", 1.0, 0.0)
		assert_true(_body_rect(pr).contains("fill=\"%s\"" % pal["dark"]), "%s print keeps the dark fill" % k)
		assert_ne(inv, pr)


func test_our_chips_unchanged() -> void:
	for k in KINDS:
		FwWheelKitSticker.corp_style = FwWheelKitSticker.CORP_STYLE_INVERTED
		var a: String = FwWheelKitSticker.sticker(k, 2, "slap", 1.0, 3.0)
		FwWheelKitSticker.corp_style = FwWheelKitSticker.CORP_STYLE_PRINT
		assert_eq(a, FwWheelKitSticker.sticker(k, 2, "slap", 1.0, 3.0), "%s slap" % k)
