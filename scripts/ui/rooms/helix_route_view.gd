class_name HelixRouteView
extends WorldRouteView
## The page of the run at their HQ: `WorldRouteView` on THE GENOME CORE (docs/storyboards/transitions/H1b_the_climb.md). Choice, keys, pencil and power cut are
## the street's own; here is only that the eye goes its own way round the helix and in at a window of it.


func _make_rig() -> RouteRig:
	return HelixRouteRig.new()


func passage_camera(u: float) -> void:
	if _street_stand == null or _room_stand == null:
		return
	var from := EyePose.seeing(_street_stand)
	var into := EyePose.seeing(_room_stand)
	if room_now() == null:
		ground().stand_at(from.mix(into, u))
		return
	var at := float(HelixRouteData.helix()["window_at"])
	var window := EyePose.seeing(_window_stand)
	ground().stand_at(from.mix(window, smoothstep(0.0, 1.0, u / at)) if u < at else window.mix(into, (u - at) / (1.0 - at)))
