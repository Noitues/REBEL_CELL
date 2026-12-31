class_name PanelBookPage
extends PanelPage
## A notebook of the campaign as one of the panels always within reach. What it shows is the campaign's own (WorldPanels.session); a move goes to
## the place that has the screen (PanelPlace.act), and the page is read again after it.

## Where it opens (PanelLayer.open).
var start: Variant = null
var gs: BCampaignSession


func fill(_mode: StringName, _facts: PanelFacts) -> void:
	gs = WorldPanels.session()
	gs.archive.sweep(gs)
	lay()


## Builds the notebook into `first`.
func lay() -> void:
	pass


## The paper on the screen: what is beside it closes the panel.
func paper() -> Rect2:
	return Rect2()


func holds(at: Vector2) -> bool:
	return paper().has_point(at) or _under(at) != null


func found(at: Vector2) -> PackedStringArray:
	var under := _under(at)
	return ArchiveLookup.find(under) if under != null else PackedStringArray()


## The page's own control under the pointer that takes presses, null for none.
func _under(_at: Vector2) -> Control:
	var c := get_viewport().gui_get_hovered_control()
	return c if c != null and is_ancestor_of(c) and c.get_global_rect().size != size else null
