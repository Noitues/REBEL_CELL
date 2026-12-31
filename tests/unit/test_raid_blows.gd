extends GutTest
## Raid board: what a blow leaves on a machine (RaidBoardBlows).

const LOOK := RaidBoardView.LOOK

var _blows: RaidBoardBlows
var _model: Node3D
var _mat: ShaderMaterial


func before_each() -> void:
	_blows = RaidBoardBlows.new(LOOK)
	_model = Node3D.new()
	add_child_autofree(_model)
	_model.global_transform = Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 2.6), Vector3(4.0, 0.0, -3.0))
	_mat = RaidBoardParts.skin(2.6, 3, true)


func test_a_dent_goes_with_the_machine() -> void:
	var at := _model.global_transform * Vector3(0.1, 0.5, 0.3)
	_blows.strike(7, _model, at, Vector3.RIGHT, 1.0)
	_blows.paint(7, _model, _mat)
	var was: Vector4 = (_mat.get_shader_parameter(&"dents") as PackedVector4Array)[0]
	assert_almost_eq(Vector3(was.x, was.y, was.z).distance_to(at), 0.0, 0.001)
	assert_gt(was.w, 0.0)
	_model.global_transform = Transform3D(Basis(Vector3.BACK, 1.2).scaled(Vector3.ONE * 2.6), Vector3(9.0, 1.0, 2.0))
	_blows.paint(7, _model, _mat)
	var now: Vector4 = (_mat.get_shader_parameter(&"dents") as PackedVector4Array)[0]
	assert_almost_eq(Vector3(now.x, now.y, now.z).distance_to(_model.global_transform * Vector3(0.1, 0.5, 0.3)), 0.0, 0.001, "it stays on the same place of its hull")
	assert_eq(_mat.next_pass.get_shader_parameter(&"dents"), _mat.get_shader_parameter(&"dents"), "its ink goes with it")
	_blows.clear()
	_blows.paint(7, _model, _mat)
	assert_eq((_mat.get_shader_parameter(&"dents") as PackedVector4Array)[0].w, 0.0, "gone with the camera")


func test_the_body_gives_way_as_the_blow_goes_and_leans_that_way() -> void:
	var way := Vector3(0.6, 0.0, 0.8)
	_blows.strike(7, _model, Vector3.ONE, way, 1.0)
	assert_eq(_blows.given(7), Vector2.ZERO)
	_blows.advance(5.0)
	assert_almost_eq(_blows.given(7).normalized().dot(Vector2(0.6, 0.8)), 1.0, 0.001)
	assert_almost_eq(_blows.given(7).length(), LOOK.number(&"BLOW_BACK") * LOOK.body_high * LOOK.low_bulk, 0.01)
	assert_gt((_blows.leans(7) * Vector3.UP).dot(way), 0.05, "its top goes with the blow")
	assert_eq(_blows.given(8), Vector2.ZERO)
	_blows.strike(9, _model, Vector3.ONE, way, 1.0, false)
	_blows.advance(5.0)
	assert_eq(_blows.given(9), Vector2.ZERO)
	assert_true(_blows.struck(9))


func test_no_more_dents_than_the_shader_knows_and_no_more_than_three_plates_a_blow() -> void:
	for i in 6:
		_blows.strike(7, _model, Vector3.ONE * i, Vector3.RIGHT, 1.0)
	_blows.paint(7, _model, _mat)
	assert_eq((_mat.get_shader_parameter(&"dents") as PackedVector4Array).size(), RaidBoardBlows.DENTS)
	assert_lte(LOOK.number(&"BLOW_PLATES"), 3.0, "it must not look destroyed")


func test_reduced_effects_leave_no_mark() -> void:
	var was := Settings.reduce_effects
	Settings.reduce_effects = true
	_blows.strike(7, _model, Vector3.ONE, Vector3.RIGHT, 1.0)
	Settings.reduce_effects = was
	assert_false(_blows.struck(7))
