"""What english_keyboard.py takes out by name. Each entry must fit exactly; one that no longer does is reported, never guessed."""

#: Whole files.
FILES = [
    "assets/text/strings.csv", "tools/export_text.gd",
    "scripts/ui/kit/text_db.gd", "scripts/ui/kit/pad_glyph.gd", "scripts/ui/kit/pad_prompts.gd",
    "tests/helpers/pseudo_loc.gd", "tests/unit/test_pts1_sticker_word.gd",
]

_SETTINGS = "scripts/autoload/settings.gd"
_PANEL = "scripts/ui/kit/settings_panel.gd"
_TIP = "scripts/ui/kit/ui_tip.gd"
_KEY = "scripts/ui/kit/map_legend.gd"
_ROUTE = "scripts/ui/kit/route_legend.gd"
_TUTOR = "scripts/ui/kit/tutorial_overlay.gd"
_W9 = "tests/unit/test_w9_accessibility_settings.gd"

#: Top-level members (const, var, func) with the comment above them.
MEMBERS = {
    _SETTINGS: [
        # gamepad, and the Steam Deck, which has nothing else
        "pad_glyph_set", "PAD_GLYPH_SETS", "TEXT_SCALE_STEAM_DECK", "CITY_QUALITY_STEAM_DECK", "STEAM_DECK_SCREEN", "STEAM_DECK_ENV", "device_probe_override",
        "GLYPH_NAME_RULES", "CONTROLLER_BINDS", "CONTROLLER_AXIS_BINDS", "PAD_AXIS_NAMES", "CONTROLLER_STICK_BINDS", "UI_PAD_BINDS", "pad_active", "_pad_device",
        "PAD_SWITCH_DEADZONE", "PAD_NAMES", "set_pad_active", "set_pad_glyph_set", "effective_glyph_set", "active_joy_name", "glyph_set_for_joy_name",
        "device_probe", "is_steam_deck_from", "apply_first_run_defaults",
        # translation
        "language", "set_language", "available_languages",
    ],
    _PANEL: ["GLYPH_HEADING", "GLYPH_WORDS", "glyph_option", "language_option"],
    _TIP: ["MOUSE_WORDS", "for_input", "has_mouse_words", "pad_safe", "_re", "_word_re", "_words"],
    "tests/unit/test_ptk1_fight_pen.gd": ["test_the_operatives_health_is_called_integrity_in_player_text"],
    _KEY: ["SHOW_ALL_PAD", "SHOW_ALL_TIP_PAD"],
    _ROUTE: ["PAD_WORDS", "_built_pad"],
    _TUTOR: ["message"],
    "scripts/ui/kit/city_map_overlay.gd": ["tr_word"],
    "scripts/ui/kit/chrome/exit_dialogs.gd": ["tr_word"],
    "scripts/ui/kit/buy_button.gd": ["pad_key"],
    "tests/unit/test_horizontal_pass18.gd": ["_has_pad", "test_reset_to_defaults_keeps_the_pad_buttons"],
    _W9: ["test_glyph_set_detection_from_joy_names", "test_effective_glyph_set_follows_the_setting_or_the_pad", "_probe", "test_new_option_words_have_string_keys_and_no_mouse_wording", "test_steam_deck_detection_from_an_injected_probe",
          "test_first_run_on_a_steam_deck_defaults_text_scale_and_city_quality"],
}

