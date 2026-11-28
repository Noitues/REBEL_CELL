class_name FxESeams
extends RefCounted
## FX3-E seam (ART-FX1): the one swappable call per batch E family for the views. A view asks here and gets a player or
## null (null = motion off / glass / refused: the view shows its end state or keeps its own entrance). Views never
## reach into the family classes, so a later look swaps behind these three statics.


## panel_drop: `target` arrives as event `ev` (toast_note, menu_toggle, map_door, ...). `surface` is &"paper", &"kraft" or
## &"glass" (glass keeps glass_panel_enter: null).
static func drop(host: Control, target: Control, ev: StringName, surface: StringName = &"paper", seed: int = 0) -> FxPanelDrop:
	return FxPanelDrop.play(host, {"target": target, "seed": seed, "surface": surface}, ev)


## notebook_open: the book opens (or, `close`, closes) as event `ev` (roster, slap_stack, archive_door, page_turn,
## archive_tab, sheet_back). `park` / `spread` are host rects; the stills are the cover, the left and right pages.
static func book(host: Control, ev: StringName, cover: Texture2D, page_l: Texture2D, page_r: Texture2D, park: Rect2, spread: Rect2,
		close: bool = false, seed: int = 0) -> FxNotebookOpen:
	return FxNotebookOpen.play(host, {"cover": cover, "page_l": page_l, "page_r": page_r, "park": park, "spread": spread,
		"close": close, "seed": seed}, ev)


## moment_outcome: the screen's Moment (combat_loss, raid_held, raid_lost, level_up, campaign_end), once per screen. `color`
## null: the event's owner colour; a corp's colour wins when given. `shake` is the node the screen shake moves.
static func moment(host: Control, ev: StringName, word: String, shake: CanvasItem = null, color: Variant = null, seed: int = 0) -> FxMomentOutcome:
	var c: Dictionary = {"word": word, "shake": shake, "seed": seed}
	if color is Color:
		c["color"] = color
	return FxMomentOutcome.play(host, c, ev)
