class_name HqTableLook
extends Resource
## Look of HQ as a table of notebooks (docs/storyboards/HQ_TABLE.md). Pixels are those of a 1280 x 720 screen, turns are degrees. The four
## books stand in one order everywhere: /root, ROSTER, ARCHIVE, WAR CHEST.

@export_group("Books")
@export var titles := PackedStringArray(["/root", "ROSTER", "ARCHIVE", "WAR CHEST"])
## Where the middle of each closed book lies, how far it is turned and how large it is.
@export var places := PackedVector2Array([Vector2(640, 494), Vector2(362, 431), Vector2(640, 270), Vector2(918, 431)])
@export var turns := PackedFloat32Array([0.0, -37.0, 0.0, 37.0])
@export var sizes := PackedVector2Array([Vector2(310, 432), Vector2(292, 408), Vector2(292, 408), Vector2(292, 408)])
## The order in which they are laid down, the lowest first.
@export var stack := PackedInt32Array([2, 1, 3, 0])

@export_group("Title box")
## One box for all: its size, how far under the cover's top edge it sits, and the size of the letters.
@export var box := Vector2(204, 84)
@export var box_down := 26.0
@export var title_px := 46
## How steeply each title climbs; a climbing title is lettered this much smaller.
@export var climbs := PackedFloat32Array([0.0, 0.0, 0.0, 12.0])
@export_range(0.0, 1.0) var climb_letters := 0.78

@export_group("Wheel on /root")
## The middle of the wheel down the cover, its radius and its hub (shares of the cover's height, width and of the radius).
@export_range(0.0, 1.0) var wheel_down := 0.605
@export_range(0.0, 0.5) var wheel_radius := 0.44
@export_range(0.0, 1.0) var hub := 0.37
@export var hub_px := 21
## The stencil on a wedge: its size and how far out it sits (shares of the radius).
@export_range(0.0, 1.0) var stencil := 0.33
@export_range(0.0, 1.0) var stencil_out := 0.69
## REPAIR: its size, and how far its middle lies from the cover's lower right corner.
@export var repair := Vector2(112, 38)
@export var repair_in := Vector2(62, 27)

@export_group("Desk")
## Ruled 1 December: what is left of the tags' colour and light, how much near-white lies over them, how much darker the corners are.
@export_range(0.0, 1.0) var desk_colour := 0.75
@export_range(0.0, 1.0) var desk_light := 0.8
@export_range(0.0, 1.0) var desk_wash := 0.24
@export_range(0.0, 1.0) var desk_corners := 0.2
## The light on the finished desk: low enough that the four titles are read first.
@export_range(0.0, 1.0) var desk_level := 0.5
## The light on the desk and the other books while one is open.
@export_range(0.0, 1.0) var desk_open := 0.3

@export_group("Strips")
## The label-maker strips with the numbers: where the row starts, the gap, the height, the letters, and how askew each lies.
@export var strips_at := Vector2(18, 12)
@export var strip_gap := 14.0
@export var strip_high := 38.0
@export var strip_px := 24
@export var strip_turns := PackedFloat32Array([-1.0, 0.8, -0.6, 1.0])

@export_group("Picking up")
## How far a book under the pointer lifts, and how much larger it is then.
@export var lift := 10.0
@export var lift_grow := 0.03
## Where a picked book comes to lie upright before it opens.
@export var open_at := Vector2(640, 372)
