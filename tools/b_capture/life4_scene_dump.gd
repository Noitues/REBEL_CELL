extends SceneTree
## LIFE4 helper: lists the title life scene's groups and their multimesh instance counts (headless).


func _init() -> void:
	var ps: PackedScene = load("res://assets/title/title_life.scn")
	var root := ps.instantiate()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mm := n as MultiMeshInstance3D
		var cnt := mm.multimesh.instance_count if mm != null else -1
		var vis := (n as Node3D).visible if n is Node3D else true
		print("LIFE4N %s %s vis=%s n=%d" % [n.name, n.get_class(), str(vis), cnt])
	quit(0)
