class_name WavesHud
extends Control
## The fight HUD (GDD 2.2, 2.11): RAM, run HP, turn, fight status, the stars and the challenge progress, and a free text
## area for hover / inspect / preview text. A view: it reads a WavesSession.

var look: WavesLookData
var _bar: Label
var _challenges: Label
var _info: Label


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
func show_session(s: WavesSession, info: String, shown_hp: int = -1) -> void:
	var st := s.state
	var status := ""
	match s.status():
		WavesResolver.Status.WIN:
			status = "  " + tr("WON") + "  *" + str(s.stars())
		WavesResolver.Status.LOSE:
			status = "  " + tr("LOST")
	_bar.text = "%s %d/%d    %s %d    %s %d%s" % [tr("RAM"), st.ram, s.rules.class_data.ram_per_turn, tr("RUN HP"),
		st.run_hp if shown_hp < 0 else shown_hp, tr("TURN"), st.turn, status]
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
