class_name PutAway
extends Node
## Puts away large things a player no longer sees, a few milliseconds in each picture: to free all of a raid at once is a picture that waits. What is put away is
## out of sight and deaf at once. Where nothing is animated it is all gone with the picture, as with `queue_free`.

## In each picture it goes on for so long (ms), and does one piece at least.
const SHARE := 4.0
## Something with no more nodes under it than this is one piece.
const PIECE := 30

static var _now: PutAway = null
var _nodes: Array[Node] = []
var _lists: Array[Array] = []


## `node` goes with all that is under it, and then what stands in `lists`, element by element: nobody else may still read them.
static func of(node: Node, lists: Array[Array] = []) -> void:
	if not Motion.animating() or not node.is_inside_tree():
		node.queue_free()
		return
	if node is CanvasItem:
		(node as CanvasItem).hide()
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if not is_instance_valid(_now):
		_now = PutAway.new()
		_now.name = "PutAway"
		_now.process_mode = Node.PROCESS_MODE_ALWAYS
		node.get_tree().root.add_child(_now)
	_now._nodes.append(node)
	_now._lists.append_array(lists)


func _process(_delta: float) -> void:
	var until := Time.get_ticks_usec() + int(SHARE * 1000.0)
	while _piece():
		if Time.get_ticks_usec() >= until:
			return
	queue_free()
	_now = null


## Frees one piece; false when nothing is left.
func _piece() -> bool:
	while not _nodes.is_empty():
		if is_instance_valid(_nodes[0]):  # it may have gone with something else
			_part_of(_nodes[0]).free()
			return true
		_nodes.pop_front()
	while not _lists.is_empty():
		if not _lists[0].is_empty():
			_lists[0].pop_back()
			return true
		_lists.pop_front()
	return false


## The last thing in `node` that is one piece, or `node` itself.
static func _part_of(node: Node) -> Node:
	while node.get_child_count() > 0 and _count(node, PIECE) > PIECE:
		node = node.get_child(-1)
	return node


## How many nodes are under `node`, counted to a little over `most`.
static func _count(node: Node, most: int) -> int:
	var n := node.get_child_count()
	for c in node.get_children():
		if n > most:
			break
		n += _count(c, most - n)
	return n
