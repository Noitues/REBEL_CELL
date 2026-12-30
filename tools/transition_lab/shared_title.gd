extends SharedLabScreen
## Lab: the title's stand-in: the skyline, a menu, the photo on its card.

const LINES: Array[String] = ["REBEL_CELL", "1. BREACH", "2. SIMULATE", "3. OVERTHROW"]
var _menu := VBoxContainer.new()


func _ready() -> void:
	photo.position = Vector2(1090, 520)
	photo.rotation_degrees = 5.0
	await super()
	for i in LINES.size():
		var l := Label.new()
		l.text = LINES[i]
		l.add_theme_font_override(&"font", Palette.display())
		l.add_theme_font_size_override(&"font_size", 84 if i == 0 else 44)
		l.add_theme_color_override(&"font_color", Palette.CELL_PINK if i < 2 else Palette.PAPER)
		_menu.add_child(l)
	_menu.position = Vector2(60, 40)
	add_child(_menu)
	_menu.visible = not Fx.transitioning()


func rest() -> CityPose:
	return SKYLINE


func edge_open(id: StringName) -> void:
	super(id)
	show_pose(SKYLINE_LOW)
	go(SKYLINE, Motion.seconds(&"edge_in"), &"land")


func edge_done(id: StringName) -> void:
	super(id)
	_menu.visible = true


## BREACH: down to the city.
func leave() -> void:
	var plan := EdgePlan.new(&"lab_down", cover, carried())
	plan.without = [_menu, photo] as Array[CanvasItem]
	plan.sheet = _sheet
	plan.says = tr("campaign 1")  # TR
	plan.carry[1].lands_turned(-4.0)
	if cover != EdgePlan.Cover.STILL:
		_menu.visible = false
	photo.visible = false
	mark.modulate.a = 0.0
	go(SKYLINE_LOW, Motion.seconds(&"edge_out"), &"fall")
	RunManager.change_scene(CITY, plan)


func _sheet() -> Control:
	var paper := ColorRect.new()
	paper.color = Palette.PAPER
	var head := Label.new()
	head.text = "RUN REPORT"
	head.position = Vector2(80, 50)
	head.add_theme_font_override(&"font", Palette.display())
	head.add_theme_font_size_override(&"font_size", 72)
	head.add_theme_color_override(&"font_color", Palette.INK)
	paper.add_child(head)
	return paper
