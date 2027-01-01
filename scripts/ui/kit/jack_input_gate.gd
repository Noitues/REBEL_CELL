class_name JackInputGate
extends Node
## ANIM-R2 R3: the jack's input blocker. `_input` reaches the nodes of the tree in reverse
## tree order, so the Fx autoload (an early child of the root) saw a press only after the
## scene's own `_input` handlers had acted on it: a Space then Enter under the opaque cover
## could carry and drop an operative nobody saw. While a jack runs Fx keeps this node the
## LAST child of the root (the new scene is added after it, so it moves back behind it at
## once), so it sees every event first and stops each one but pointer motion (hover only)
## before any scene handler, GUI control or shortcut gets it. View only.

## Stops events while true (Fx sets it with the jack).
var blocking: bool = false
## Events stopped so far (tests read it).
var stopped: int = 0
## ART-7 3B: called for a press while blocking (the link jack's one-press skip, STYLE 5.1);
## the press itself still reaches no screen.
var on_press: Callable = Callable()
## Called with each stopped event (an edge's cover: `EdgeLayer.keep`).
var keep: Callable = Callable()
## Asked before every screen while not blocking (an edge that opens: `EdgeLayer.take`): true = the event is used up.
## Keeps the panel a key asks for until the gate is open (`PanelLayer.remember`, which says so itself once there are panels).
static var panels := Callable()
var first: Callable = Callable()


func _init() -> void:
	name = "JackInputGate"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _enter_tree() -> void:
	var root := get_tree().root
	if not root.child_entered_tree.is_connected(_on_root_child):
		root.child_entered_tree.connect(_on_root_child)


func _exit_tree() -> void:
	var root := get_tree().root
	if root.child_entered_tree.is_connected(_on_root_child):
		root.child_entered_tree.disconnect(_on_root_child)


## A node joined the root (the arriving scene): stay behind it, so this gate stays first
## in the input order.
func _on_root_child(node: Node) -> void:
	if node != self:
		stay_last.call_deferred()


## Moves this gate to the end of the root's children (first to receive `_input`).
func stay_last() -> void:
	if not is_inside_tree():
		return
	var root := get_parent()
	if root != null and get_index() != root.get_child_count() - 1:
		root.move_child(self, -1)


func _input(event: InputEvent) -> void:
	if blocking and not (event is InputEventMouseMotion):
		stopped += 1
		# A panel's key never skips a jack: it opens when the arriving screen can be seen. An edge keeps it itself (`keep`): it ends first.
		if not keep.is_valid() and panels.is_valid() and bool(panels.call(event)):
			get_viewport().set_input_as_handled()
			return
		if on_press.is_valid() and event.is_pressed() and not event.is_echo():
			on_press.call()
		if keep.is_valid():
			keep.call(event)
		get_viewport().set_input_as_handled()
	elif first.is_valid() and bool(first.call(event)):
		get_viewport().set_input_as_handled()
