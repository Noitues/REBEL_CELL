extends GutTest
## FWB29: the inverted corp chips keep the kit's (art NF11) role colors: body fill = family, outline / icon / count = the dark fill
## (harm #2a0b12, help #0a2430).

const FAMILY := {"VIRUS": "#b052ff", "CORRODE": "#b052ff", "WEAKENED": "#1fe0ff", "TOXIN": "#34f5a0", "EXPOSED": "#ff7f9f", "THORNS": "#2fd6ff"}
const DARK_HARM := "#2a0b12"
const DARK_HELP := "#0a2430"
const HELP: Array[String] = ["THORNS", "CHARGED"]


func after_each() -> void:
	FwWheelKitSticker.corp_style = FwWheelKitSticker.CORP_CHIP_STYLE


func test_role_colors_match_the_kit() -> void:
	FwWheelKitSticker.corp_style = FwWheelKitSticker.CORP_STYLE_INVERTED
	for k: String in FAMILY:
		var e: Dictionary = FwWheelKitSticker._entry(k, "print", true)
		var pal: Dictionary = FwWheelKitSticker._palette(e)
		assert_eq(String(pal["family"]).to_lower(), String(FAMILY[k]), "%s family" % k)
		assert_eq(String(pal["dark"]).to_lower(), DARK_HELP if HELP.has(k) else DARK_HARM, "%s dark" % k)
	var c: Dictionary = FwWheelKitSticker._palette(FwWheelKitSticker._entry("CHARGED", "print", false))
	assert_eq(String(c["dark"]).to_lower(), DARK_HELP)
	assert_eq(String(c["family"]).to_lower(), FAMILY["THORNS"])
