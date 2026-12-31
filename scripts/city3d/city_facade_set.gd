class_name CityFacadeSet
extends Resource
## G1: the lit hero facades and the wordless signs of the tide plates, as world-space wall rects for one city seed (content/look/city_facades.tres, baked by
## tools/look_parity/bake_facades.py from the plates facade picks). A wall: "kind" 0 faces +Z (u along world x), 1 faces +X (u along world z); "plane" the fixed
## coordinate; "u0".."u1" along the wall and "v0".."v1" world height (BU). A sign adds its rect ("uc", "vc", "sw", "sh"), "typ" (pictogram 0..3), "idx", "color" and
## "hero" (the whole facade breathes warm). Read-only at runtime.

## The city seed (CityPlan.current_seed()) the rects were picked in: campaign seed 7 gives 5046707608688524560.
@export var seed: int = 7
@export var heroes: Array[Dictionary] = []
@export var signs: Array[Dictionary] = []
