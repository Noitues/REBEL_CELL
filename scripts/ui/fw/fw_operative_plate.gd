class_name FwOperativePlate
extends Control
## FWB47: the OPERATIVE panel's torn-paper plate (art-pass a5803569 ui.svg): cream rim, dark field, soft shadow. Its texts are the fight view's labels
## and its heart / free-loss shields are drawn by FwFightOverlay, all at the plate's own frame coordinates. A painter only.


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var look: Dictionary = FwFightUi.operative_look()
	if look.is_empty():
		return
	draw_texture_rect(look["shadow"] as Texture2D, look["shadow_rect"] as Rect2, false)   ## FWB48: the kit's gaussian shadow
	draw_texture(look["body"] as Texture2D, look["off"] as Vector2)
