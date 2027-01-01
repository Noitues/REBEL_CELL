class_name MapAhead
extends Node
## The old city's model, which only NETWORK (`BMapView`) stands on: nobody who goes on with a campaign waits for it. It is made on the threads the game
## leaves free, once the player has stood in the city for a moment, so NETWORK mostly finds it; asked for sooner, the map takes the job over as it is.

## Seconds the city's page is on show, with no flight under way, before the model begins.
const CALM_S := 3.0

var game: BGame
var _seed := 0
var _calm := 0.0


func _init(p_game: BGame) -> void:
	game = p_game
	name = "MapAhead"


func _ready() -> void:
	set_process(_seed != 0)


## The campaign on show has the city `city_seed` (0: none). `now`: the map is shown at once.
func ask(city_seed: int, now: bool = false) -> void:
	_seed = city_seed
	_calm = CALM_S if now else 0.0
	set_process(city_seed != 0)
	if now and city_seed != 0:
		_process(0.0)


## True while the model is waited for.
func is_waiting() -> bool:
	return is_processing()


func _process(delta: float) -> void:
	if game.gs == null and game.view is BTitleView:
		ask(0)  # back at the title
		return
	if CityView3D.model_job_running(CityView3D.CONFIG, _seed):
		CityView3D.advance_model_job(CityView3D.CONFIG, _seed)
	elif CityModel.shared_if_built(CityView3D.CONFIG, _seed) == null:
		_calm = _calm + delta if game.view is BCityPage and RunBridge.under_way() == null or _calm >= CALM_S else 0.0
		if _calm >= CALM_S:
			CityView3D.prefetch_model(CityView3D.CONFIG, _seed, false)
	if CityModel.shared_if_built(CityView3D.CONFIG, _seed) != null:
		furnish(_seed)
		set_process(false)


## Once city seed `cs`'s model is built: its facade specs, road features, model products and every chunk's ground, parks and lanes start on workers.
static func furnish(cs: int) -> void:
	var m := CityModel.shared_if_built(CityView3D.CONFIG, cs)
	if m == null:
		return
	CityView3D.prefetch_facade(CityView3D.CONFIG, m)
	CityA2Features.prefetch(CityView3D.CONFIG, CityPlan.for_seed(cs))
	CityView3D.prefetch_products(CityView3D.CONFIG, m)
	CityChunkGeometry.start(CityView3D.CONFIG, m)
