class_name RaidBBlock
extends RefCounted
## One block of the city: what its streets enclose. Made with the city and never changed.

var id: int = 0
## Its middle, and its size in square metres.
var x: float = 0.0
var y: float = 0.0
var size: float = 0.0
## Its corners and its streets, going round it.
var corners: PackedInt32Array = []
var streets: PackedInt32Array = []
## The blocks across a street, by number.
var next: PackedInt32Array = []
