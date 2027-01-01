class_name NetrunRoomLife
extends Node3D
## PLU1 NR4 (designer playtest 2026-11-24, "alive"): every room version of the netrun street shows at least one animated effect:
## a room-light flicker, a neon sign that drops out, dripping pipes, a fan, steam. View only. Which effects a room gets comes
## from the dims.room_life table (the kind's list, plus the underground list for a room under grade; every kind has the
## flicker or an effect of its own, tests/unit/test_plu1_room_life.gd); the phase of each is drawn from the room's own key,
## so two rooms are never in step. The maths are pure functions of (room hash, time): integer hashing, no randomness stream.
## Photosensitivity: at most ONE dip per slot (slot_s >= 0.5 s), so never a strobe. Under reduce effects (Settings) every
## effect rests at its end state: full light, a still fan, no drop.

const SURFACE_DARK := "metal_dark"
const FX_FLICKER := "flicker"
const FX_SIGN := "sign"
const FX_DRIP := "drip"
const FX_FAN := "fan"
const FX_STEAM := "steam"
const FX_ALL: Array[String] = [FX_DRIP, FX_FAN, FX_FLICKER, FX_SIGN, FX_STEAM]

var effects: Array[Dictionary] = []
var life: Dictionary = {}
var time: float = 0.0
var time_override: float = -1.0
var _key_light: OmniLight3D = null
var _last_f: float = 1.0  # the factor the key light carries now (its energy is scaled by the room's state in between)
# the lit meshes that flicker: n3d_emit's per-instance `life` factor (a material of its own per room made every frame of
# the street cost seconds, a shared material with an instance uniform costs nothing)
var _fixture: MeshInstance3D = null
var _sign: MeshInstance3D = null
var _drops: Array[Dictionary] = []  # {node, x, y_top, y_bot, h}
var _fans: Array[Dictionary] = []  # {node, speed, phase}
var _puffs: Array[Dictionary] = []  # {node, y, x, h}
var _h_flick: int = 0
var _h_sign: int = 0


## A stable 31-bit hash of `s` (FNV-1a over its UTF-8 bytes). Pure.
static func hash_of(s: String) -> int:
	var h: int = 2166136261
	for b: int in s.to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0x7fffffff
	return h


## A value in [0, 1) from two ints (a hash and a counter). Pure.
static func unit(h: int, n: int) -> float:
	var x: int = ((h + 1) * 73856093) ^ ((n + 7) * 19349663)
	x = (x ^ (x >> 13)) * 1274126177
	x = (x ^ (x >> 16)) & 0xffffff
	return float(x) / 16777216.0


## The light factor (1 - depth .. 1) of a flickering source `h` at time `t`: in each slot of `slot_s` seconds there is a dip with
## probability `share`, starting at a hashed time in the slot, `dip_s` long, a smooth dip `depth` deep, and rarely (share of the
## dips) a double flicker. Never more than one dip event per slot. Pure.
static func flicker_factor(h: int, t: float, slot_s: float, share: float, dip_s: float, depth: float) -> float:
	if t < 0.0 or slot_s <= 0.0:
		return 1.0
	var slot: int = int(floor(t / slot_s))
	if unit(h, slot * 3) >= share:
		return 1.0
	var span: float = maxf(slot_s - dip_s, 0.0)
	var start: float = unit(h, slot * 3 + 1) * span
	var local: float = t - float(slot) * slot_s - start
	if local < 0.0 or local > dip_s:
		return 1.0
	var u: float = local / maxf(dip_s, 0.001)
	var dip: float = sin(u * PI)
	if unit(h, slot * 3 + 2) < 0.3:
		dip *= 0.5 + 0.5 * cos(u * PI * 4.0)  # a stutter inside the one dip
	return 1.0 - depth * clampf(dip, 0.0, 1.0)


## A drop's fall share (0 at the pipe .. 1 at the floor, -1 while it waits for the next) at time `t`, period `every_s`, the room's
## own phase from `h`. Pure.
static func drip_at(h: int, t: float, every_s: float, fall_share: float) -> float:
	var p: float = fposmod(t / maxf(every_s, 0.01) + unit(h, 11), 1.0)
	return p / fall_share if p < fall_share else -1.0


## The effects room `key` of kind `kind` gets: [{fx, h (its own hash), n (variant count)}], from `life` (dims.room_life: "kinds"
## kind -> [fx], "fallback" [fx] for a kind the table does not know, "under_add" [fx] added to a room under grade). Sorted by
## effect id; never empty (a kind without a list takes the fallback; an empty fallback takes the flicker). Pure.
static func plan(life_cfg: Dictionary, kind: String, under: bool, key: String) -> Array[Dictionary]:
	var ids: Array = ((life_cfg.get("kinds", {}) as Dictionary).get(kind, life_cfg.get("fallback", [FX_FLICKER])) as Array).duplicate()
	if under:
		for a: Variant in life_cfg.get("under_add", []):
			if not ids.has(a):
				ids.append(a)
	if ids.is_empty():
		ids.append(FX_FLICKER)
	var names: Array[String] = []
	for i: Variant in ids:
		names.append(String(i))
	IdSort.sort_ids(names)
	var out: Array[Dictionary] = []
	for fx in names:
		out.append({"fx": fx, "h": hash_of("%s|%s" % [key, fx])})
	return out


