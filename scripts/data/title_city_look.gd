class_name TitleCityLook
extends Resource
## Where the title's camera stands in the city, and how the campaign's own light comes in on the way up. Every stand looks at the Genome Core.

const CONFIG_PATH := "res://content/config/title_city_look.tres"

@export_group("City")
## The city, whose ground each spot is, and the places on it. Without these files the title keeps its old backdrop.
@export_file("*.json") var city: String = ""
@export_file("*.png") var districts: String = ""
@export_file("*.json") var places: String = ""

@export_group("Start")
## The program shows the city first and reads the game on a thread (`GameStart`); off: it reads the game first, the city comes with the title's words.
## Off until `tools/start_minute.py` has run on a real card: the words may not come more than half a second later.
@export var city_first: bool = false

@export_group("Stands")
@export var lens: float = 50.0
## What every stand looks at: metres east, up, south.
@export var core: Vector3 = Vector3(-3141, 420, -950)
## Our house under the Core; over our roofs; before the Core. The eye in metres, and where on the screen (0 to 1) the Core is.
@export var title_eye: Vector3 = Vector3(1050, 190, -109)
@export var title_on: Vector2 = Vector2(0.66, 0.35)
@export var over_eye: Vector3 = Vector3(-100, 270, -420)
@export var over_on: Vector2 = Vector2(0.66, 0.46)
@export var core_eye: Vector3 = Vector3(-500, 330, -385)
@export var core_on: Vector2 = Vector2(0.73, 0.53)

@export_group("Flights")
## Seconds: to the roofs, back from the Core, up to the slant, back from it.
@export var to_over: float = 1.1
@export var from_core: float = 1.4
@export var to_rest: float = 2.4
@export var from_rest: float = 1.6
## Up over the whole city, where the file of a campaign that is over comes down.
@export var to_far: float = 2.2
## The page opens so long before the camera lands.
@export var page_before: float = 0.9

@export_group("The campaign's light")
## The pitch (degrees) at which the first far lights go out, and the share of the climb by which only our ground is lit.
@export var out_from: float = 5.0
@export_range(0.0, 1.0) var out_by: float = 0.97
## Under 1 the dark comes on slower where it is near to us: that is where one looks.
@export var out_slow: float = 0.55

@export_group("Quit")
## Seconds from the press to the dark (`EdgeLook.quit_most` closes the window whatever happens), the share of them after which the Core is out.
@export var quit_seconds: float = 0.45
@export_range(0.0, 1.0) var quit_core: float = 0.3

@export_group("Into a run")
## High over the run's street: metres across the picture, and degrees down. Seconds: the fall to there, the landing before the rooms; the way back up and home.
@export var run_wide: float = 700.0
@export var run_pitch: float = 34.0
@export var run_fall: float = 1.2
@export var run_land: float = 1.4
@export var run_up: float = 1.1
@export var run_home: float = 1.3
## The runner's photo: how high it stands in the middle (share of the screen), and the seconds it takes there, and from there to its place.
@export_range(0.0, 1.0) var photo_high: float = 0.23
@export var photo_in: float = 0.45
@export var photo_out: float = 0.4

@export_group("After a campaign")
## Seconds [from, to] of the way from the last picture of a campaign to the title. Lost: the folder shuts, CASE CLOSED hits it, they take it away; won: our sheets go down.
## The camera flies; lost: our last light goes out.
@export var file_shuts := Vector2(0.0, 0.35)
## The stamp on the shut cover: where (shares of the cover), and from how much bigger it comes down.
@export var stamp_on := Vector2(0.5, 0.45)
@export var stamp_from: float = 1.9
@export var stamp_hits := Vector2(0.34, 0.44)
@export var file_goes := Vector2(0.55, 0.95)
@export var sheets_go := Vector2(0.15, 0.6)
@export var end_flies := Vector2(0.7, 1.9)
@export var last_light := Vector2(2.0, 2.45)


## What is wrong with these numbers, by name (empty when all is well).
func validate() -> Array[String]:
	var out: Array[String] = []
	for key in ["lens", "to_over", "from_core", "to_rest", "from_rest", "to_far", "page_before", "out_from", "out_by", "out_slow", "quit_seconds", "quit_core", "run_wide", "run_pitch", "run_fall", "run_land", "run_up", "run_home", "photo_high", "photo_in", "photo_out"]:
		if float(get(key)) <= 0.0:
			out.append("title_city_look.%s: more than 0" % key)
	for key in ["title_eye", "over_eye", "core_eye"]:
		if (get(key) as Vector3).distance_to(core) < 100.0:
			out.append("title_city_look.%s: too near the Core" % key)
	for key in ["file_shuts", "stamp_hits", "file_goes", "sheets_go", "end_flies", "last_light"]:
		if (get(key) as Vector2).x < 0.0 or (get(key) as Vector2).y <= (get(key) as Vector2).x:
			out.append("title_city_look.%s: it ends after it begins" % key)
	return out
