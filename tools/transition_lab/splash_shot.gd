class_name SplashShot
extends Control
## Makes the picture the engine shows while it reads the game's scripts (assets/title/boot_splash.png): the city exactly as the title opens it, without
## the title's words. Take it again whenever the city's look, the title's stand or its light changes; else the start jumps from one city to another.
## Command, then the import:
##   python tools/run_windowed.py --allow-main-checkout --log splash.log -- --resolution 1920x1080 res://tools/transition_lab/splash_shot.tscn

const TO := "res://assets/title/boot_splash.png"
const SIZE := Vector2i(1920, 1080)
## Pictures before it is taken: everything has arrived.
const WAIT := 6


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
	var why := picture.save_png(TO)
	print("SPLASH %s %s" % [picture.get_size(), error_string(why)])
	get_tree().quit()
