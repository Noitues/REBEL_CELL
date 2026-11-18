class_name NetrunStreetInk
extends RefCounted
## Netrun street B4 ("Down the wet street", designer pick A-169): the route-state colours shared by the
## in-world overlay marks (art) and the ROUTE KEY / minimap / hover card (build, SC5a), so the key always
## matches the street. Every colour is a Palette token; no literal colours (the static lint). Draw-only.
##
## The five B4 route states, each paired with a non-colour mark (§5.1 "never colour alone"):
## walked = lime solid stroke, next = orange solid stroke + frame, hovered = pink solid stroke + ring,
## ahead = white dashed stroke, cut off = dim grey + diagonal hatch (its links are not drawn).

## B4 state ids (the overlay's and the key's words; not player text).
const STATE_WALKED := &"walked"
const STATE_NEXT := &"next"
const STATE_HOVERED := &"hovered"
const STATE_AHEAD := &"ahead"
const STATE_CUT := &"cut"
## The ROUTE KEY's order (B4 layout: walked, next, ahead, hovered, cut off).
const KEY_ORDER: Array[StringName] = [STATE_WALKED, STATE_NEXT, STATE_AHEAD, STATE_HOVERED, STATE_CUT]

## Walked route (JACK IN -> YOU): the Cell's lime, solid.
const WALKED := Palette.CELL_ACID
## The next choices: the run orange, solid, and the next rooms' frame.
const NEXT := Palette.RING_AVAILABLE
## The hovered room's ring and its onward links: the Cell pink, solid.
const HOVERED := Palette.CELL_PINK
## Rooms still reachable: white dashes.
const AHEAD := Palette.RING_UNAVAILABLE
## Cut off: the dim cut grey, under a diagonal hatch; links omitted.
const CUT := Palette.RING_CUT
## The hatch ink over a cut-off room / the key's cut-off swatch, and its alpha.
const CUT_HATCH := Palette.TEXT_LO
const CUT_HATCH_ALPHA := 0.55
## The key swatch fill under the hatch (the dark room the hatch sits on).
const CUT_FILL := Palette.NIGHT_STREET
## The dark keyline / under-shadow under every route stroke (reads on wet neon).
const STROKE_SHADOW := Palette.PENCIL_SHADOW
## Neutral pencil labels on the street (YOU, JACK IN, THE VAULT) and the L1..Ln road ticks.
const LABEL_WALKED := Palette.CELL_ACID
const LABEL_TARGET := Palette.PENCIL_THREAT
## Netrun E (alt_E3, red reserved): the final target's ring and chip on the street, the night light's cool cyan (not the v2
## chrome NET_CYAN: test_art12b_skin_chrome).
const TARGET_E := Palette.NIGHT_LIGHT_COOL
const ROAD_TICK := Palette.NET_CYAN
## Whether a state's stroke is dashed (the non-colour pair of AHEAD).
const DASHED := {STATE_AHEAD: true}


## The colour of B4 route state `state` (one of STATE_*); AHEAD for an unknown id.
static func color_of(state: StringName) -> Color:
	match state:
		STATE_WALKED:
			return WALKED
		STATE_NEXT:
			return NEXT
		STATE_HOVERED:
			return HOVERED
		STATE_CUT:
			return CUT
	return AHEAD


## True when state `state` draws dashed (only AHEAD).
static func is_dashed(state: StringName) -> bool:
	return bool(DASHED.get(state, false))


## True when state `state` is hatched (only CUT; its links are never drawn).
static func is_hatched(state: StringName) -> bool:
	return state == STATE_CUT
