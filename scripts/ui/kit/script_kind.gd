class_name ScriptKind
extends RefCounted
## What a node is, asked by the name of its class. For what the program reads at its start (Fx, Settings, RunManager, the World): a class named in
## code is read together with all it names itself, and that was the whole game before the title's first picture (docs/TECH_SPEC.md, "The start").


## True when `o` has script class `kind`, or one that extends it.
static func is_a(o: Object, kind: StringName) -> bool:
	var s: Script = o.get_script() if o != null else null
	while s != null:
		if s.get_global_name() == kind:
			return true
		s = s.get_base_script()
	return false


## True when `o` is any of `kinds`.
static func is_any(o: Object, kinds: Array[StringName]) -> bool:
	for kind in kinds:
		if is_a(o, kind):
			return true
	return false
