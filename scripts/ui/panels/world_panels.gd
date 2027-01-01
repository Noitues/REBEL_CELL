class_name WorldPanels
extends RefCounted
## PAUSE, HQ and CREW over every place of the game but the title (docs/storyboards/transitions/PW_one_mount.md): the one owner of the one
## PanelLayer. A place says one line when it takes the screen; the last that said it counts, and when it leaves the tree the one before it counts
## again. Where nobody said anything there are neither tabs nor keys: the title and its flight say nothing.

## Where a node keeps what it said: it goes with the node, so nothing of a scene that is gone is left here.
const KEY := &"panel_place"

## The ids of the nodes that said it, the last one last.
static var _nodes: Array[int] = []
static var _layer: PanelLayer


## `node` has the screen from now on and is a `mode` (PanelLayer.MODES); said again it only changes that. `hold`: see PanelPlace.
## `arriving`: asked in the `_ready` of a whole scene, when the viewport takes no child yet; the layer hangs itself up right after.
static func here(node: Node, mode: StringName, hold: Callable = Callable(), arriving: bool = false) -> PanelPlace:
	var p := _of(node.get_instance_id())
	if p == null:
		p = PanelPlace.new()
		p.node = node
		node.set_meta(KEY, p)
		node.tree_entered.connect(_changed)
		node.tree_exited.connect(_changed)
	_nodes.erase(node.get_instance_id())
	_nodes.append(node.get_instance_id())
	p.mode = mode
	p.hold = hold
	p.arriving = arriving
	_changed()
	p.arriving = false
	return p


## What the pages say while `node` has the screen, or something that stands on it: `func(mode) -> PanelFacts`.
static func facts(node: Node, read: Callable) -> void:
	var p := _of(node.get_instance_id())
	if p != null:
		p.facts = read


## `node` stays in the tree and has the screen no more: a flight is over.
static func left(node: Node) -> void:
	if _of(node.get_instance_id()) == null:
		return
	_nodes.erase(node.get_instance_id())
	node.remove_meta(KEY)
	node.tree_entered.disconnect(_changed)
	node.tree_exited.disconnect(_changed)
	_changed()


## The place that has the screen; null: none.
static func place() -> PanelPlace:
	var up := _standing()
	return null if up.is_empty() else up[0]


## The one layer, made when it is first asked for.
static func layer() -> PanelLayer:
	if not is_instance_valid(_layer) or _layer.is_queued_for_deletion():
		_layer = PanelLayer.new()
	return _layer


## What the pages say in `mode` now.
static func read(mode: StringName) -> PanelFacts:
	var how := first_of(&"facts")
	return how.call(mode) if how.is_valid() else PanelFacts.new()


## The campaign the pages are read from (null: none, the pages show PanelFacts).
static func session() -> BCampaignSession:
	var how := first_of(&"session")
	return how.call() if how.is_valid() else null


## `what` (a Callable of PanelPlace) of the place that has the screen, or of the next one below that has one.
static func first_of(what: StringName) -> Callable:
	for p in _standing():
		var how: Callable = p.get(what)
		if how.is_valid():
			return how
	return Callable()


## The places in the tree, the one that has the screen first.
static func _standing() -> Array[PanelPlace]:
	var out: Array[PanelPlace] = []
	for id in _nodes:
		var p := _of(id)
		if p != null and p.stands():
			out.push_front(p)
	return out


static func _of(id: int) -> PanelPlace:
	var node := instance_from_id(id) as Node
	return node.get_meta(KEY) as PanelPlace if node != null and node.has_meta(KEY) else null


static func _changed() -> void:
	_nodes = _nodes.filter(is_instance_id_valid)
	var now := place()
	if now != null or is_instance_valid(_layer):
		layer().place_is(now)  # also the one that is made for it
	if now != null:
		_seat(now)


## The layer hangs beside everything in the viewport the place is drawn in: at once, or when that has let its children in.
static func _seat(p: PanelPlace) -> void:
	var view := p.node.get_viewport()
	if layer().get_parent() == view:
		_layer.stay_last()
		return
	var top := p.node
	while top.get_parent() != view:
		top = top.get_parent()
	if not p.arriving and top.is_node_ready() and _layer.get_parent() == null:
		_hang(view)
		if _layer.get_parent() == view:
			return  # else a scene round the place is still in its _ready
	_seat_later.call_deferred()


static func _seat_later() -> void:
	var p := place()
	if p != null and layer().get_parent() != p.node.get_viewport():
		_hang(p.node.get_viewport())


static func _hang(view: Viewport) -> void:
	if layer().get_parent() != null:
		_layer.get_parent().remove_child(_layer)
	view.add_child(_layer)
