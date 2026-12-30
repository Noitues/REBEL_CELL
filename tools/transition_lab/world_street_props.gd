class_name WorldStreetProps
extends StreetR2Props
## Lab (group "world"): the street kit's pieces, each set back from the straight street of the rules to its house's true place (`place`).

var place := Transform3D.IDENTITY


func add(file: String, t: Transform3D, tint: Color) -> void:
	super(file, place * t, tint)
