class_name SplashShot
extends Control
## Makes the picture the engine shows while it reads the game's scripts (assets/title/boot_splash.png): the city exactly as the title opens it, without
## the title's words. Take it again whenever the city's look, the title's stand or its light changes; else the start jumps from one city to another.
## Command, then the import:
##   python tools/run_windowed.py --allow-main-checkout --log splash.log -- --resolution 1920x1080 res://tools/transition_lab/splash_shot.tscn
## With `-- --check` at the end it writes nothing: it says whether the picture there is still the city's ("SPLASH fits", or "SPLASH IS OLD" and exit code
## 1). It compares pictures, not files: a change nobody can see is none.

const TO := "res://assets/title/boot_splash.png"
const SIZE := Vector2i(1920, 1080)
## Pictures before it is taken: everything has arrived.
const WAIT := 6
## Compared at this size, so that a car or a cloud that has moved on counts little; the most the colours may differ on average, 0 to 255.
const SMALL := Vector2i(96, 54)
const MOST := 2.0


func _ready() -> void:
	get_window().size = SIZE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	var city := TitleCity.new()
	city.open(self)
	for i in WAIT:
		await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	if "--check" in OS.get_cmdline_user_args():
		var off := difference(picture, Image.load_from_file(ProjectSettings.globalize_path(TO)))
		print("SPLASH %s: %.2f of 255 apart, %.1f are allowed" % ["fits" if off <= MOST else "IS OLD", off, MOST])
		get_tree().quit(0 if off <= MOST else 1)
		return
	var why := picture.save_png(TO)
	print("SPLASH %s %s" % [picture.get_size(), error_string(why)])
	get_tree().quit()


## How far the colours of two pictures are apart on average, 0 to 255.
static func difference(a: Image, b: Image) -> float:
	var all: Array[PackedByteArray] = []
	for one: Image in [a, b]:
		var small := one.duplicate() as Image
		small.convert(Image.FORMAT_RGB8)
		small.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_LANCZOS)
		all.append(small.get_data())
	var sum := 0
	for i in all[0].size():
		sum += absi(all[0][i] - all[1][i])
	return sum / float(all[0].size())
