class_name RaidPanelFacts
extends RefCounted
## What the campaign says to the panels over a raid (`RaidPanels.campaign`): our HQ, its wheel, the places, the people and who is hurt. It is read when a
## panel opens and changes nothing; what the raid itself knows is laid over it there.

const HURT := "HURT, AT HQ"


## Of campaign `gs`, whose city is told by `city`; `book`: the raid's own words.
static func of(gs: BCampaignSession, city: CityCampaign, book: RaidBoardBook) -> PanelFacts:
	var c := gs.c
	var f := PanelFacts.new()
	f.book = book
	f.health = RaidBCampaign.share(c.hq_hp, c.hq_max)
	f.root = {"doc": c.doc, "dmg": c.root_dmg, "combos": c.doc_combos, "wedges": c.hq_max, "health": "%d / %d" % [c.hq_hp, c.hq_max], "says": {}}
	for w: int in c.doc:
		var d := BCellDoctrine.doc_of(c.doc[w])
		if d != null:
			f.root["says"][w] = {"name": d.display_name, "says": gs.cell.text_of(d)}
	_boss(f, c, city.model)
	f.heat = c.heat
	f.heat_marks.assign(city.model.lines)
	f.heat_most = city.model.lines.back() if not city.model.lines.is_empty() else 100
	_places(f, city.model, book)
	for o in c.crew:
		f.people.append(_person(o.cs, o.cls, o.lv, c.bench.has(o.id), book))
	return f


static func _boss(f: PanelFacts, c: BCampaignState, model: CityViewModel) -> void:
	var corp := load("res://content/corporations/%s.tres" % c.corp.to_lower()) as CorporationData
	f.corp = {"name": corp.display_name, "letterhead": corp.letterhead_name}
	for a in CityAnswer.abilities():
		var gone := String(c.site(a["site"]).get("state", "")) == "claimed"
		f.powers.append({"sign": {}, "name": a["name"], "says": "off while %s is ours" % String(model.sites[CityCampaign.place_of(a["site"]).x]["name"]).to_upper(), "gone": gone})


## The places that are ours, those of one kind together, in the order of the city.
static func _places(f: PanelFacts, model: CityViewModel, book: RaidBoardBook) -> void:
	for at in model.ours:
		if at == CityViewModel.HOME:
			continue
		var site: Dictionary = model.sites[at]
		var kind := String(site["kind"])
		var i := f.places.find_custom(func(q: Dictionary) -> bool: return q["sign"]["id"] == kind)
		if i < 0:
			i = f.places.size()
			var q := book.of("sites", kind)
			f.places.append({"sign": {"of": "site", "id": kind}, "name": q.get("name", kind), "says": q.get("says", ""), "count": 0, "names": [], "down": false, "who": []})
		f.places[i]["count"] += 1
		f.places[i]["names"].append(String(site["name"]).to_upper())


static func _person(cs: String, cls: String, level: int, hurt: bool, book: RaidBoardBook) -> Dictionary:
	var job := book.of("classes", cls)
	var brings: Array = []
	for card: Array in RaidBoardView.CARDS:
		if (job.get("brings", []) as Array).has(card[0]):
			brings.append({"sign": {"of": "trap", "id": card[0]}, "name": card[1], "says": ""})
	return {"id": StringName(cs), "name": cs, "face": BHqLook.CLASS_BUST.get(cls, &""), "sign": {"of": "class", "id": cls}, "job": cls, "level": "LEVEL %d" % level,
		"hp": 0, "hp_most": 0, "hurt": hurt, "out": HURT if hurt else "", "record": [], "deck": [], "hand": [], "to_come": [], "wheel": {}, "talents": [], "implants": [], "helps": {},
		"post": {}, "brings": [] if hurt else brings, "says": "Not in this raid." if hurt else job.get("says", "")}
