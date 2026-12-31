class_name JobLook
extends Resource
## What the two pictures of somebody's jobs look like (JobPrint): the prints, their signs, the inks, and what happens on the wheel for every
## family of fight cards.

const PATH := "res://content/config/job_look.tres"

@export_group("Print")
@export var paper: Color = Palette.PAPER
@export var night: Color = Palette.DESK_DARK
@export var rim := 5.0
@export var sign_px := 17
@export var sign_least := 15
@export var fight_sign: Color = Palette.CELL_PINK
@export var raid_sign: Color = Palette.HEAT_FLAGGED
@export var sign_ink: Color = Palette.VINYL_INK
@export_group("The wheel")
## Our wedges, by turns; the corporation's, its rim, and the ink of what happens.
@export var ours: Array[Color] = [Palette.CELL_PINK, Palette.NET_CYAN]
@export var theirs: Color = Palette.DISABLED
@export var theirs_rim: Color = Palette.NET_CYAN
@export var act: Color = Palette.PAPER
@export var hit: Color = Palette.HEAT_FLAGGED
## Family of cards -> what is drawn, in this order: "from>to" an arrow between wedges (0 and 1 are ours, 2 to 4 theirs), "mark@wedge" a mark.
@export var fight: Dictionary[String, PackedStringArray] = {}
## A small print has no wheel, one strong shape on pale paper stands for the family: the mark, how large (a share of the height).
@export var small := 90.0
@export var strong: Dictionary[String, String] = {}
@export_range(0.0, 1.0) var strong_size := 0.3
@export var strong_paper: Color = Palette.PAPER
@export_group("The street")
@export var road: Color = Palette.TERMINAL_EDGE
@export var foam_pale: Color = Palette.PAPER
@export var truck: Color = Palette.PAPER
## The light that stops them.
@export var stop: Color = Palette.SIGN_RED
@export var truck_glass: Color = Palette.NET_CYAN


static func shared() -> JobLook:
	return load(PATH) as JobLook
