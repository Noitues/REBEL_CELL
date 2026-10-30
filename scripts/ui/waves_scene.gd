class_name WavesScene
extends Control
## v2 port S5: the netrun's Shifting Waves fight page. It hosts the S2 fight views (WavesFight, unrestyled) on the
## netrun's own live WavesSession: the views act on the session (Call Down), every change goes back up through
## NetrunSession.waves_after_change (which settles a finished fight: HP, Bloom, rewards) and RunManager.after_step (the
## save). A bar above the fight names the node, the Adjuster, the Bug cards and run HP; CONTINUE returns to the netrun
## page once the fight is settled. Headless never waits: nothing here animates.

const BAR_H := 32.0
## v1c (critic r9 B8): the subtitle bar's own place in this scene: the fight bar's row to the right of its words (the default
## dock covered the fight's RAM / RUN HP / TURN line), one line, clear of CONTINUE at the right edge.
const SUBTITLE_DOCK := Rect2(520, 0, 620, BAR_H)

var fight: WavesFight
var _title: Label
var _continue: Button
var _netrun: NetrunSession
var _fight_info: Dictionary = {}


func _ready() -> void:
	_netrun = RunManager.netrun
	Dialogue.dock_at(SUBTITLE_DOCK, 1)
	var bar := HBoxContainer.new()
	bar.name = "FightBar"
	bar.position = Vector2(8, 2)
	bar.size = Vector2(WavesFight.SIZE_PX.x - 16, BAR_H - 4)
	add_child(bar)
	_title = Label.new()
	_title.name = "FightTitle"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_title)
	_continue = Button.new()
	_continue.name = "Continue"
	_continue.text = tr("CONTINUE")
	_continue.visible = false
	_continue.pressed.connect(continue_run)
	bar.add_child(_continue)
	fight = WavesFight.new()
	fight.name = "WavesFight"
	fight.position = Vector2(0, BAR_H)
	add_child(fight)
	if _netrun == null or _netrun.waves == null:
		_continue.visible = true  # nothing to fight (a stale scene change): only the way back
		_title.text = tr("No fight.")
		return
	fight.attach_session(_netrun.waves, _netrun.waves_rules)
	fight.acted.connect(_on_acted)
	_refresh_title()
	fight.grab_focus()


func _exit_tree() -> void:
	Dialogue.dock_default()  # the next screen's strip takes the bar back


## The bar's words: the node kind, the Adjuster and Bugs, run HP.
func _refresh_title() -> void:
	var parts := PackedStringArray()
	if _netrun.run.v2.has("fight"):  # kept once the fight is settled (the run's fight entry is gone then)
		_fight_info = _netrun.run.v2["fight"].duplicate()
	parts.append(kind_word(String(_fight_info.get("kind", ""))))
	if bool(_fight_info.get("adjuster", false)):
		parts.append(tr("the Adjuster runs it"))
	if _netrun.bug_cards() > 0:
		parts.append(tr("%d Bug card(s)") % _netrun.bug_cards())
	if _netrun.waves == null:
		parts.append(tr("Fight over: %d / %d run HP.") % [_netrun.run.operative.hp, _netrun.run.operative.max_hp])
	_title.text = "  ·  ".join(parts)


## The fight's node words (NetrunWaves.KIND_*).
static func kind_word(kind: String) -> String:
	match kind:
		"elite":
			return TranslationServer.translate("Elite fight")
		"rack_l4":
			return TranslationServer.translate("Server Rack fight")
		"rack":
			return TranslationServer.translate("Final Server Rack fight")
	return TranslationServer.translate("Router fight")


func _on_acted() -> void:
	if _netrun == null:
		return
	_netrun.waves_after_change()
	RunManager.after_step()
	if _netrun.waves == null:
		_continue.visible = true
		_continue.grab_focus()
	_refresh_title()


## CONTINUE: back to the netrun page (the payout, the map or the run's end).
func continue_run() -> void:
	RunManager.leave_waves_fight()
