extends "res://tools/transition_lab/answer_stills.gd"
## Lab: plays the city's answers in time. The news and their times come from `CityNews` and `CityNewsLookData`; here they are only
## drawn over the city view's lab. A press ends them. Edges: E2_win, E2_all, E2_raid, E2_lost, E2_none.
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/answer_lab.tscn -- --edge=E2_win

const K := CityNewsItem.Kind
## Still before the news and after them (seconds), for the eye of who watches the film.
const LEAD := 0.8
const TAIL := 1.6
const EDGES := {"E2_win": ["e1_rest", "a4_lamp"], "E2_all": ["b_quiet", "b_all"], "E2_none": ["a4_lamp", "a4_lamp"], "E2_raid": ["b_from", "b5_raid"], "E2_lost": ["e1_down", "c1_empty"]}

var tell: CityNewsLookData = load(CityNewsLookData.CONFIG_PATH)
var _from: Dictionary
var _to: Dictionary
var telling: CityNewsRun
var _lead := LEAD
var _tail := TAIL
## Whether the new lamps need a wider REST.
var _moves := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := "E2_win"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			edge = a.trim_prefix("--edge=")
	stage = AnswerStage.new()
	add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	stage.open(size)
	marks = CityViewMarks.new(stage)
	signs = AnswerNews.new(stage)
	for c: Control in [marks, hud, _over, signs]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_from = AnswerShots.ALL[EDGES[edge][0]]
	_to = AnswerShots.ALL[EDGES[edge][1]]
	_moves = not is_equal_approx(_rest_of(_from)[1], _rest_of(_to)[1]) or not (_rest_of(_from)[0] as Vector2).is_equal_approx(_rest_of(_to)[0])
	telling = CityNewsRun.new(CityNews.between(_state(_from), _state(_to), tell, _moves), "--still" in OS.get_cmdline_user_args())
	for n in telling.news:
		print("NEWS %s %.2f-%.2f" % [K.keys()[n.kind], n.at, n.end()])


func _rest_of(q: Dictionary) -> Array:
	return stage.fit(q["fit"], CityViewShots.ROOM, CityViewShots.LEAST)


## A shot of the lab as the rules would give it.
func _state(q: Dictionary) -> CityShown:
	var s := CityShown.new()
	for id: int in q["ours"]:
		s.ours.append(StringName(str(id)))
	for id: int in q["free"]:
		s.free.append(StringName(str(id)))
	for p: Dictionary in q["crew"]:
		if q.get("dead", "") == p["sign"]:
			continue
		s.crew.append(StringName(p["sign"]))
		if int(p.get("site", 0)) != 0:
			s.locked[StringName(p["sign"])] = StringName(str(p["site"]))
	for w: Array in q.get("waits", []):
		if int(w[0]) == CityViewMarks.HOME:
			s.choices = 1
		else:
			for id in s.locked:
				if s.locked[id] == StringName(str(w[0])):
					s.levels.append(id)
	for i in int(q.get("powers_lost", 0)):
		s.powers_lost.append(i)
	s.heat = int(q["heat"])
	s.raid_due = q.has("crossed")
	return s


func _process(delta: float) -> void:
	if telling == null:
		return
	if _lead > 0.0:
		_lead -= delta
		_play(_lead > 0.0)
		return
	telling.tick(delta)
	_play(false)
	if telling.over():
		_tail -= delta
	if _tail < 0.0:
		telling = null
		print("DRAWN ", (stage as AnswerStage).drawings)
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and telling != null:
		telling.end()


## The picture now: what was shown before, with every news told that has begun; `waiting` = not even the first.
func _play(waiting: bool) -> void:
	var q := _from.duplicate(true)
	var front_id := 0
	var front_share := 0.0
	var photo := Vector2.ONE  # scale of the photo that lands, and how far its padlock is
	for n in telling.news:
		var into := telling.into(n)
		if waiting or into < 0.0:
			break
		var u := telling.share(n)
		match n.kind:
			K.GROUND:
				q["spots"] = []
				if into > tell.black:
					var id := int(String(n.site))
					(q["ours"] as Array).append(id)
					(q["free"] as Dictionary).erase(id)
					front_id = id if u < 1.0 else 0
					front_share = (into - tell.black) / (n.seconds - tell.black)
			K.PERSON:
				var landed := into >= tell.photo
				if not landed:
					q["held_size"] = lerpf(0.8, 0.52, ease(into / tell.photo, 2.0))
					q["held_at"] = Vector2(26, -44).lerp(Vector2(14, -58), into / tell.photo)
				else:
					q["crew"] = _posted(q["crew"], n)
					photo = Vector2(1.0 + 0.12 * maxf(0.0, 1.0 - (into - tell.photo) / 0.1), 1.0 if into >= tell.photo + tell.padlock * 0.5 else 0.0)
				if n.level and into >= tell.photo + tell.padlock:
					var k := 1.0 + 0.7 * maxf(0.0, 1.0 - (into - tell.photo - tell.padlock) / 0.12)
					q["waits"] = (q.get("waits", []) as Array) + [[int(String(n.site)), AnswerShots.LOCK, k]]
			K.POWER:
				q["powers_lost"] = n.number + 1
				q["power_goes"] = u < 0.75
				q["power_flash"] = maxf(0.0, 1.0 - u * 2.0)
			K.CHOICE:
				q["waits"] = (q.get("waits", []) as Array) + [[CityViewMarks.HOME, Vector2(24, -22), 1.0 + 0.7 * (1.0 - u)]]
			K.RECRUIT:
				if u > 0.3:
					q["crew"] = (_to["crew"] as Array).filter(func(p: Dictionary) -> bool: return p["sign"] == String(n.person)) + (q["crew"] as Array)
			K.HEAT:
				q["heat"] = roundi(lerpf(n.number, n.to, u))
				q["add"] = n.to - int(q["heat"])
			K.LAMPS:
				var lamp := {}
				var way := tell.rest if _moves else 0.0
				if _moves:
					q["fit_to"] = [_to["fit"], smoothstep(0.0, 1.0, into / way)]
					q["awake"] = _to["awake"]
				for i in n.sites.size():
					var id := int(String(n.sites[i]))
					var v := clampf((into - way - i * tell.lamp_apart) / ((n.seconds - way) * 0.7), 0.0, 1.0)
					if v > 0.15:
						q["free"][id] = _to["free"][id]
						lamp[id] = v
				q["lamp"] = lamp
			K.RAID:
				q["crossed"] = _to["crossed"]
				q["crossed_size"] = 1.0 + 0.6 * maxf(0.0, 1.0 - into / 0.2)
				q["dark"] = tell.raid_dark * minf(1.0, u * 3.0)
				if u > 0.12:
					q["free"] = {}
	if telling.over():
		q = _to
	_show(q)
	(stage as AnswerStage).set_front(front_id, front_share, tell)
	for c in _over.get_children():
		if c is CityPhoto and c.posted and photo != Vector2.ONE and c.person.get("landing", false):
			c.scale = Vector2.ONE * photo.x
			c.posted = photo.y > 0.5
			c.queue_redraw()


## `crew` with the person of `n` at the site.
func _posted(crew: Array, n: CityNewsItem) -> Array:
	return crew.map(func(p: Dictionary) -> Dictionary:
		return {"sign": p["sign"], "cls": p["cls"], "site": int(String(n.site)), "landing": true} if p["sign"] == String(n.person) else p)
