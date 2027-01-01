extends GutTest
## CRASH1: a card bake whose host is freed while it waits (a fight left, a hand rebuilt) touches no freed object, and the guard
## that says so is pure. Stands in for the windowed repro (tools/dev/crash1_stress.tscn plays rounds of bakes + hand-card fx).

const CARD := "FORTIFY"


func test_bake_alive_is_false_for_freed_or_orphan_parts() -> void:
	var host := Control.new()
	add_child(host)
	var sv := SubViewport.new()
	host.add_child(sv)
	var view := FwCardView.new()
	sv.add_child(view)
	assert_true(FwCardView._bake_alive(host, sv, view))
	view.free()
	assert_false(FwCardView._bake_alive(host, sv, view), "a freed view")
	host.free()
	assert_false(FwCardView._bake_alive(host, sv, view), "a freed host takes the viewport with it")
	var orphan := Control.new()
	var orphan_sv := SubViewport.new()
	var orphan_view := FwCardView.new()
	assert_false(FwCardView._bake_alive(orphan, orphan_sv, orphan_view), "not in the tree")
	orphan.free()
	orphan_sv.free()
	orphan_view.free()


var _result: Variant = "pending"


func _bake(host: Node) -> void:
	_result = await FwCardView.baked_texture(host, CARD)


func test_host_freed_mid_bake_returns_null_without_errors() -> void:
	var host := Control.new()
	add_child(host)
	_bake(host)
	host.free()   # freed during the bake's first await
	await wait_process_frames(8)
	assert_null(_result, "the abandoned bake ended with nothing")
