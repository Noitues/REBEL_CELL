class_name PersonFace
extends RefCounted
## The one face of a person of ours. Whoever shows one of the crew asks here, with their class and their name as they stand, and gets the same head, mask
## and hair everywhere: in colour (`bust`: the notebook's pages) or as the photo on beige paper (`photo`: the city, the raid, their files). View only.

## Class -> its set of faces (`PortraitBust`).
const SETS: Dictionary = {"GUNNER": &"breaker", "SAPPER": &"wrecker", "HACKER": &"ghost", "FIXER": &"rigger"}


## The set of `cls`, which is a class (HACKER) or already its set (ghost).
static func set_of(cls: StringName) -> StringName:
	return SETS.get(String(cls).to_upper(), cls)


## Which face of its set the person called `named` has.
static func variant(cls: StringName, named: String) -> int:
	return PortraitBust.variant_for(set_of(cls), StringName(named))


## The face in colour, on nothing. Null: a class without faces.
static func bust(cls: StringName, named: String) -> AtlasTexture:
	return PortraitBust.texture(set_of(cls), variant(cls, named), PortraitBust.Frame.IDLE) as AtlasTexture


## The same face as a photo on beige paper. Null: a class without faces.
static func photo(cls: StringName, named: String) -> AtlasTexture:
	return PortraitBust.print_texture(set_of(cls), variant(cls, named)) as AtlasTexture
