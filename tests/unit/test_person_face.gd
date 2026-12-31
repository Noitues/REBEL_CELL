extends GutTest
## One face per person: every place that shows one of the crew takes it from `PersonFace`, and no script draws a face of its own.

const CLASSES: Array[String] = ["GUNNER", "SAPPER", "HACKER", "FIXER"]
const RULES := "res://content/b/campaign_rules/b_campaign_rules.tres"
## Who may touch the painted faces: the source, the sheets, the pencil that lays a print, and the talking feed.
const MAY: Array[String] = ["person_face.gd", "portrait_bust.gd", "portrait_art.gd", "portrait_feed.gd"]


func test_everybody_has_the_notebooks_face_everywhere() -> void:
	var names: PackedStringArray = (load(RULES) as BCampaignRulesData).callsigns
	assert_gt(names.size(), 20)
	var look := load(CityViewLookData.CONFIG_PATH) as CityViewLookData
	for cls in CLASSES:
		for cs in names:
			var row := _row(PersonFace.bust(cls, cs))
			var book: Control = autofree(BHqLook.bust(cls, cs, Vector2(80, 80)))
			assert_eq(_row((book.get_child(1) as TextureRect).texture), row, "notebook: " + cs)
			var city: CityHandPhoto = autofree(CityHandPhoto.new({"cls": cls, "sign": cs.to_upper()}, look))
			assert_eq(_row(city.face()), row, "city: " + cs)
			var runner: RunnerPhoto = autofree(RunnerPhoto.new({"class_id": PersonFace.set_of(cls), "name": cs}))
			assert_eq(_row(runner._card.face()), row, "end of a run: " + cs)
			var who := EndCampaign.print_of({"cls": cls, "cs": cs})
			var wall: CrewPrint = autofree(CrewPrint.new(who, look.card_size, 0.0, false))
			assert_eq(int(wall.subject["variant"]), row, "the campaign's end: " + cs)
			assert_eq(int(PortraitArt.operative_subject(who["class_id"], cs.to_upper(), cs)["variant"]), row, "reports and files: " + cs)
			assert_eq(city.face().atlas, PortraitBust.print_sheet(PersonFace.set_of(cls)))


func test_no_script_draws_a_face_of_its_own() -> void:
	var own: Array[String] = []
	for root: String in ["res://scripts", "res://tools/city_view_lab", "res://tools/transition_lab"]:
		_scan(root, own)
	assert_eq(own, [] as Array[String], "ask PersonFace")


func _row(face: Texture2D) -> int:
	return roundi((face as AtlasTexture).region.position.y / PortraitBust.CELL.y)


func _scan(dir: String, own: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd") or f in MAY:
			continue
		var text := FileAccess.get_file_as_string(dir.path_join(f))
		for word: String in ["PortraitBust.texture(", "PortraitBust.print_texture(", "PortraitBust.sheet(", "PortraitBust.print_sheet(", "assets/portraits/"]:
			if text.contains(word):
				own.append("%s: %s" % [f, word])
	for d in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(d), own)
