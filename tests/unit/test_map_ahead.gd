extends GutTest
## MapAhead: nobody waits for the old city's model; it is made once the player stands in the city, or at once when NETWORK is asked for.

const SEED := 515151

var _game: BGame
var _map: MapAhead


func before_each() -> void:
	_game = BGame.new()
	_map = _game.map_ahead


func after_each() -> void:
	_game.loader.free()  # never in the tree: nobody frees them with it
	_map.free()
	_game.free()


func test_it_does_not_begin_while_the_player_is_not_in_the_city() -> void:
	_map.ask(SEED)
	for i in 10:
		_map._process(1.0)
	assert_true(_map.is_waiting())
	assert_false(CityView3D.model_job_running(CityView3D.CONFIG, SEED))


func test_no_city_nothing_to_wait_for() -> void:
	_map.ask(0, true)
	assert_false(_map.is_waiting())


func test_asked_for_now_it_is_made_and_furnished() -> void:
	_map.ask(SEED, true)
	assert_true(CityView3D.model_job_running(CityView3D.CONFIG, SEED))
	CityView3D.join_model(CityView3D.CONFIG, SEED)
	_map._process(0.0)
	assert_false(_map.is_waiting())
	assert_not_null(CityModel.shared_if_built(CityView3D.CONFIG, SEED))
