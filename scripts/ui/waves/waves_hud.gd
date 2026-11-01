class_name WavesHud
extends Control
## The fight HUD (GDD 2.2, 2.11): RAM, run HP, turn, fight status, the stars and the challenge progress, and a free text
## area for hover / inspect / preview text. A view: it reads a WavesSession.

## MO1: the bar's parts (RAM, RUN HP, TURN) are joined by this gap, the status after TURN by STATUS_SEP; bar_point() finds
## a part by them.
const BAR_SEP := "    "
const STATUS_SEP := "  "
## MO1: bar parts by index (bar_point).
const PART_RAM := 0
const PART_HP := 1
const PART_TURN := 2
const PART_STATUS := 3

var look: WavesLookData
var _bar: Label
var _challenges: Label
var _info: Label
## MO1 (WavesMotion): the values the bar shows while a motion replays a play or an END TURN ({ram, hp, turn}, each
## optional; `frozen` keeps the status, the challenges and the info text as they were). Empty = the session's own.
var held: Dictionary = {}
var _session: WavesSession
var _info_text: String = ""
var _shown_hp: int = -1


## Builds the labels.
func setup(p_look: WavesLookData) -> void:
	look = p_look
	_bar = _label(look.font_normal, look.text)
	_bar.position = Vector2(8, 3)
	_challenges = _label(look.font_small + 1, look.text)
	_info = _label(look.font_normal, look.text)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD


func _label(fs: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Places the top bar line, the challenge list and the info text (rects in this node's space).
func layout_parts(bar: Rect2, challenges: Rect2, info: Rect2) -> void:
	_bar.position = bar.position
	_bar.size = bar.size
	_challenges.position = challenges.position
	_challenges.size = challenges.size
	_info.position = info.position
	_info.size = info.size


## Refreshes the bar and the challenges from `s`; `info` is the free text. `shown_hp` >= 0 is the run's HP once the fight is
## settled (V1h B6: the star MEND and the clamp change it after the session's own last frame; one number on every screen).
## MO1: while `held` is `frozen` the challenges and the info text stay as they were (the board has not shown the result).
func show_session(s: WavesSession, info: String, shown_hp: int = -1) -> void:
	_session = s
	_info_text = info
	_shown_hp = shown_hp
	_bar.text = bar_text()
	if held.get("frozen", false):
		return
	var lines := PackedStringArray([tr("CHALLENGES")])
	for c in s.challenges():
		var p := ""
		match int(c["progress"]):
			WavesStars.Progress.MET:
				p = "[x]"
			WavesStars.Progress.FAILED:
				p = "[-]"
			_:
				p = "[ ]"
		lines.append("%s %s -> %s" % [p, challenge_text(c["id"], s.rules.config), reward_word(c["reward"])])
	_challenges.text = "\n".join(lines)
	_info.text = info


## MO1: shows `values` ({ram, hp, turn}, `frozen`) in place of the session's until `release` (a motion replays what changed).
func hold(values: Dictionary) -> void:
	var was_frozen := bool(held.get("frozen", false))
	held = values.duplicate()
	if bool(held.get("frozen", false)) and not was_frozen:
		_info.text = ""
	if _session != null:
		_bar.text = bar_text()


## MO1: the bar shows the session's values again.
func release() -> void:
	held = {}
	if _session != null:
		show_session(_session, _info_text, _shown_hp)


## The bar's parts in order (RAM, RUN HP, TURN, then the status or ""): the held values while a motion replays.
func bar_parts() -> PackedStringArray:
	var s := _session
	var st := s.state
	var status := ""
	if not held.get("frozen", false):
		match s.status():
			WavesResolver.Status.WIN:
				status = tr("FIGHT WON") + "  *" + str(s.stars())
			WavesResolver.Status.LOSE:
				status = tr("FIGHT LOST")
	# F4 (PB-V2-005 B1): the run HP never reads below 0 (a lethal hit leaves -3 in the state), and the turn is the one played:
	# END TURN has already counted on to the next one when the fight is over.
	var hp := maxi(0, st.run_hp if _shown_hp < 0 else _shown_hp)
	var turn := st.turn - 1 if s.is_over() and st.turn > 1 else st.turn
	return PackedStringArray(["%s %d/%d" % [tr("RAM"), int(held.get("ram", st.ram)), s.rules.class_data.ram_per_turn],
		"%s %d" % [tr("RUN HP"), maxi(0, int(held.get("hp", hp)))], "%s %d" % [tr("TURN"), int(held.get("turn", turn))], status])


## The bar's line: RAM, RUN HP and TURN joined by BAR_SEP, then the status (when there is one).
func bar_text() -> String:
	var parts := bar_parts()
	var line := BAR_SEP.join(parts.slice(PART_RAM, PART_STATUS))
	return line + (STATUS_SEP + parts[PART_STATUS] if parts[PART_STATUS] != "" else "")


## MO1: the bar label (WavesMotion pops it).
func bar_label() -> Label:
	return _bar


## MO1: the global point over bar part `part` (PART_RAM / PART_HP / PART_TURN): where its number pops.
func bar_point(part: int) -> Vector2:
	if _session == null:
		return _bar.get_global_rect().get_center()
	var parts := bar_parts()
	var font := _bar.get_theme_font(&"font")
	var fs := _bar.get_theme_font_size(&"font_size")
	var before := BAR_SEP.join(parts.slice(PART_RAM, part)) + (BAR_SEP if part > PART_RAM else "")
	var x := font.get_string_size(before, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x \
		+ font.get_string_size(parts[part], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5
	return _bar.get_global_rect().position + Vector2(x, _bar.size.y * 0.5)


## V1f (GDD 2.11, 2.12): a challenge in player words, the number from the Stars config.
static func challenge_text(id: StringName, cfg: WavesConfigData) -> String:
	match id:
		WavesStars.BROKEN_SLICES:
			return TranslationServer.translate("Break at most %d slices") % cfg.star_max_broken
		WavesStars.CLEAN:
			return TranslationServer.translate("Take at most %d pip of damage") % cfg.star_max_pips_lost
		WavesStars.TRIGGER_HITS:
			return TranslationServer.translate("Trigger %d or more units") % cfg.star_trigger_hits
		WavesStars.ADJUSTER:
			return TranslationServer.translate("Hit the Adjuster for %d, or kill it") % cfg.star_adjuster_damage
	return String(id).capitalize()


## V1f: a star reward type (WavesConfigData.star_reward_types) as the player's word.
static func reward_word(reward: StringName) -> String:
	match reward:
		&"dose":
			return TranslationServer.translate("DOSE")
		&"defense_card":
			return TranslationServer.translate("defense card")
	return TranslationServer.translate("MEND")
