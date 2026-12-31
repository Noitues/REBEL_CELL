extends "res://tools/transition_lab/end_lab.gd"
## Stills for the board of the run up THE GENOME CORE (docs/storyboards/transitions/H1b_the_climb.md): the World's own picture from the stands of the
## climb, and where the rooms are in it (one JSON line a still). `--out=<dir>`, `--only=<name,...>`. Dev tool.

## The model's own measures (`hq_preset.py`): floors, degrees a floor, the strand's circle to its outer edge.
const FLOORS := 27
const TWIST := 360.0 / 27.0
const STRAND := 40.0 / 52.5
## Rung 1 is just over the plinth, rung r on the bridge of floor 3 (r - 1); the crown is the top.
const RUNGS: Array[float] = [1.0, 3.0, 6.0, 9.0, 12.0, 15.0, 18.0, 21.0, 24.0]


func _h1_first() -> void:
	var out := "user://helix_board"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(out)
	world.set_street_power(World.POWER_ALL)
	world.core.set_gate(1.0)
	world.core.set_levels([0.0, 0.0, 1.0, 1.0, 0.0])
	world.core.set_alarm([0.0, 0.0, 1.0, 1.0, 0.0])
	var stands := {"gate": HqPose.gate(), "r1": _before(1.6, 300.0, 56.0, HqPose.FAR), "r3": _before(7.2, 300.0, 56.0, HqPose.FAR), "r5": _before(13.0, 300.0, 56.0, HqPose.FAR),
		"crown": _before(25.2, 330.0, 56.0, HqPose.FAR), "all": _before(14.2, 1150.0, 66.0, HqPose.FAR)}
	for id: String in stands:
		if only != "" and not id in only.split(","):
			continue
		world.show_from((stands[id] as HqPose).world_pose(world.look.metre))
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, id])
		var at := {}
		for r in RUNGS.size():
			for t in 2:
				at["%d%s" % [r + 1, "AB"[t]]] = _seen(stands[id], strand(RUNGS[r] - 0.55, t))
		at["crown"] = _seen(stands[id], _axis(27.0))
		for i in GenomeCore.POWERS:
			var l := world.core.length_of(i)
			at["p%d" % i] = _seen(stands[id], Vector3(GenomeCore.SITE.x, (l.x + l.y) * 0.5, GenomeCore.SITE.y))
		print("HELIX %s %s" % [id, JSON.stringify(at)])


func _height(f: float) -> float:
	var foot := world.core.length_of(0).x
	return lerpf(foot, world.core.top(), f / FLOORS)


func _axis(f: float) -> Vector3:
	return Vector3(GenomeCore.SITE.x, _height(f), GenomeCore.SITE.y)


## The middle of strand `t` at floor `f` (the model counts them from 1: the middle of floor 3 is 2.45).
func strand(f: float, t: int) -> Vector3:
	var a := deg_to_rad(90.0 + TWIST * f + 180.0 * t)
	return _axis(f) + Vector3(sin(a), 0, -cos(a)) * world.core.look.wide * 0.5 * STRAND


## Before floor `f`, both strands left and right: the eye goes round with the helix as it climbs.
func _before(f: float, away: float, lens: float, reach := HqPose.NEAR) -> HqPose:
	var a := deg_to_rad(180.0 + TWIST * f)
	return HqPose.seen(_axis(f) + Vector3(sin(a), 0.12, -cos(a)) * away, _axis(f), lens, reach)


## Where `p` is on the screen (px; nothing behind the eye).
func _seen(s: HqPose, p: Vector3) -> Array:
	var b := Basis.looking_at(s.way)
	var q := b.inverse() * (p - s.eye)
	if q.z >= -1.0:
		return []
	var k := size.x * 0.5 / tan(deg_to_rad(s.lens * 0.5))
	return [roundi(size.x * 0.5 + q.x / -q.z * k), roundi(size.y * 0.5 - q.y / -q.z * k)]
