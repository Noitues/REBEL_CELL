class_name TitleCityLook
extends Resource
## Where the title's camera stands in the city, and how the campaign's own light comes in on the way up. Every stand looks at the Genome Core.

const CONFIG_PATH := "res://content/config/title_city_look.tres"

@export_group("City")
## The city, whose ground each spot is, and the places on it. Without these files the title keeps its old backdrop.
@export_file("*.json") var city: String = ""
@export_file("*.png") var districts: String = ""
@export_file("*.json") var places: String = ""

@export_group("Stands")
@export var lens: float = 50.0
## What every stand looks at: metres east, up, south.
@export var core: Vector3 = Vector3(-3141, 420, -950)
## Our house under the Core; over our roofs; before the Core. The eye in metres, and where on the screen (0 to 1) the Core is.
@export var title_eye: Vector3 = Vector3(1050, 190, -109)
@export var title_on: Vector2 = Vector2(0.66, 0.29)
@export var over_eye: Vector3 = Vector3(-100, 270, -420)
@export var over_on: Vector2 = Vector2(0.66, 0.42)
@export var core_eye: Vector3 = Vector3(-1000, 330, -500)
@export var core_on: Vector2 = Vector2(0.73, 0.49)

@export_group("Flights")
## Seconds: to the roofs, back from the Core, up to the slant, back from it.
@export var to_over: float = 1.1
@export var from_core: float = 1.4
@export var to_rest: float = 2.4
@export var from_rest: float = 1.6
## The page opens so long before the camera lands.
@export var page_before: float = 0.9

@export_group("The campaign's light")
## The pitch (degrees) at which the first far lights go out, and the share of the climb by which only our ground is lit.
@export var out_from: float = 5.0
@export_range(0.0, 1.0) var out_by: float = 0.97
## Under 1 the dark comes on slower where it is near to us: that is where one looks.
@export var out_slow: float = 0.55

@export_group("Quit")
## Seconds from the press to the dark (`EdgeLook.quit_most` closes the window whatever happens), the share of them after which the Core is out,
## and where SAVED is said (0 to 1 of the screen): beside our light.
@export var quit_seconds: float = 0.45
@export_range(0.0, 1.0) var quit_core: float = 0.3
@export var quit_says_at: Vector2 = Vector2(0.54, 0.84)


## What is wrong with these numbers, by name (empty when all is well).
func validate() -> Array[String]:
	var out: Array[String] = []
	for key in ["lens", "to_over", "from_core", "to_rest", "from_rest", "page_before", "out_from", "out_by", "out_slow", "quit_seconds", "quit_core"]:
		if float(get(key)) <= 0.0:
			out.append("title_city_look.%s: more than 0" % key)
	for key in ["title_eye", "over_eye", "core_eye"]:
		if (get(key) as Vector3).distance_to(core) < 100.0:
			out.append("title_city_look.%s: too near the Core" % key)
	return out
