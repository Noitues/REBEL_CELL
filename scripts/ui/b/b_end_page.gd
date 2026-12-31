class_name BEndPage
extends Control
## The campaign on show is over (screen `end`): its last picture over the city it was fought for (`CampaignEndView`), told by `EndCampaign`, and the way
## home from it. Where the city cannot be drawn the port's own page stands (`BEndScreen`).

signal title_pressed
signal new_pressed
## The camera is over the whole city: nobody sees a street any more.
signal is_up

const ENDS := {EndCampaign.At.WON: HqCaseFile.End.WON}
const HOME_SHARE := 0.36
const MARGIN := 60.0

var gs: BCampaignSession
var view: CampaignEndView


## True where this end can be shown.
static func is_on() -> bool:
	return TitleCity.takes()


func _init() -> void:
	name = "BEndPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The campaign that is over; once. `before`: what its end has shown already (`BCampaignEnd.hand_over`), or null.
func setup(session: BCampaignSession, before: Control = null) -> void:
	if view != null:
		return
	gs = session
	var places := TitleCity.places((load(TitleCityLook.CONFIG_PATH) as TitleCityLook).places)
	view = CampaignEndView.new()
	view.before = before
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(view)
	view.main_menu_pressed.connect(title_pressed.emit)
	view.new_campaign_pressed.connect(new_pressed.emit)
	view.is_up.connect(is_up.emit)
	view.open(ENDS.get(EndCampaign.at(gs), HqCaseFile.End.LOST), BCityPage.facts_of(gs).model, EndCampaign.hq(gs, places), EndCampaign.file(gs, places), photos)


## Home from the file to the title, which `change` puts up; `slot`: a new campaign is chosen there at once (-1: none). False: the file does not lie yet.
func home(change: Callable, slot: int = -1) -> bool:
	return view != null and view.file != null and RunBridge.home_from_end(self, view.file, view.city, change, slot)


## The photos in the file, out of the city's last picture `shot` (null: none was drawn) round `points` (`CampaignEndView.points`): our HQ (won: their
## boss), what we held, and who gave them the most trouble.
func photos(shot: Image, points: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var file := view.told
	var all := Rect2()
	var home := Vector2.INF
	for p: Dictionary in points:
		all = Rect2(p["at"], Vector2.ZERO) if home == Vector2.INF and all == Rect2() else all.expand(p["at"])
		if p["home"]:
			home = p["at"]
	var ours := {"caption": "HOME SERVER - %d/%d" % [file.home_now, file.home_max]}
	if file.won:
		ours = {"caption": "%s - OFFLINE" % file.boss_name, "subject": PortraitArt.enemy_subject(StringName(file.boss_name.to_lower()), file.boss_name, file.corporation_id, true)}
	elif shot != null and home != Vector2.INF:
		ours["texture"] = _cut(shot, home, shot.get_height() * HOME_SHARE)
	out.append(ours)
	var held := {"caption": "NODES AT THE END"}
	if shot != null and not points.is_empty():
		all = all.grow(MARGIN)
		held["texture"] = _cut(shot, all.get_center(), maxf(all.size.x, all.size.y))
	out.append(held)
	var worst := file.most_troublesome
	if not worst.is_empty():
		out.append({"caption": "%s - %s" % [worst["name"], "AT LARGE" if worst["alive"] else "DECEASED"], "subject": PortraitArt.operative_subject(worst["class_id"], worst["id"], worst["name"])})
	return out


static func _cut(shot: Image, at: Vector2, side: float) -> ImageTexture:
	var most := minf(side, minf(shot.get_width(), shot.get_height()))
	var from := (at - Vector2.ONE * most * 0.5).clamp(Vector2.ZERO, Vector2(shot.get_size()) - Vector2.ONE * most)
	return ImageTexture.create_from_image(shot.get_region(Rect2i(Rect2(from, Vector2.ONE * most))))
