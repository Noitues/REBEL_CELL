class_name UpgradeTag
extends RefCounted
## PTK2 UP1: an upgraded program sticker carries a small yellow "UPGRADE" tag (black text) stuck askew on the top right of its name,
## instead of a "+" after the name. View only; sizes, colour, angle and offsets are DefaceLook's (upgrade_tag_*).


## Draws the tag for a sticker whose name is `name_w` px wide at `npx`, its baseline-left at `base` (the sticker's own frame), on
## `ci` whose current transform is `frame` (the sticker's place and tilt). `ci`'s transform is `frame` again afterward.
static func draw(ci: CanvasItem, frame: Transform2D, base: Vector2, name_w: float, npx: int, look: DefaceLook) -> void:
	var font: Font = Palette.display()
	var word: String = TranslationServer.translate("UPGRADE")
	var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.upgrade_tag_px).x
	var size := Vector2(tw + look.upgrade_tag_pad.x * 2.0, float(look.upgrade_tag_px) + look.upgrade_tag_pad.y * 2.0)
	# the tag's left end sits on the name's middle and it runs down to the right over the last letters; `upgrade_tag_off` nudges it
	var centre := Vector2(base.x + name_w * look.upgrade_tag_from + size.x * 0.5, base.y - float(npx) * 0.7) + look.upgrade_tag_off
	ci.draw_set_transform_matrix(frame * Transform2D(deg_to_rad(look.upgrade_tag_deg), centre))
	var box := Rect2(-size * 0.5, size)
	ci.draw_rect(box.grow(look.keyline_px), look.keyline)
	ci.draw_rect(box, look.upgrade_tag_color)
	ci.draw_string(font, Vector2(-tw * 0.5, float(look.upgrade_tag_px) * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.upgrade_tag_px, look.keyline)
	ci.draw_set_transform_matrix(frame)
