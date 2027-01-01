class_name BuffCardLook
extends Resource
## Look of a card of the four-wedge fight where a panel shows it (docs/storyboards/plates/fight_wedges_cards_close.jpg): a picture sticker
## with its cost and its time mark. The pictures come from the group "fight"; a card without one stands as a plain sticker with its name.

## Card id -> Texture2D, die-cut, the name in the picture. The only place to change when the pictures are here.
@export var pictures: Dictionary[StringName, Texture2D] = {}
## A card's size on a page at scale 1.
@export var size := Vector2(112, 124)
## The plain sticker: its corner, its white edge, its tilt in degrees from card to card, and the name's size.
@export var corner := 16
@export var edge := 5
@export var tilts := PackedFloat32Array([-3.0, 2.0, -1.0, 3.0, -2.0])
@export var name_px := 24
## The cost, top left in pen, and the time mark, top right.
@export var cost_px := 34
@export var mark_size := Vector2(9, 8)
@export var mark_width := 4.0
