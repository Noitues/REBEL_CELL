extends Node
## CRASH1 stress (windowed only, via tools/run_windowed.py): bakes every kit card in rounds, concurrently, some rounds with the host
## freed mid-bake (a fight left / a hand rebuilt), clearing the bake cache each round. Prints "crash1: round N" markers and "crash1: done".
## Usage: python tools/run_windowed.py --log <log> -- res://tools/dev/crash1_stress.tscn -- --rounds=40

var rounds: int = 40
var _pending: int = 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rounds="):
			rounds = int(a.substr(9))
	_run.call_deferred()


func _bake(host: Node, id: String) -> void:
	_pending += 1
	var tex: Texture2D = await FwCardView.baked_texture(host, id)
	_pending -= 1
	if tex != null and (tex.get_width() <= 0):
		print("crash1: empty tex ", id)


## Hand cards beside the bakes: placeholder faces (fx snapshot viewports), hovered, one played (dissolve), the row freed mid-snapshot.
func _hand(host: Control, ids: Array[String], r: int) -> Array[FwHandCard]:
	var out: Array[FwHandCard] = []
	for i in 5:
		var c := FwHandCard.new()
		var id: String = ids[(r + i) % ids.size()]
		c.setup(i, id, id, 1, "", PackedStringArray(), i == 0, true, null)
		c.position = Vector2(i * 150, 400)
		host.add_child(c)
		out.append(c)
	for c in out:
		c.set_hovered(true)
	if r % 2 == 0:
		out[1].play_dissolve()
	return out


func _run() -> void:
	var ids: Array[String] = []
	for c: Variant in FwKit.json("cards_layout.json").get("cards", []):
		if c is Dictionary and not FwKit.json("vector/%s/layers.json" % String((c as Dictionary)["id"])).is_empty():
			ids.append(String((c as Dictionary)["id"]))
	print("crash1: ids ", ids.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for r in rounds:
		FwCardView._baked.clear()
		var host := Control.new()
		add_child(host)
		var n: int = mini(ids.size(), 6 + (r % 7))
		for i in n:
			_bake(host, ids[(r * 3 + i) % ids.size()])
		var cards: Array[FwHandCard] = _hand(host, ids, r)
		var mode: int = r % 3
		if mode == 0:
			var frames: int = rng.randi_range(0, 7)
			for f in frames:
				await get_tree().process_frame
			host.queue_free()
		elif mode == 1:
			host.queue_free()
		else:
			var guard: int = 0
			while _pending > 0 and guard < 600:
				guard += 1
				await get_tree().process_frame
			host.queue_free()
		await get_tree().process_frame
		print("crash1: round ", r)
	var g: int = 0
	while _pending > 0 and g < 600:
		g += 1
		await get_tree().process_frame
	print("crash1: done")
	get_tree().quit()