#: (pattern, what stands there afterwards, how often it must be found; 0 = as often as it likes), run on the file as it is BEFORE its calls are replaced.
FIRST = {
    "scripts/ui/kit/combat_legend.gd": [(r"\tvar t := TranslationServer\n", "", 1), (r"\bt\.translate\(", "TranslationServer.translate(", 0)],
    _TUTOR: [
        (r"\tvar pad := Settings\.pad_active\n\tvar t := func\(k: String\) -> String: return message\(k\)\n", "", 1),
        (r't\.call\("Press %s on"\) % Settings\.key_text\(&"inspect"\) if pad else ', "", 1),
        (r'\(t\.call\("Pick a card with %s, [^\n]*?\) if pad else ', "", 1),
        (r"\bt\.call\(", "tr(", 0),
        (r"\t# ANIM-R5 combat 9: [^\n]*\n\t# \{placeholders\}[^\n]*\n", "", 1),
        (r"var text := message\((.*)\)\.format\(keys\)", r"var text := \1.format(keys)", 1),
        (r"String\(TranslationServer\.pseudolocalize\(text\)\) if TranslationServer\.pseudolocalization_enabled else text", "text", 1),
    ],
    "scripts/ui/b/talent_w2_text.gd": [
        (r"\tvar ckey: String = CONTENT_KEY % id\.to_lower\(\)\n\tif TextDb\.has_message\(ckey\):\n\t\treturn TextDb\.ui\(ckey, id\)\n\treturn TextDb\.ui\(\"w2\.%s\.name\" % id, (.*)\)\n",
         r'''\tfor dir in CONTENT:
\t\tvar path := "%s/b_talent_%s.tres" % [dir, id.to_lower()]
\t\tif ResourceLoader.exists(path):
\t\t\treturn ContentText.t(load(path), "display_name")
\treturn \1
''', 1),
        (r'TextDb\.ui\("w2\.%s\.(?:netrun|raid)" % id, (.*)\)\n', r"\1\n", 2),
        (r"## The strings key of a talent's content name [^\n]*\nconst CONTENT_KEY[^\n]*\n", "## Where a talent's content row is, when it has one.\nconst CONTENT: Array[String] = [\"res://content/talent_wheel\", \"res://content/b/talent\"]\n", 1),
    ],
    _SETTINGS: [
        (r"\tTranslationServer\.set_locale\(language\)\n\twindow_mode", "\twindow_mode", 1),
        (r'\tlanguage = String\(d\.get\("language", "en"\)\)\n', "", 1),
        (r'\t\t"language": language, ', "\t\t", 1),
        (r', "pad_glyph_set": String\(pad_glyph_set\)', "", 1),
        (r'\tpad_glyph_set = _pick\([^\n]*\n', "", 1),
        (r'\td\["(?:pad_active|device_probe_override)"\][^\n]*\n', "", 2),
        (r'\tpad_active = bool\(snap[^\n]*\n', "", 1),
        (r'\tdevice_probe_override = \(snap[^\n]*\n', "", 1),
        (r"\t\tif not is_test_run\(\) or not device_probe_override\.is_empty\(\):\n\t\t\tapply_first_run_defaults\(device_probe\(\)\)\n", "", 1),
        (r"## Adds CONTROLLER_BINDS to the input map[^\n]*\nfunc apply_controller_bindings", "## Space and Tab are the game's own keys: Godot's menus let go of them.\nfunc free_own_keys", 1),
        (r"apply_controller_bindings\(\)(?:  # the reset[^\n]*)?", "free_own_keys()", 2),
        (r"\tfor binds in \[CONTROLLER_BINDS, UI_PAD_BINDS\]:\n(?:.*\n)*?(?=\n\nfunc set_assist_mode)", "", 1),
        (r"## Switches the hints to the device[^\n]*\n(?:##[^\n]*\n)*func observe_device(?:.*\n)*?(?=\n\n)",
         "## Whether the last press was a key or the mouse. MotionSkip.consume calls it too: a press that ends a motion never reaches this node.\nfunc observe_device(event: InputEvent) -> void:\n"
         "\tif event is InputEventKey or event is InputEventMouseButton:\n\t\tby_mouse = event is InputEventMouseButton\n", 1),
        (r"\t\tif pad_active and ev is InputEventJoypadButton:\n[^\n]*\n\t\tif pad_active and ev is InputEventJoypadMotion:\n[^\n]*\n", "", 1),
        (r"if not pad_active and ev is", "if ev is", 2),
    ],
    "tests/unit/test_fwb36_guide.gd": [
        (r"const CSV := [^\n]*\n", "", 1), (r"\tvar keys: Dictionary = \{\}\n\tvar f := FileAccess(?:.*\n)*?(?=\tvar distinct)", "", 1), (r"\t\tassert_true\(keys\.has\(line\)[^\n]*\n", "", 1),
    ],
    "tests/unit/test_fwb37_boss.gd": [(r"\tvar csv := [^\n]*\n\tfor w in FwBossModel\.data_words\(\):\n[^\n]*\n", "", 1)],
    "tests/unit/test_b_options.gd": [(r'\["Campaign slots", "Codex", "Stats"\]', '["Codex", "Stats"]', 1), (r" p\.glyph_option,", "", 1), (r",\n\t\tp\.language_option\]", "]", 1), (r"keeps_its_five", "keeps_its_own", 1), (r"old\.sections\(\)\.size\(\), 5", "old.sections().size(), 4", 1), (r"'tr\(\"%s\"\)' % word", "'\"%s\"' % word", 1)],
    "tools/art_pipeline/notebook_lab/notebook_lab.gd": [
        (r'\tvar out: Array\[String\] = \[\]\n\tvar f := FileAccess\.open\("res://assets/text/strings\.csv"(?:.*\n)*?\treturn out\n', '\treturn ["ACID TIP", "ANTIBODY", "AUTO-DOC", "AUTOLOADER", "BACKDOOR", "BLAST DOORS"]\n', 1)],
    "scripts/ui/kit/chrome/crt_switch.gd": [(r"tr\(text\) if can_auto_translate\(\) else text", "text", 1)],
    "scripts/ui/kit/heat_poster.gd": [(r" or c is PadPrompts", "", 1), (r'"%s\|%s\|%\.2f\|%s" % \[text, room, Settings\.text_scale, TranslationServer\.get_locale\(\)\]', '"%s|%s|%.2f" % [text, room, Settings.text_scale]', 1)],
    _PANEL: [
        (r"COLORBLIND_WORDS \+ RESOLVE_SPEED_WORDS \+ GLYPH_WORDS \+", "COLORBLIND_WORDS + RESOLVE_SPEED_WORDS +", 1), (r" GLYPH_HEADING,(?= \"Fast)", "", 1),
        (r',?\n\t"Controls": \[\[&"pad_glyph_set", &"set_pad_glyph_set"\]\]', "", 1),
        (r',?\n\t"Language": \[\[&"language", &"set_language"\]\]', "", 1),
        (r"\tglyph_option = _choice\([^\n]*\n", "", 1),
        (r"\tlanguage_option = OptionButton\.new\(\)\n(?:.*\n)*?\tlanguage_option\.item_selected[^\n]*\n", "", 1),
        (r', language_option,', ",", 1),
        (r', glyph_option, _scale_block', ", _scale_block", 1),
        (r"\t\t\t_body\.add_child\(_heading\(tr\(GLYPH_HEADING\)\)\)\n\t\t\t_body\.add_child\(glyph_option\)\n", "", 1),
        (r'UiTip\.for_input\((tr\("Click a key[^"]*"\)), tr\("[^"]*"\)\)', r"\1", 1),
        (r'\t\t"Language":\n\t\t\tfor w in [^\n]*\n[^\n]*\n', "", 1),
        (r"\t# LB / RB switch the tab[^\n]*\n\tif event is InputEventJoypadButton(?:.*\n)*?(?=\n\n)", "", 1),
        (r", \[glyph_option, Settings\.PAD_GLYPH_SETS, Settings\.pad_glyph_set\]", "", 1),
        (r"\tvar lang := Settings\.available_languages[^\n]*\n\tif lang >= 0:\n[^\n]*\n", "", 1),
        (r', "Language"', "", 0),
    ],
    _TIP: [(r"# --- Input-aware words [^\n]*\n", "", 1)],
    _KEY: [
        (r"UiTip\.for_input\((CityMapOverlay\.tr_word\(SHOW_ALL\)), [^\n]*\)\n", r"\1\n", 1),
        (r"UiTip\.for_input\((CityMapOverlay\.tr_word\(SHOW_ALL_TIP\)), CityMapOverlay\.tr_word\(SHOW_ALL_TIP_PAD\)\)", r"\1", 1),
    ],
    _ROUTE: [
        (r"\t_built_pad = [^\n]*\n", "", 1), (r" or _built_pad != Settings\.pad_active", "", 1), (r"HOVER_WORDS, PAD_WORDS, LINKS_WORDS", "HOVER_WORDS, LINKS_WORDS", 1),
        (r"UiTip\.for_input\((TranslationServer\.translate\(HOVER_WORDS\)), TranslationServer\.translate\(PAD_WORDS\)\)", r"\1", 1),
    ],
    "scripts/ui/kit/buy_button.gd": [(r'\tvar key := pad_key\(\)\n\treturn \("%s  %s" % \[t, key\]\) if key != "" else t\n', "\treturn t\n", 2)],
    "scripts/ui/kit/codex_book.gd": [(r"func _unhandled_input\(event: InputEvent\) -> void:\n\tif not is_visible_in_tree\(\):\n\t\treturn\n\tif event is InputEventJoypadButton(?:.*\n)*?\n\n", "", 1)],
    "scripts/ui/kit/motion_skip.gd": [(r" or event is InputEventJoypadButton", "", 1)],
    "scripts/ui/kit/pause_menu.gd": [(r" or event is InputEventJoypadButton or event is InputEventJoypadMotion", "", 1)],
    "scripts/ui/kit/ui_focus.gd": [(r" or event is InputEventJoypadButton or event is InputEventJoypadMotion", "", 1)],
    "scripts/autoload/fx.gd": [(r" or c is PadPrompts", "", 1)],
    "scripts/data/ui_motion_data.gd": [(r' &"pad_prompts_in",', "", 1)],
    "scripts/ui/kit/raid_sticker.gd": [(r"\(atr\(text\) if can_auto_translate\(\) else text\)", "text", 1)],
    "scripts/ui/kit/menu_motion.gd": [(r"_line\.atr\(_line\.text\)", "_line.text", 1)],
    "tests/integration/test_visual_merge.gd": [(r"\t_pad_before = [^\n]*\n\tSettings\.set_pad_active\(false\)\n", "", 1), (r"\tSettings\.set_pad_active\(_pad_before\)\n", "", 1),
                                               (r"var _pad_before[^\n]*\n", "", 1)],
    "tests/unit/test_city3d_spike.gd": [(r"Settings\.CITY_QUALITY_STEAM_DECK", "1", 1)],
    _W9: [
        (r', "language": "en",\n', ",\n", 1), (r' "pad_glyph_set": "(?:switch|atari)",', "", 2), (r"\tassert_eq\(\w+\.pad_glyph_set, [^\n]*\n", "", 0), (r', "pad_glyph_set", ', ", ", 1),
        (r"\tvar pad := false\n", "", 1), (r"\t\tpad = pad or [^\n]*\n", "", 1), (r'\tassert_true\(pad, [^\n]*\n', "", 1),
        (r"\tassert_true\(panel\.glyph_option[^\n]*\n\t_choose\(panel\.glyph_option[^\n]*\n[^\n]*\n", "", 1), (r"\tassert_eq\(panel\.glyph_option[^\n]*\n", "", 1),
    ],
    "tools/import_b/b_import_lib.gd": [
        (r"\t_check_ops\(\)\n\tfor k in kinds\.keys\(\):\n(?=\t\tkinds\[k\]\.sort)", "\t_check_ops()\n\tOurWords.put(wheel_props)\n\tfor r: Dictionary in cell_rows + wheel_rows:\n\t\tOurWords.put(r)\n\tfor k in kinds.keys():\n\t\tfor e: Dictionary in kinds[k]:\n\t\t\tOurWords.put(e[\"props\"])\n", 1),
        (r"\A((?:.*\n)*?)(?=const )", r'\1const OurWords := preload("res://tools/import_b/our_words.gd")\n', 1),
    ],
    "content/fourwedge/card/fw_card_payload.tres": [(r'display_name = "PAYLOAD"', 'display_name = "STICKER"', 1)],
    "tests/test_manifest.json": [(r'\t\t"res://tests/unit/test_pts1_sticker_word\.gd": \{\n[^\n]*\n[^\n]*\n\t\t\},\n', "", 1)],
    "content/config/ui_motion.tres": [(r'; the pad prompt row [^\n]*\n\[sub_resource type="Resource" id="m_pad_prompts_in"\]\n(?:[^\n]+\n)*\n', "", 1), (r'SubResource\("m_pad_prompts_in"\), ', "", 1)],
    "project.godot": [(r"\[internationalization\]\n\n[^\n]*\n\n", "", 1)],
    ".github/workflows/ci.yml": [(r"      - name: Text export is current\n        run: \|\n[^\n]*\n[^\n]*\n", "", 1)],
}