## Adds the life of room `key` (`kind`, `under` grade) to `root`, a room (or a module: sewer, gallery, shaft) of the kit's, within
## `b` {x0, x1, y0, y1, zb, zf} (m). Returns the node (null when the def has no room_life table). The room's own Key light and
## Fixture (when `root` has them) are the ones that flicker.
static func attach(kit: NetrunModuleKit, root: Node3D, b: Dictionary, kind: String, under: bool, key: String) -> NetrunRoomLife:
	var cfg: Dictionary = kit.def.dims.get("room_life", {})
	if cfg.is_empty():
		return null
	var n := NetrunRoomLife.new()
	n.name = "Life"
	n.life = cfg
	n.effects = plan(cfg, kind, under, key)
	root.add_child(n)
	for e: Dictionary in n.effects:
		n._build(kit, root, b, e, key)
	return n


func _build(kit: NetrunModuleKit, root: Node3D, b: Dictionary, e: Dictionary, key: String) -> void:
	var fx: String = String(e["fx"])
	var h: int = int(e["h"])
	var cfg: Dictionary = life.get(fx, {})
	var x0: float = float(b["x0"])
	var x1: float = float(b["x1"])
	var y0: float = float(b["y0"])
	var y1: float = float(b["y1"])
	var zb: float = float(b["zb"])
	var zf: float = float(b["zf"])
	var rx: float = lerpf(x0 + 0.8, x1 - 0.8, unit(h, 1))
	match fx:
		FX_FLICKER:
			_h_flick = h
			# the room's own Key light casts a shadow, and a shadow light whose energy changes every frame is redrawn every frame
			# (seconds a frame with a street of rooms): the flicker drives a shadowless light of its own beside it
			var key_l := root.get_node_or_null("Key") as OmniLight3D
			if key_l != null:
				_key_light = NetrunModuleKit.omni(root, "Flick", key_l.position, key_l.light_color,
					key_l.light_energy * float(cfg.get("flick_k", 0.6)), key_l.omni_range)
			var fix := root.get_node_or_null("Fixture") as MeshInstance3D
			if fix == null:
				# a module with no fixture of its own (a sewer, a gallery): a tube under its ceiling and its light
				var kc: Color = cfg.get("col", Color(0.9, 0.85, 0.7))
				fix = NetrunModuleKit.box(root, "Fixture", Vector3(rx, y1 - 0.12, (zb + zf) * 0.5), Vector3(1.2, 0.08, 0.24),
					kit.emit(kc, float(cfg.get("fixture_k", 5.0))), false)
				_key_light = NetrunModuleKit.omni(root, "Key", Vector3(rx, y1 - 0.5, (zb + zf) * 0.5), kc,
					float(cfg.get("light_e", 0.8)), maxf(x1 - x0, 3.0) * 0.6)
			_fixture = fix
		FX_SIGN:
			_h_sign = h
			var cols: Array = cfg.get("cols", [Color(0.3, 0.9, 1.0), Color(1.0, 0.4, 0.75), Color(0.95, 0.85, 0.35)])
			var sc: Color = cols[int(unit(h, 2) * float(cols.size())) % cols.size()]
			var sk: float = float(cfg.get("k", 4.0))
			var sm: ShaderMaterial = kit.emit(sc, sk)
			var sw: Vector2 = cfg.get("size", Vector2(0.9, 0.24))
			_sign = NetrunModuleKit.box(root, "Sign", Vector3(rx, lerpf(y0 + (y1 - y0) * 0.55, y1 - 0.7, unit(h, 3)), zb + 0.08),
				Vector3(sw.x, sw.y, 0.05), sm, false)
		FX_DRIP:
			var pc := Node3D.new()
			pc.name = "Drip_" + key
			root.add_child(pc)
			var yt: float = y1 - float(cfg.get("pipe_drop_m", 0.35))
			NetrunModuleKit.box(pc, "Pipe", Vector3(rx, y1 - 0.18, zb + 0.35), Vector3(0.14, 0.14, 0.14), kit.surface(SURFACE_DARK), false)
			var dm: ShaderMaterial = kit.emit(cfg.get("col", Color(0.55, 0.85, 1.0)), float(cfg.get("k", 3.0)))
			var ds: float = float(cfg.get("size_m", 0.05))
			var drop: MeshInstance3D = NetrunModuleKit.box(pc, "Drop", Vector3(rx, yt, zb + 0.35), Vector3(ds, ds * 2.4, ds), dm, false)
			_drops.append({"node": drop, "x": rx, "y_top": yt, "y_bot": y0 + ds, "h": h})
		FX_FAN:
			var fr: float = float(cfg.get("radius_m", 0.4))
			var fn := Node3D.new()
			fn.name = "Fan_" + key
			fn.position = Vector3(lerpf(x0 + fr + 0.4, x1 - fr - 0.4, unit(h, 4)), y1 - fr - 0.45, zb + 0.12)
			root.add_child(fn)
			var dark: ShaderMaterial = kit.surface(SURFACE_DARK)
			NetrunModuleKit.box(fn, "Hub", Vector3.ZERO, Vector3(0.12, 0.12, 0.1), dark, false)
			for i in int(cfg.get("blades", 4)):
				var bl: MeshInstance3D = NetrunModuleKit.box(fn, "Blade", Vector3.ZERO, Vector3(fr * 2.0, 0.09, 0.03), dark, false)
				bl.rotation.z = PI * float(i) / float(int(cfg.get("blades", 4)))
			var housing: MeshInstance3D = NetrunModuleKit.box(root, "FanBox", fn.position + Vector3(0.0, 0.0, -0.06),
				Vector3(fr * 2.5, fr * 2.5, 0.06), kit.surface("metal_dirty"), false)
			housing.name = "FanBox"
			_fans.append({"node": fn, "speed": float(cfg.get("speed", 4.0)) * lerpf(0.7, 1.3, unit(h, 5)), "phase": unit(h, 6) * TAU})
		FX_STEAM:
			var sn: Node3D = kit.steam(root, Vector3(lerpf(x0 + 1.0, x1 - 1.0, unit(h, 7)), y0, zb + float(cfg.get("z_m", 1.2))),
				key, float(cfg.get("h_m", 1.6)))
			for c in sn.get_children():
				if c.name.begins_with("Puff"):
					_puffs.append({"node": c, "y": (c as Node3D).position.y, "x": (c as Node3D).position.x, "h": h, "i": _puffs.size()})


