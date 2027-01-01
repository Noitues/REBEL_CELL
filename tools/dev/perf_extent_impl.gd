extends RefCounted
## PERF2: prints the city rect, the campaign's site box (every site, our HQ and the corp HQ, in lots) and the share of
## prisms, chunks and parks inside that box grown by --margin lots.


func run(tree: SceneTree) -> void:
	var seed := 7
	var margin := 12
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--margin="):
			margin = int(a.trim_prefix("--margin="))
	var t0 := Time.get_ticks_usec()
	var gs := BCampaignSession.new_campaign(seed, null, null, BCitySource.maker())
	print("EXTENT campaign %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var cm: BCityMap = gs.city
	var box := Rect2i()
	var first := true
	for s in gs.c.sites:
		var p: Dictionary = cm.site_place(String(s["id"]))
		if p.is_empty():
			continue
		var cell: Rect2i = p["cell"]
		box = cell if first else box.merge(cell)
		first = false
	var home: Dictionary = cm.place_at(0, cm.our_row)
	if not home.is_empty():
		box = box.merge(home["cell"])
	print("EXTENT seed %d city %s map rect %s home %s corp %s sites box %s" % [seed, str(CityView3D.CONFIG.city_rect), str(cm.rect), str(cm.home_rect), str(cm.corp_rect), str(box)])
	var m: CityModel = CityModel.shared(CityView3D.CONFIG, gs.c.city_seed)
	var grown := box.grow(margin)
	var inside := 0
	for pr: Dictionary in m.prisms:
		var c: Vector2i = (pr["cell"] as Rect2i).position
		if grown.has_point(c):
			inside += 1
	var ch_in := 0
	for k: Vector2i in m.chunks:
		if grown.intersects(m.chunks[k]["rect"]):
			ch_in += 1
	var parks := CityParkKit.parks_in(m.city_seed, CityView3D.CONFIG.city_rect)
	var pk_in := 0
	for l: Vector2i in parks:
		if grown.has_point(l):
			pk_in += 1
	print("EXTENT margin %d: prisms %d/%d chunks %d/%d park lots %d/%d" % [margin, inside, m.prisms.size(), ch_in, m.chunks.size(), pk_in, parks.size()])
	tree.quit(0)