#: Files that take the place of what goes.
NEW = {
    "scripts/ui/kit/content_text.gd": '''class_name ContentText
extends RefCounted
## The words of a content resource as the screens show them: null-safe, and a field it does not have reads as nothing.

## Screen words that are looked up by an id that content gives.
const UI_TEXT := {
	"B_WEDGE_SEALED": "SEALED",
	# BV1: the AUTOCLAVE boss's abilities and the words of its marks.
	"B_B1_AC_BARRIER2": "SECOND BARRIER",
	"B_B1_AC_LONGSEAL": "LONG SEALS",
	"B_B1_AC_REGROW": "REGROWTH",
	"B_B1_AC_FASTMEND": "FAST MENDING",
	"B_B1_AC_DEFUSE": "DEFUSING BARRIER",
	"B_B1_QUARANTINED": "QUARANTINED",
}


## `field` of `res`.
static func t(res: Resource, field: String) -> String:
	return String(res.get(field)) if res != null and field in res else ""


## Line `index` of voice line set `set`.
static func voice(set: LineSetData, index: int) -> String:
	return set.lines[index].text if set != null and index >= 0 and index < set.lines.size() and set.lines[index] != null else ""


## A screen word from UI_TEXT.
static func ui_text(key: String) -> String:
	return String(UI_TEXT.get(key, key))


## A signed number for the screen ("+3", "-2", "0").
static func signed(n: int) -> String:
	return ("+%d" % n) if n > 0 else str(n)
''',
    "tests/unit/test_us_english.gd": '''extends GutTest
## Designer ruling 2026-10-13: what the player reads is US English, says STICKER and Integrity and never the older words for them. Read are the text
## fields of all content and every string in the views that has a space in it.

const BRITISH := "\\\\b(anticlockwise|armour\\\\w*|authoris\\\\w*|unauthoris\\\\w*|centre\\\\w*|colour\\\\w*|defence\\\\w*|favour\\\\w*|grey\\\\w*|harbour\\\\w*|kilometre\\\\w*|labelled|licence\\\\w*|litres?|metres?|monetis\\\\w*|neighbour\\\\w*|organis\\\\w*|practising|prioritis\\\\w*|recognis\\\\w*|rumour\\\\w*|sterilis\\\\w*|theatre\\\\w*|behaviour\\\\w*|honour\\\\w*|travelled|cancelled|programme\\\\w*)\\\\b"
const OLD := "\\\\b(payloads?|run health|run hp)\\\\b"
const FIELD := "(?m)^\\"?(?:display_name|letterhead_name|description|text|text_old|text_full|title|premise|label|result_text|warning_text|phase_line|event_text|text_netrun|text_raid)\\"?(?: =|:) \\"((?:[^\\"\\\\\\\\]|\\\\\\\\.)*)\\""


func test_the_content_is_us_english_and_uses_our_words() -> void:
	var fields := RegEx.create_from_string(FIELD)
	var wrong := RegEx.create_from_string("(?i)" + BRITISH + "|" + OLD)
	var hits: Array[String] = []
	var read := 0
	for path in _files("res://content"):
		for m in fields.search_all(FileAccess.get_file_as_string(path)):
			read += 1
			if wrong.search(m.get_string(1)) != null:
				hits.append("%s: %s" % [path.get_file(), m.get_string(1)])
	assert_gt(read, 100, "content has words")
	assert_eq(hits, [] as Array[String])


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out
''',
    "tools/import_b/our_words.gd": r'''extends RefCounted
## The words of the browser build that the game says otherwise: payload is sticker (PTS1), the operative's health is Integrity (PTK1). b_import_lib.gd puts
## them into what it writes.

const FIELDS: Array[String] = ["display_name", "letterhead_name", "description", "text", "text_old", "text_full", "title", "premise", "label", "result_text",
	"warning_text", "phase_line", "event_text", "text_netrun", "text_raid"]
## Exact phrases, in order; barricade and wedge hit points keep HP.
const INTEGRITY_PHRASES: Array = [
	["READOUTS (HP,", "READOUTS (Integrity,"], ["RUN HEALTH", "INTEGRITY"], ["RUN HP", "INTEGRITY"], ["HEALTH FULL", "INTEGRITY FULL"],
	["Health is full.", "Integrity is full."], ["run health", "Integrity"], ["health %d", "Integrity %d"], ["more than %d health", "more than %d Integrity"],
	["HP %d/%d", "Integrity %d/%d"], ["LOST %d HP", "LOST %d Integrity"], ["%s HP", "%s Integrity"], ["%s%% HP", "%s%% Integrity"],
	["patch some HP", "patch some Integrity"], ["the first health you", "the first Integrity you"], ["lose 1 health", "lose 1 Integrity"],
	["next health you", "next Integrity you"],
]


## Puts our words into the text fields of `props`, and of the tables in it.
static func put(props: Dictionary) -> void:
	for f in FIELDS:
		if props.get(f) is String:
			props[f] = integrity_word(sticker_word(props[f]))
	for v: Variant in props.values():
		for t: Variant in (v if v is Array else [v]):
			if t is Dictionary:
				put(t)


## `text` with payload(s) turned into sticker(s), case kept.
static func sticker_word(text: String) -> String:
	var re := RegEx.new()
	re.compile("(?i)\\bpayload(s?)\\b")
	var out: String = ""
	var at: int = 0
	for m in re.search_all(text):
		var w: String = m.get_string()
		var plural: bool = w.to_lower().ends_with("s")
		var base: String = "sticker" + ("s" if plural else "")
		if w == w.to_upper():
			base = base.to_upper()
		elif w[0] == w[0].to_upper():
			base = base.capitalize() if not plural else "Stickers"
		out += text.substr(at, m.get_start() - at) + base
		at = m.get_end()
	return out + text.substr(at)


## `text` with the operative's health named Integrity.
static func integrity_word(text: String) -> String:
	var out: String = text
	for p in INTEGRITY_PHRASES:
		out = out.replace(String(p[0]), String(p[1]))
	return out
''',
}
