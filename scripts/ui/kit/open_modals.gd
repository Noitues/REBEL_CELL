class_name OpenModals
extends RefCounted
## The modals that are open. `PageTransition` opens and closes them.

const GROUP := &"rc_modal"
const META_CLOSING := &"modal_closing"


## The open modals in `node`'s tree (in tree order; a closing one is not open).
static func of(node: Node) -> Array[Control]:
	var out: Array[Control] = []
	if node == null or not node.is_inside_tree():
		return out
	for n in node.get_tree().get_nodes_in_group(GROUP):
		if n is Control and is_instance_valid(n) and n.is_inside_tree() and not n.is_queued_for_deletion() \
				and not bool(n.get_meta(META_CLOSING, false)):
			out.append(n as Control)
	return out