func _process(delta: float) -> void:
	var live: bool = not Settings.reduce_effects
	if live and time_override < 0.0:
		time += delta
	var t: float = time_override if time_override >= 0.0 else time
	if not live:
		t = -1.0
	_apply(t)


## Capture / test hook: sets the clock to `t` seconds (a negative value gives it back to the frame clock).
func set_time(t: float) -> void:
	time_override = t
	_apply(t)


## Applies every effect at time `t` (a negative `t`: the rest state).
func _apply(t: float) -> void:
	var fl: Dictionary = life.get(FX_FLICKER, {})
	var f: float = flicker_factor(_h_flick, t, float(fl.get("slot_s", 2.4)), float(fl.get("share", 0.4)), float(fl.get("dip_s", 0.4)),
		float(fl.get("depth", 0.75)))
	if _key_light != null and is_instance_valid(_key_light):
		_key_light.light_energy = _key_light.light_energy / _last_f * f
		_last_f = f
	if _fixture != null:
		_fixture.set_instance_shader_parameter(&"life", f)
	if _sign != null:
		var sg: Dictionary = life.get(FX_SIGN, {})
		var sf: float = flicker_factor(_h_sign, t, float(sg.get("slot_s", 1.6)), float(sg.get("share", 0.55)), float(sg.get("dip_s", 0.5)),
			float(sg.get("depth", 0.92)))
		_sign.set_instance_shader_parameter(&"life", sf)
	var dr: Dictionary = life.get(FX_DRIP, {})
	for d: Dictionary in _drops:
		var node: Node3D = d["node"]
		var s: float = drip_at(int(d["h"]), t, float(dr.get("every_s", 1.7)), float(dr.get("fall_share", 0.45))) if t >= 0.0 else -1.0
		node.visible = s >= 0.0
		if s >= 0.0:
			node.position.y = lerpf(float(d["y_top"]), float(d["y_bot"]), s * s)  # it speeds up as it falls
	for fn: Dictionary in _fans:
		(fn["node"] as Node3D).rotation.z = float(fn["phase"]) + (maxf(t, 0.0) * float(fn["speed"]))
	var st: Dictionary = life.get(FX_STEAM, {})
	for p: Dictionary in _puffs:
		var pn: Node3D = p["node"]
		var ph: float = unit(int(p["h"]), 20 + int(p["i"])) * TAU
		var tt: float = maxf(t, 0.0)
		pn.position.y = float(p["y"]) + float(st.get("bob_m", 0.18)) * sin(tt * float(st.get("rate", 1.1)) + ph)
		pn.position.x = float(p["x"]) + float(st.get("sway_m", 0.15)) * sin(tt * float(st.get("rate", 1.1)) * 0.7 + ph * 1.3)
