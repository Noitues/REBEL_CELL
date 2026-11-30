class_name Palette
extends RefCounted
## Colour tokens, glyphs and fonts from STYLE_GUIDE 2-4. Views never hard-code colours.

const CELL_PINK := Color("#FF3DA8")
const CELL_ACID := Color("#D4FF00")
## ANIM-R3 B6: the Cell's territory (claimed Sites, its network links, the district tint and
## the CLAIMED marks): the Cell's acid, never `cell_pink` (pink is damage on every map and
## in every fight, so a pink claim read as a hit). At least 40 degrees of hue from every
## corporation's colour (Meridian's orange is the nearest; ANIM-R4 H9 corrected "furthest"),
## so it is always carried with a non-colour mark too (spray ring, hatch, stamp word).
const CELL_TURF := Color("#D4FF00")
const PAPER := Color("#F2EEE4")
const PAPER_ALT := Color("#E9E4D6")
const INK := Color("#111111")
const NET_CYAN := Color("#5CE1FF")
const NET_BG_INNER := Color("#0D1440")
const NET_BG_OUTER := Color("#02030A")
## ART_BIBLE v2 §2.4 corporation kits (LOCKED, round 18 values; ART-1 1A): each corporation
## owns hue + material + crest + landmark, never hue alone, and a corp hue is never used for
## a §2.2 UI role. Greyscale pair: the corp's material and crest (and its name in words).
## Solace: leaf green, kept off the Cell's lime (Solace never appears on a link or ring).
const CORP_SOLACE := Color("#96FF46")
## Meridian Freight: orange.
const CORP_MERIDIAN := Color("#FF8C1A")
## Halcyon Civic: violet.
const CORP_HALCYON := Color("#B06EFF")
## Orbital Commons: ice white (near TEXT_HI: its material and crest MUST carry it).
const CORP_ORBITAL := Color("#CDF0FF")
## REBEL_CELL (DISPATCH): a deep blood red, clearly apart from the Cell pink in hue and
## lightness (H20 #14).
const CORP_REBEL_CELL := Color("#E8141E")
## §2.4 secondary hues (a corp wheel's tier II): Meridian hot red, Solace pink, Halcyon amber,
## Orbital white, REBEL_CELL pale pink (the paled ring colour, so its dashes read).
const CORP_MERIDIAN_2 := Color("#FF2E28")
const CORP_SOLACE_2 := Color("#FF4696")
const CORP_HALCYON_2 := Color("#FFAA28")
const CORP_ORBITAL_2 := Color("#FFFFFF")
const CORP_REBEL_CELL_2 := Color("#FFAAAC")
## §2.4: Solace vehicles, deliberately greener than the Cell's lime.
const CORP_SOLACE_VEHICLE := Color(0.42, 1.0, 0.16)
const CRT_AMBER := Color("#FFB000")
const RESIST_GOLD := Color("#FFD24D")
const DESK_DARK := Color("#1B1D21")
const DESK_METAL := Color("#34383E")
## HQ round 5: the cell's painted panels (the desk dark toward the server navy; the corp's side is glass).
const HQ_SLATE := Color("#171A2A")
const TAPE := Color(0.95, 0.9, 0.6, 0.55)
## Neon-night look (STYLE_GUIDE 2, "Neon city" row): the isometric city backdrop, the
## terminal panels laid over it and the taped paper notes.
const NIGHT_SKY := Color("#060816")
const NIGHT_BLOCK := Color("#101832")
const NIGHT_BLOCK_LIT := Color("#1C2A55")
const NIGHT_STREET := Color("#0A0E22")
const NEON_VIOLET := Color("#B04DFF")
## PTT8: the talent wheel stickers' two extra tag inks (teal for SLOW / SUPPORT, dark neon green for MEND / ECON); pink is CELL_PINK,
## purple NEON_VIOLET, black INK.
const TALENT_TEAL := Color("#00B3A4")
const TALENT_GREEN := Color("#19C43A")
## The cool street-light pool the raid city's grade lays on the stops still to come (critic r3 raid: diegetic world
## light, not interface chrome and not the net's cyan; the warm pool is CRT_AMBER).
const NIGHT_LIGHT_COOL := Color("#6EC8FF")
## §2.1 CRT terminal ("Screens & Data", the Cell's own systems): navy glass rgba(5,13,28,.95),
## a NET_CYAN edge at 78 %, TERMINAL_TEXT lettering.
const TERMINAL_BG := Color(5.0 / 255.0, 13.0 / 255.0, 28.0 / 255.0, 0.95)
## A terminal surface under the pointer (hover): the navy glass lit by its cyan edge (v2: the
## hover is a lit edge, a glow and a caret, never the pink of the committing verb).
const TERMINAL_BG_HOT := Color(10.0 / 255.0, 34.0 / 255.0, 54.0 / 255.0, 0.95)
const TERMINAL_EDGE := Color(NET_CYAN, 0.78)
const TERMINAL_TEXT := Color("#CFF6FF")
## §6.4: the live-number rim (bare Anton: HP, Heat, damage numbers).
const LIVE_NUMBER_RIM := Color("#06060A")
const NOTE_PAPER := Color("#E9DFC6")
const NOTE_PINK := Color("#F4C3CF")
const NOTE_YELLOW := Color("#F2DC7A")
## Softened hot pink for pink card stickers: black text stays readable on it.
const STICKER_PINK := Color("#F5AFCB")
const NOTE_TAPE := Color(0.93, 0.89, 0.78, 0.7)
const SHADOW := Color(0, 0, 0, 0.45)
## "No colour given": a default parameter meaning "use the element's own colour" (never drawn).
const AUTO := Color(0, 0, 0, 0)
## ART-0 audit C1 / D2: the named colours the views used as plain `Color.*` constants are
## tokens here, so the static lint counts every other one.
## Plain white as a multiplier: a modulate, a shader's carrier rect (the shader makes the
## colour), a mask or tile fill, a "no tint" default. Never a white the player reads as one.
const NO_TINT := Color(1, 1, 1, 1)
## Fully transparent: an empty fill (a box that draws only its border).
const CLEAR := Color(0, 0, 0, 0)
## The white of a hot moment: a victory disc flash, a binary bit's white-hot start.
const WHITE_HOT := Color(1, 1, 1, 1)
## High contrast's panel colour behind TEXT_HI (ART_BIBLE §12 "TEXT_HI on #000").
const HC_BG := Color(0, 0, 0, 1)

# --- ART_BIBLE §2.2 semantic tokens (art pass W1, ported in ART-0 E) ----------------------
# A semantic hue means one thing everywhere and is always paired with a glyph, shape or word.
# Views migrate their own call sites in ART-1..12; nothing on main reads these yet.
## Harm: damage taken, losses, costs, LETHAL, refusals (never CELL_PINK).
const HARM := Color("#FF4433")
## Gain: healing, gains, a positive outcome.
const GAIN := Color("#7BE07B")
## HARM and GAIN as ink on paper: the screen hues are too light on paper stock; these meet
## 4.5:1 on every PAPER_STOCKS colour.
const HARM_INK := Color("#AB2E22")
const GAIN_INK := Color("#396739")
## A-085: CELL HOLDS on paper, by severity (never red: HARM_INK is BREACHED).
const VERDICT_INK_AMBER := Color("#8A5A0E")
const VERDICT_INK_ORANGE := Color("#A5560C")
const VERDICT_INK_HEAVY := Color("#B5500A")
## The paper stocks the paper inks are checked against (4.5:1).
const PAPER_STOCKS: Array[Color] = [PAPER, PAPER_ALT, NOTE_PAPER, NOTE_YELLOW]
## Protect: block, shield, evade, guards (the net's neutral cyan).
const PROTECT := NET_CYAN
## Warn: caution (low HP, NOTICED Heat, a pending raid).
const WARN := CRT_AMBER
## Focus: keyboard/pad focus, aim, legal drop zones, the current target.
const FOCUS := CELL_ACID
## Disabled: the outline of an unavailable control (never a faded active colour).
const DISABLED := Color("#6A7080")
## Text on dark: primary.
const TEXT_HI := Color("#F2F6FF")
## Text on dark: secondary.
const TEXT_MID := Color("#AFC0D6")
## Text on dark: tertiary (never for information the player needs).
const TEXT_LO := Color("#7A889C")
## The dim laid behind every glass panel and modal over the city (with SCRIM_BLUR_PX blur).
const SCRIM := Color(0.00784314, 0.0117647, 0.0392157, 0.55)
## The scrim's blur radius in reference pixels.
const SCRIM_BLUR_PX := 6
## W0 SCREENSFIX: how much of the dim a confirm dialog lays over its page (the page stays readable behind it; SCRIM's alpha is for glass over the city).
const SCRIM_DIALOG_ALPHA := 0.32
## Heat FLAGGED band (§2.8): between WARN and HARM.
const HEAT_FLAGGED := Color("#FF7A1A")

# --- ART_BIBLE v2 §2.2 new tokens, §2.6-2.8, §2.10 (ART-1 1A) -------------------------------
## Grease pencil (§1.2, §2.2): yellow = our plan / valid; red = threat / invalid / loss; the
## dark under-shadow that makes the wax read day and night. Paired with: solid (will happen)
## vs dashed (what-if) strokes and the written word.
const PENCIL_PLAN := Color("#FFE200")
const PENCIL_THREAT := Color("#FF1C2C")
## RAID-FIX C2: the enemy raid routes' own pencil hue (not the player's TARGET red, the lime network, cyan, pink or a corp
## hue). One token: art-pass retunes it.
const THREAT_ROUTE := Color("#3D6BFF")
const PENCIL_SHADOW := Color(6.0 / 255.0, 3.0 / 255.0, 8.0 / 255.0, 0.85)
## The netrun's plan pencil is orange (DIRECTION_REVIEW 2026-10-15 "netrun entry flow"; art-pass ruling 2026-10-21):
## the run orange. Yellow PENCIL_PLAN everywhere else.
const PENCIL_PLAN_NETRUN := Color("#FF8C1A")
## The world Heat tint on maps (§2.2, §2.8).
const HEAT_B := Color("#CE5412")
## Netrun rings (§2.2; Appendix C #22: the run orange until the designer says otherwise).
## Paired with: the ring's glyph and its state word (AVAILABLE / CUT).
const RING_AVAILABLE := Color("#FF8C1A")
const RING_UNAVAILABLE := Color("#F2F6FF")
## "Dim grey" (§2.2 gives no value): the NULL slice grey.
const RING_CUT := Color("#6A6A6A")

## Route node identity hues (the ring colour of round 37's five stickers, and the street room glow colour of the three run-graph v2
## kinds; `tools/art_pipeline/route_nodes`). A kind is never told by hue alone: each has its own silhouette. CACHE's hot brick red
## is chosen at least dE76 30 from every other kind hue, room colour and ring colour under normal, protan and deutan vision (tritan
## drops to about 9: reported, not held; `docs/concepts/solace_vertical/nodes/godot/NOTES.md`); test_route_node_icons holds the number.
const ROUTE_FIGHT := Color("#6CF7FF")
const ROUTE_ELITE := Color("#FF8C1A")
const ROUTE_EVENT := Color("#4EFF9E")
const ROUTE_SHOP := Color("#62A9FF")
const ROUTE_RACK := Color("#FFA02A")
const ROUTE_REST := Color("#BF73FF")
const ROUTE_WORKSHOP := Color("#FFD14D")
const ROUTE_CACHE := Color("#D22C40")

## §2.8 Heat colour per band. Paired with: the band word, always printed (never colour
## alone). Heat is never green. PURGE has its own token with HUNTED's look until the art
## gives it one (designer ruling 2026-10-05, five Heat bands).
const HEAT_COOL := TEXT_MID
const HEAT_NOTICED := WARN
const HEAT_HUNTED := HARM
const HEAT_PURGE := HEAT_HUNTED

## §2.6 Daemon trigger families (LOCKED, round 34 phosphors, `fwlib.FAM`). Paired with: each
## Daemon's own sigil and the family word in its tooltip. NULL is the bible's MISS family
## (it fires on the NULL slice, renamed from MISS by the 2026-10-05 ruling).
const DAEMON_PERFECT := Color("#FFD640")
const DAEMON_NULL := Color("#EC303A")
const DAEMON_TURN := Color("#5CE1FF")
const DAEMON_ACTION := Color("#BA92FF")
const DAEMON_RUN := Color("#96FF6E")
const DAEMON_HEAT := Color("#FF8C3C")
## Family id -> colour (ids lower case, as content will name them).
const DAEMON_FAMILY_COLORS := {
	&"perfect": DAEMON_PERFECT, &"null": DAEMON_NULL, &"turn": DAEMON_TURN,
	&"action": DAEMON_ACTION, &"run": DAEMON_RUN, &"heat": DAEMON_HEAT,
}

## §2.7 rarity (firmware chips and Daemon tiles; round 34 `fwlib.RAR_COL`): common cool white
## LED on gunmetal, uncommon cyan, rare gold. Paired with: pips (1 / 2 / 3, RARITY_PIPS).
const RARITY_COMMON := Color("#D6DEEC")
const RARITY_GUNMETAL := Color("#3A4048")
const RARITY_UNCOMMON := NET_CYAN
const RARITY_RARE := Color("#FFD640")
const RARITY_COLORS: Array[Color] = [RARITY_COMMON, RARITY_UNCOMMON, RARITY_RARE]
const RARITY_PIPS: Array[int] = [1, 2, 3]

## §2.10 state chrome. ON / selected: a cyan fill plus a word (lime is focus only, never ON).
const SELECTED := NET_CYAN
## Lettering on a SELECTED (cyan) fill: the terminal's deep navy.
const ON_SELECTED := NET_BG_OUTER
## Two-sticker choice: yellow (top to bottom of the vinyl) = the safe / back-out choice and the
## screen-title stickers; pink = the committing verb; grey vinyl only when disabled (the
## sticker art at STICKER_DISABLED_GREY greyscale).
const STICKER_SAFE := Color("#FFEE60")
const STICKER_SAFE_LOW := Color("#FFB60E")
const STICKER_COMMIT := CELL_PINK
const STICKER_DISABLED_GREY := 0.8
## The die-cut border of a vinyl sticker and its ink keyline (§1.2).
const STICKER_DIE_CUT := Color("#FFFFFF")
## ART-10 4C (round 33 ui_chrome): OVERTHROW's readable blue vinyl (round 33 §2; top -> bottom
## of the lettering), the REBEL_CELL neon tube and its hot core, and the title sign's
## circuit-board backing.
const STICKER_BLUE := Color("#84C8FF")
const STICKER_BLUE_LOW := Color("#2268E8")
const NEON_TUBE := Color("#FF4FD8")
const NEON_CORE := Color("#FFE3F7")
const BOARD_BG := Color("#0A1512")
const BOARD_TRACE := Color("#24493A")
const BOARD_PAD := Color("#D0663C")
const BOARD_FRAME := Color("#59606B")
## The drawn stickers' fill markers (shaders/chrome/vinyl_sticker.gdshader paints them):
## magenta = the gradient fill, green (blue = burst band / 8) = the CORRUPTED glitch fill.
## Never shown as colours.
const STICKER_FILL_MARKER := Color(1, 0, 1)
const STICKER_GLITCH_MARKER := Color(0, 1, 0)

## §5.1 "never colour alone": what each meaningful colour token is paired with (a greyscale
## reader gets the same information). The token table test checks every entry is filled.
const PAIRED_WITH := {
	&"HARM": "a down mark / minus sign and the word",
	&"GAIN": "an up mark / plus sign",
	&"HARM_INK": "as HARM, on paper",
	&"GAIN_INK": "as GAIN, on paper",
	&"PROTECT": "the shield / block glyph",
	&"WARN": "the warning word (LOW, NOTICED, RAID PENDING)",
	&"FOCUS": "corner brackets and the > caret (a shape, not a fill)",
	(&"DISABLED"): "a lock or the reason in words; gray vinyl for stickers",
	&"SELECTED": "the ON / selected word beside the fill",
	&"PENCIL_PLAN": "solid vs dashed stroke and the written word",
	&"PENCIL_THREAT": "solid vs dashed stroke and the written word",
	&"THREAT_ROUTE": "the arrowhead, the entry letter and the xN count tick",
	&"PENCIL_PLAN_NETRUN": "solid vs dashed stroke and the written word (the netrun plan)",
	&"RING_AVAILABLE": "the ring's state glyph and word",
	&"RING_UNAVAILABLE": "the ring's state glyph and word",
	&"RING_CUT": "the cut mark and the word CUT",
	&"HEAT_COOL": "the band word COOL",
	&"HEAT_NOTICED": "the band word NOTICED",
	&"HEAT_FLAGGED": "the band word FLAGGED",
	&"HEAT_HUNTED": "the band word HUNTED",
	&"HEAT_PURGE": "the band word PURGE",
	&"HEAT_B": "the Heat value and band word on the HUD",
	&"CORP_*": "the corp's material, crest and name",
	&"CLASS_ACCENTS": "the class portrait, name and hub emblem",
	&"SLICE_*": "the slice's glyph and program word",
	&"DAEMON_*": "the Daemon's own sigil and the family word in its tooltip",
	&"RARITY_*": "1 / 2 / 3 pips",
	&"STICKER_SAFE": "the verb word (CANCEL) and default focus",
	&"STICKER_COMMIT": "the verb word (SEND IT, BURN IT)",
}

## ART_BIBLE v2 §2.9 grease pencil face, rendered as wax, for plans and threats only (never UI
## chrome, body text or numbers). LOOK-TOOLBOX 12 (designer: a new face allowed): RC Wax, the
## pencil's own face, built with its stroke twin by addons/rc_look/tools/build_wax_font.py.
const FONT_PENCIL := "res://assets/fonts/RcWax-Regular.ttf"
## The one handwriting face that is not wax (the auditor's ballpoint, EndFaces): Permanent Marker.
const FONT_HAND := "res://assets/fonts/PermanentMarker-Regular.ttf"

# --- ART-1 1B material kit (ART_BIBLE v2 §1.2; round 3 combined_v2 kit palette; the pencil
# inks and the die-cut white are 1A's PENCIL_PLAN / PENCIL_THREAT / PENCIL_SHADOW / STICKER_DIE_CUT)
## Vinyl: the lower stop of the white die-cut's gradient (STICKER_DIE_CUT on top) and the
## adhesive back a peel shows.
const VINYL_WHITE_LO := Color("#EFEDE7")
const VINYL_BACKING := Color("#E0DDD6")
## Vinyl: the printed keyline ink and the darker extrude under it.
const VINYL_INK := Color("#141118")
const VINYL_EXTRUDE := Color("#09080C")
## Kraft note-card stock and its fibres.
const KRAFT := Color("#B68E5C")
const KRAFT_FIBRE := Color("#5F4224")
## Sticker word fills (kit gradients, top to bottom): the Cell's verbs, threat words, ours.
const STICKER_FILL_PINK: Array[Color] = [Color("#FF60AC"), Color("#DE1270")]
const STICKER_FILL_RED: Array[Color] = [Color("#FF5850"), Color("#CC1416")]
const STICKER_FILL_YELLOW: Array[Color] = [STICKER_SAFE, STICKER_SAFE_LOW]
## CRT terminal glass: the navy top and bottom of the panel's glass.
const CRT_GLASS_TOP := Color("#0B1630")
const CRT_GLASS_BOTTOM := Color("#050A1A")
## Parity TITLE-01d: the night tint over the HQ's 2D city (a multiply: green down, a violet cast).
const CITY_2D_NIGHT_TINT := Color(0.94, 0.78, 1.0)
## Corp paper: the letterhead rule and the typewriter ink.
const PAPER_TYPE_INK := Color("#1E1A16")
## The near-opaque scrim laid behind a decrypted holo panel (§1.2: 0.88).
const HOLO_SCRIM := Color(0.00784314, 0.0117647, 0.0392157, 0.88)
## Toon ink lines (3D city and props).
const TOON_INK := Color("#0C0A16")

## A-196 raid noir stage (the N5 concept's port recipe): the street light strands (warm core, blue mid, blue halo),
## the raid legs' braids (TARGET gold, THEN pink, END HQ purple), the node crowns' cyan, the dark city's walls,
## asphalt, sky / fog, the lit windows' warm range, the node walls and the cool rim.
const NOIR_STRAND_CORE := Color("#FFF0DE")
const NOIR_STRAND_MID := Color("#6FA4FF")
const NOIR_STRAND_HALO := Color("#477BFF")
const NOIR_LEG_TARGET := Color("#FFD98A")
const NOIR_LEG_THEN := Color("#FF93D3")
const NOIR_LEG_END := Color("#C78FFF")
const NOIR_NODE_CYAN := Color("#5CE1FF")
const NOIR_WALL := Color(0.034, 0.038, 0.05)
const NOIR_NODE_WALL := Color(0.09, 0.075, 0.062)
const NOIR_ASPHALT := Color(0.028, 0.030, 0.036)
const NOIR_SKY := Color(0.008, 0.012, 0.022)
const NOIR_WIN_WARM_LO := Color(1.0, 0.74, 0.45)
const NOIR_WIN_WARM_HI := Color(1.0, 0.86, 0.66)
const NOIR_RIM_COOL := Color(0.55, 0.7, 1.0)
## The raid feed (RaidFeedLayer): an enemy HP bar's back and the dark plate under its chips and pop tags.
const NOIR_HP_BACK := Color("#1A0A0E")
const NOIR_PLATE_BG := Color("#050D1C")
## A-205 raid noir look defaults (RaidNoirStageLook): the holo plate, its grid, curbs and buildings, the holo strands,
## the tactics marks (zone, cell line, used cell, core, tether, plate) and the execution's unit, tracer, pulse and feed tint.
const NOIR_HOLO_PLATE := Color("#04101F")
const NOIR_HOLO_GRID_LINE := Color("#163E70")
const NOIR_HOLO_CURB_LINE := Color("#2E6FC0")
const NOIR_HOLO_BLDG_LINE := Color("#5FA8E8")
const NOIR_HOLO_BLDG_FILL := Color("#0C2E55")
const NOIR_STRAND_HOLO_INK := Color("#3D7DFF")
const NOIR_STRAND_HOLO_HOT := Color("#9CC2FF")
const NOIR_TAC_ZONE := Color("#EAF6FF")
const NOIR_TAC_CELL_LINE := Color("#C2F5C2")
const NOIR_TAC_CELL_USED := Color("#FFE6A8")
const NOIR_TAC_CORE := Color("#FF4FB8")
const NOIR_TAC_TETHER := Color("#B8FF5A")
const NOIR_TAC_PLATE := Color("#0A0F1C")
const NOIR_EXEC_UNIT := Color("#F4EFE4")
const NOIR_EXEC_TRACER := Color("#7FF6FF")
const NOIR_EXEC_PULSE := Color("#FFE6A8")
const NOIR_FEED_TINT := Color("#CFF6FF")
## A-196 int14: the far streets fade toward this cool blue-gray (the legs and nodes own the colour).
const NOIR_STRAND_FAR := Color("#3A5F9A")
## A-196 int14: the low mist over the wet streets.
const NOIR_MIST := Color(0.07, 0.09, 0.14)
## A-196 blend: a stop the corp took stands dark and burnt on the stage (not lit).
const NOIR_NODE_LOST := Color(0.3, 0.24, 0.22)

## §2.9 sticker / display face: Anton (stickers, titles, stamps, bare live numbers).
const FONT_DISPLAY :="res://assets/fonts/Anton-Regular.ttf"
## §2.9 terminal face: Share Tech Mono (the Cell's systems).
const FONT_MONO := "res://assets/fonts/ShareTechMono-Regular.ttf"
## ART_BIBLE §2.9 body face: IBM Plex Sans Condensed (OFL) for text blocks over 3 lines and
## tooltips; the Medium weight for emphasis (RichTextLabel bold).
const FONT_BODY := "res://assets/fonts/IBMPlexSansCondensed-Regular.ttf"
const FONT_BODY_MEDIUM := "res://assets/fonts/IBMPlexSansCondensed-Medium.ttf"
## ART_BIBLE §2.9 corp paper face: Courier Prime (OFL) Regular for fields, Bold for titles.
const FONT_PAPER := "res://assets/fonts/CourierPrime-Regular.ttf"
const FONT_PAPER_BOLD := "res://assets/fonts/CourierPrime-Bold.ttf"
## Every face the game ships.
const FONT_FACES: Array[String] = [FONT_PENCIL, FONT_HAND, FONT_DISPLAY, FONT_MONO, FONT_BODY, FONT_BODY_MEDIUM, FONT_PAPER, FONT_PAPER_BOLD]
## The MSDF switch every face's tracked `.import` file carries (ART_BIBLE §2.9: every face
## imports as MSDF). On since ART-1 1A (with the layouts it moved: whole lines are measured
## with `UiTheme.line_px`, MSDF heights are fractional).
const FONTS_MSDF := true
## The MSDF field range each face imports with (6-8 px outlines stay inside the field).
const FONTS_MSDF_RANGE := 16

## A glyph for every slice type (STYLE_GUIDE 4): readable without colour.
const SLICE_GLYPHS := {
	RC.SliceType.SHIM: "▲", RC.SliceType.OVERFLOW: "✦", RC.SliceType.DEFRAG: "■", RC.SliceType.DETOUR: "◇",
	RC.SliceType.SANDBOX: "⬢", RC.SliceType.TROJAN: "⬡", RC.SliceType.HOTFIX: "✚", RC.SliceType.INFECT: "◈",
	RC.SliceType.NULL: "✕",
}
const SLICE_NAMES := {
	RC.SliceType.SHIM: "SHIM", RC.SliceType.OVERFLOW: "OVFL", RC.SliceType.DEFRAG: "BLCK", RC.SliceType.DETOUR: "SBOX", # TR
	RC.SliceType.SANDBOX: "SHLD", RC.SliceType.TROJAN: "TRJN", RC.SliceType.HOTFIX: "HFIX", RC.SliceType.INFECT: "INFC", # TR
	RC.SliceType.NULL: "NULL", # TR
}
## Whole words for the tags over the spinners (H21: new players read DEF / AFL / BLK as
## noise).
const SLICE_WORDS := {
	RC.SliceType.SHIM: "SHIM", RC.SliceType.OVERFLOW: "OVERFLOW", RC.SliceType.DEFRAG: "BLOCK", RC.SliceType.DETOUR: "SANDBOX", # TR
	RC.SliceType.SANDBOX: "SHIELD", RC.SliceType.TROJAN: "TROJAN", RC.SliceType.HOTFIX: "HOTFIX", RC.SliceType.INFECT: "INFECT", # TR
	RC.SliceType.NULL: "NULL", # TR
}
## A corporation's own word for a program on its wheels (DECISIONS "Designer rulings: names
## for M14", D3 / D4): Meridian's OVERFLOW shows as AIRMAIL, Solace's HOTFIX as GROWTH.
const CORP_SLICE_WORDS := {
	&"meridian": {RC.SliceType.OVERFLOW: "AIRMAIL"}, # TR
	&"solace": {RC.SliceType.HOTFIX: "GROWTH"}, # TR
}


## The whole word for slice type `type` on a wheel of corporation `corporation_id` ("" for the
## Cell's own): the corporation's word when it has one, else SLICE_WORDS. Untranslated (a key).
static func slice_word(type: int, corporation_id: StringName = &"") -> String:
	var own: Dictionary = CORP_SLICE_WORDS.get(corporation_id, {})
	return String(own.get(type, SLICE_WORDS.get(type, "?")))


const STATUS_WORDS := {RC.Status.NONE: "", RC.Status.CORRUPTED: "CORRUPTED", RC.Status.OVERCLOCKED: "OVERCLOCKED", RC.Status.ENCRYPTED: "ENCRYPTED", RC.Status.PARASITE: "PARASITE", RC.Status.OUTPUT_DOWN: "OUTPUT DOWN", RC.Status.TIER_DOWN: "TIER DOWN"} # TR
## How well a needle lands, in plain words.
const TIER_WORDS := {RC.PrecisionTier.PERFECT: "perfect aim", RC.PrecisionTier.GOOD: "good aim", RC.PrecisionTier.WEAK: "half power"} # TR
## A glyph and tag for every status, also readable without colour.
const STATUS_GLYPHS := {RC.Status.NONE: "", RC.Status.CORRUPTED: "☠", RC.Status.OVERCLOCKED: "⚡", RC.Status.ENCRYPTED: "⌗", RC.Status.PARASITE: "✺", RC.Status.OUTPUT_DOWN: "▼", RC.Status.TIER_DOWN: "▽"}
const STATUS_TAGS := {RC.Status.NONE: "", RC.Status.CORRUPTED: "CRPT", RC.Status.OVERCLOCKED: "OVCL", RC.Status.ENCRYPTED: "ENC", RC.Status.PARASITE: "PRST", RC.Status.OUTPUT_DOWN: "ODWN", RC.Status.TIER_DOWN: "TDWN"}
const TIER_NAMES := {RC.PrecisionTier.PERFECT: "PERFECT", RC.PrecisionTier.GOOD: "GOOD", RC.PrecisionTier.WEAK: "WEAK"} # TR

## Corporation glow colour (each corporation has its own; see STYLE_GUIDE).
static func corp_color(corporation_id: StringName) -> Color:
	match corporation_id:
		&"solace":
			return CORP_SOLACE
		&"meridian":
			return CORP_MERIDIAN
		&"halcyon":
			return CORP_HALCYON
		&"orbital":
			return CORP_ORBITAL
		&"rebel_cell":
			return CORP_REBEL_CELL
		_:
			return NET_CYAN


## A corporation's secondary hue (§2.4, its wheels' tier II): TEXT_HI for an unknown id.
static func corp_secondary(corporation_id: StringName) -> Color:
	match corporation_id:
		&"solace":
			return CORP_SOLACE_2
		&"meridian":
			return CORP_MERIDIAN_2
		&"halcyon":
			return CORP_HALCYON_2
		&"orbital":
			return CORP_ORBITAL_2
		&"rebel_cell":
			return CORP_REBEL_CELL_2
		_:
			return TEXT_HI


## ART_BIBLE §2.3 slice colours: the colour means slice type on any wheel, not its owner.
const SLICE_HOTFIX := Color("#7BE07B")
const SLICE_INFECT := Color("#C85AFF")
const SLICE_TROJAN := Color("#B08CFF")
const SLICE_NULL := Color("#6A6A6A")


## The colour of a slice type (§2.3): attack/crit pink, defrag/sandbox cyan, evade/heal
## green, afflict violet, trojan lilac, null grey.
static func slice_color(type: int) -> Color:
	match type:
		RC.SliceType.SHIM, RC.SliceType.OVERFLOW:
			return CELL_PINK
		RC.SliceType.DEFRAG, RC.SliceType.SANDBOX:
			return NET_CYAN
		RC.SliceType.DETOUR, RC.SliceType.HOTFIX:
			return SLICE_HOTFIX
		RC.SliceType.INFECT:
			return SLICE_INFECT
		RC.SliceType.TROJAN:
			return SLICE_TROJAN
		_:
			return SLICE_NULL


## ART_BIBLE §2.5 class accents, keyed by the class content id (the class ids of the class data).
## Accents sit only on the class's portrait, hub glow, beacon and dossier stripe. v2 values
## (LOCKED round 22 `class_colours_v2`, round 38 portraits; ART-1 1A, App. C #4).
const CLASS_ACCENTS := {
	&"breaker": CELL_PINK,
	&"wrecker": Color("#FF6E32"),
	&"ghost": Color("#5BE0FF"),
	&"phantom": Color("#DBC1FF"),
	&"rigger": Color("#7AE07A"),
	&"overclocker": Color("#FFB040"),
	&"botnet": Color("#6072FF"),
	&"hivemind": Color("#C659FF"),
}
## The accent for a class id nobody listed (a new or modded class): the neutral text tone.
const CLASS_ACCENT_FALLBACK := TEXT_MID


## The accent colour of a class (CLASS_ACCENT_FALLBACK for an unknown id).
static func class_accent(class_id: StringName) -> Color:
	return CLASS_ACCENTS.get(class_id, CLASS_ACCENT_FALLBACK)


# --- ART_BIBLE §2.8 HP and Heat scales, contrast ---------------------------------------------
## HP at or above this fraction of max reads GAIN; below it, WARN.
const HP_WARN_BELOW := 0.5
## HP below this fraction of max reads HARM.
const HP_HARM_BELOW := 0.25
## Heat colour per band: COOL, NOTICED, FLAGGED, HUNTED, PURGE (§2.8; GDD 4.3). Heat is never
## green. PURGE has its own token (HEAT_PURGE) with HUNTED's look until the art gives it one (designer ruling
## 2026-10-05, five Heat bands).
const HEAT_BAND_COLORS: Array[Color] = [HEAT_COOL, HEAT_NOTICED, HEAT_FLAGGED, HEAT_HUNTED, HEAT_PURGE]
## The content registry's script, for its config path only (Palette also compiles in `-s`
## tool scripts, before any autoload exists).
const _REGISTRY_SCRIPT := preload("res://scripts/autoload/content_registry.gd")
## WCAG 2.x relative-luminance weights and flare term (the standard's own constants).
const _WCAG_R := 0.2126
const _WCAG_G := 0.7152
const _WCAG_B := 0.0722
const _WCAG_FLARE := 0.05

static var _heat_levels: Array[int] = []


## The HP colour for `frac` = hp / max_hp: GAIN, then WARN under HP_WARN_BELOW, then HARM
## under HP_HARM_BELOW.
static func hp_color(frac: float) -> Color:
	if frac < HP_HARM_BELOW:
		return HARM
	if frac < HP_WARN_BELOW:
		return WARN
	return GAIN


## The Heat band for `heat`: how many band levels it has reached (0 COOL, 1 NOTICED,
## 2 FLAGGED, 3 HUNTED, 4 PURGE, capped at the last band). `major_levels` are the ascending
## band levels (`CampaignConfigData.heat_band_levels()`: the MAJOR levels and the PURGE
## level); empty reads them from the campaign config, so the bands never duplicate the
## game's numbers.
static func heat_band(heat: int, major_levels: Array[int] = []) -> int:
	var levels := major_levels if not major_levels.is_empty() else _config_heat_levels()
	var band := 0
	for level in levels:
		if heat >= level:
			band += 1
	return mini(band, HEAT_BAND_COLORS.size() - 1)


## The Heat colour for `heat`: COOL TEXT_MID, NOTICED WARN, FLAGGED HEAT_FLAGGED, HUNTED
## and PURGE HARM. Never GAIN. `major_levels` as in heat_band().
static func heat_color(heat: int, major_levels: Array[int] = []) -> Color:
	return HEAT_BAND_COLORS[heat_band(heat, major_levels)]


## The Heat band levels from the campaign config (read once; the Resource is never changed).
static func _config_heat_levels() -> Array[int]:
	if _heat_levels.is_empty():
		var cfg := load(_REGISTRY_SCRIPT.CONFIG_PATH) as CampaignConfigData
		if cfg != null:
			_heat_levels = cfg.heat_band_levels()
	return _heat_levels


## WCAG 2.x relative luminance of `c` (sRGB, alpha ignored).
static func luminance(c: Color) -> float:
	var l := c.srgb_to_linear()
	return _WCAG_R * l.r + _WCAG_G * l.g + _WCAG_B * l.b


## The WCAG contrast ratio of `a` against `b` (1.0 to 21.0; order doesn't matter). Both are
## read as opaque: composite a translucent colour onto its background with over() first.
static func contrast(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + _WCAG_FLARE) / (minf(la, lb) + _WCAG_FLARE)


## `fg` alpha-composited over `bg` (Porter-Duff "over", sRGB as the 2D renderer blends),
## e.g. over(city_pixel, SCRIM) for the colour behind a glass panel.
static func over(bg: Color, fg: Color) -> Color:
	return bg.blend(fg)


static var _fonts: Dictionary = {}


## ANIM-R5 P17: lets the cached fonts go (Fx at exit): a Font held by a script's static
## variable is otherwise freed when the script is, after the text server has shut down,
## which crashed the process at exit now and then.
static func release_fonts() -> void:
	_fonts.clear()


## Loads a style-guide font once (falls back to the theme default when missing).
static func font(path: String) -> Font:
	if _fonts.has(path):
		return _fonts[path]
	var f: Font = load(path) if ResourceLoader.exists(path) else null
	if f == null:
		f = ThemeDB.fallback_font
	_fonts[path] = f
	return f


## The Cell's own lettering on its fixed objects (the role the zine marker held: verbs, tags,
## stamps, name plates, card names): ART_BIBLE v2 §2.9 gives that role to the sticker face,
## Anton (ART-1 1A; Permanent Marker is now grease pencil only, `pencil()`). The screens move
## to their v2 components (stickers, terminals) in ART-2..12.
static func marker() -> Font:
	return font(FONT_DISPLAY)


## The grease pencil face (§2.9): RC Wax, for plans and threats drawn as wax.
static func pencil() -> Font:
	return font(FONT_PENCIL)


## The ballpoint hand (Permanent Marker): handwriting that is not grease pencil.
static func hand() -> Font:
	return font(FONT_HAND)


## The corp paper face (§2.9): Courier Prime Regular, typewriter fields.
static func paper() -> Font:
	return font(FONT_PAPER)


## The corp paper face's Bold: document titles.
static func paper_bold() -> Font:
	return font(FONT_PAPER_BOLD)


static func display() -> Font:
	return font(FONT_DISPLAY)


static func mono() -> Font:
	return font(FONT_MONO)


## The body face (§2.9): long text and tooltips, never headings or labels.
static func body() -> Font:
	return font(FONT_BODY)


## The body face's Medium weight (emphasis inside body text).
static func body_medium() -> Font:
	return font(FONT_BODY_MEDIUM)


## ANIM-R4 H11b: the mono lettering with the display face as its fallback for the glyphs
## Share Tech Mono lacks (the change arrows "→ ▲ ▼"): a variation of its own (the loaded font
## file is never changed). Only text that carries those glyphs uses it (`mono_for`): a
## fallback raises the font's line height, so everything else keeps the plain face.
static func mono_arrows() -> Font:
	if not _fonts.has(MONO_WITH_ARROWS):
		var v := FontVariation.new()
		v.base_font = font(FONT_MONO)
		v.fallbacks = [display()]
		_fonts[MONO_WITH_ARROWS] = v
	return _fonts[MONO_WITH_ARROWS]


## The cache key of the mono lettering with its fallback.
const MONO_WITH_ARROWS := "mono+arrows"
## The glyphs the mono face lacks that the screens write (a change: "a → b ▲").
const ARROW_GLYPHS := "→▲▼"


## True when `text` carries a glyph the mono face lacks (ARROW_GLYPHS).
static func has_arrows(text: String) -> bool:
	for ch in ARROW_GLYPHS:
		if text.contains(ch):
			return true
	return false


## The mono lettering for `text`: with the arrows' fallback when it needs it.
static func mono_for(text: String) -> Font:
	return mono_arrows() if has_arrows(text) else mono()


# --- ART-11 4D: campaign end and run end (ART_BIBLE v2 §1.2, §4.8; refs campaign_end/) ----------
# The campaign end's own stock (manila, post-its, ballpoint, stamp red, desk, house backs);
# the vinyl and the paper material are 1B's. Values from tag
# art-concepts-r43 (round 20 lost20.py, round 21 dossier21.py).
## The desk under the dossier, the lamp's warm pool, the manila folder and its fold, the
## report's and annex's stock, the typed ink and its soft (meta) ink.
const END_DESK := Color("#1E181E")
const END_DESK_LAMP := Color("#4A3524")
const END_MANILA := Color("#DEC48C")
const END_MANILA_EDGE := Color("#AA8C5A")
const END_REPORT := Color("#F0ECE2")
const END_ANNEX := Color("#E8E4D8")
const END_TYPE_INK := Color("#221E22")
const END_TYPE_SOFT := Color("#5A565A")
## The auditor's blue ballpoint and the rubber stamp's red.
const END_BALLPOINT := Color("#1C286E")
const END_STAMP_RED := Color("#C41E28")
## SC8b (designer 11-17): the corporation's stamp green (the Threat Assessment's banner, seal, stamps, FILED, fate words);
## the end screens use no red.
const END_STAMP_SOLACE := Color("#167848")
## The auditor's post-its.
const END_NOTE_PINK := Color("#FF78AA")
const END_NOTE_YELLOW := Color("#FFE85A")
const END_NOTE_BLUE := Color("#96DCFF")
const END_NOTE_GREEN := Color("#B4F08C")
## Each corporation's ransomware house style (round 20 CORP_STYLE): the notice's back. The
## hue is `corp_color`, the accent `corp_secondary` (1A's round 18 kits).
const END_HOUSE_BACK := {&"halcyon": Color("#120C28"), &"meridian": Color("#221206"), &"solace": Color("#06180C"),
	&"orbital": Color("#040E1C"), &"rebel_cell": Color("#1E0406")}
## The notice's light words (head line, field values) on the house back.
const END_HOUSE_TEXT := Color("#F4F1E9")

# --- ART-1 1C: glyph atlas colours (ART_BIBLE 2.1 INK row, 3.5) -------------------------
## A glyph's flat white silhouette (bible 3.5: white on the read plate).
const GLYPH_FILL := Color("#FFFFFF")
## The dark rounded outline added at render time (bible 2.1: glyph outline #0C0A16).
const GLYPH_INK := Color("#0C0A16")


# --- ART-9 4A: MAINFRAME shop, loot sheet and event tokens (ART_BIBLE v2 §4.10, §4.11) -------
# Grease pencil, rarity and sticker colours are palette v2's (PENCIL_*, RARITY_*, STICKER_*).
## The sign's blue and the Cell's red (round 33 tubes and spill).
const SIGN_BLUE := Color("#3A7DFF")
const SIGN_RED := Color("#FF2A2A")
## Kraft price tags (paper and print), and the red print of a price out of reach.
const KRAFT_INK := Color("#2B1E12")
const KRAFT_RED := Color("#C4231B")
## Label-maker tape (black tape, embossed white letters).
const LABEL_TAPE := Color("#121216")
## A wedge with no baked art (new content), and the rim of a wedge out of reach.
const CHIP_EPOXY := Color("#1C1D22")
const CARTRIDGE_EDGE := Color("#5B606C")
## The loot sheet when its baked liner is missing.
const LINER := Color("#F4F3EE")
## Outcome chips on events (§4.11): gain green, cost red, no change grey.
const CHIP_NO_CHANGE := Color("#8C93A3")
## ART-6 3A: the raid slow field's blue (round 22 screens22 SLOW_BLUE: the Ghost station's
## dashed rings drifting inward).
const RAID_SLOW_BLUE := Color("#5AAAFF")
## PTO1 PN1: the cobalt grease pen of a sticker's cost number (the swatch sheet's 31, 79, 191).
const COST_PEN_COBALT := Color8(31, 79, 191)
## PTK2 UP1: the yellow of the UPGRADE tag on an upgraded sticker.
const UPGRADE_TAG_YELLOW := Color8(255, 224, 74)
## B5 (round 44 B_menus): the liner's kiss-cut ring and its print, names on the liner (ink and dim).
const LINER_KISS_CUT := Color("#B0B0AC")
const LINER_PRINT := Color("#6E6E76")
const LINER_NAME_INK := Color("#28282E")
const LINER_NAME_DIM := Color("#828288")
## B5 (round 44 campaign_slots): the case file's ink and field names on manila, the tab clip's metal and rim.
const MANILA_INK := Color("#28221E")
## M14 12Q-WORDS (lint L65): darkened from #60503C (4.4:1 on the manila) to 5.1:1 (WCAG 4.5:1).
const MANILA_FIELD_INK := Color("#564633")
## M14 12Q-WORDS (lint L65): the soft ink of a paper's small type (sub lines, division, footer):
## INK a third of the way to PAPER, 5.3:1 on PAPER_ALT (the lerps at 0.42-0.5 read 3.4-4.3:1).
const PAPER_INK_SOFT := Color("#5C5B58")
const CLIP_METAL := Color("#96A0B0")
const CLIP_RIM := Color("#282C36")
## B5: the Codex glyph tile's fill (deep navy).
const GLYPH_TILE_FILL := Color("#081222")

## Round 45 inner ring (docs/concepts/round45_inner_ring/NOTES.md, designer rulings): modifier tints, CORRUPT's
## second colour, the cream tick / blank plate and the word plate's fill. Read by RingMods.
const RING_DOUBLE := Color("#FFD24D")
const RING_PIERCE := Color("#F2F6FF")
const RING_CORRUPT := Color("#3CFF8C")
const RING_ANCHOR := Color("#BEC8D7")
const RING_ACCEL := Color("#FF7A1A")
const RING_ECHO := Color("#5CE1FF")
const RING_GLITCH_PINK := Color("#FF3DA8")
const RING_CREAM := Color("#F2EEE4")
const RING_BLANK := Color("#F2EEE4", 0.8)
const RING_PLATE_FILL := Color("#0C0A12", 0.95)


# --- Phase 3: the Solace Infected Tide raid screen (ported from the raid lab, L14 to L17) -------------------------------
## The daemon travel and the HOME hit (P3 STYLE_CONTRACT 1): warm HOME white, the DAMAGED amber, a dead gauge tick, the head ink, and the cream of the HOME star / its flare.
const TIDE_HOME_WHITE := Color(0.9647, 0.9451, 0.8941)
const TIDE_HOME_HIT := Color(1.0, 0.6039, 0.0)
const TIDE_TICK_DEAD := Color(0.1647, 0.1922, 0.3137)
const TIDE_HEAD_INK := Color(0.0549, 0.0314, 0.1098)
const TIDE_STAR_CREAM := Color(1.0, 0.93, 0.74)
const TIDE_FLARE_CREAM := Color(1.0, 0.97, 0.88)
## The three beam / card types: D drone, N netrunner, E enforcer.
const TIDE_TYPE_D := Color8(92, 225, 255)
const TIDE_TYPE_N := Color8(255, 64, 214)
const TIDE_TYPE_E := Color8(255, 140, 26)
## The five raid tiers (best to worst: EVADED, HOLDS, SITES LOST, DAMAGED, BREACHED).
const TIDE_EVADED := Color8(212, 255, 0)
const TIDE_HOLDS := Color8(63, 224, 176)
const TIDE_SITES_LOST := Color8(255, 176, 32)
const TIDE_DAMAGED := Color8(255, 61, 77)
const TIDE_BREACHED := Color8(255, 255, 255)
const TIDE_INK := Color8(232, 236, 250)
const TIDE_DIM := Color8(168, 178, 206)
const TIDE_LATER := Color8(128, 138, 164)
const TIDE_OFF := Color8(110, 116, 136)
const TIDE_GOLD := Color8(255, 210, 77)
const TIDE_COBALT := Color8(61, 107, 255)
const TIDE_COBALT_HOT := Color8(159, 192, 255)
const TIDE_RED := Color8(255, 61, 77)
const TIDE_GREY := Color8(120, 126, 144)
const TIDE_PANEL := Color8(9, 13, 30)
const TIDE_PANEL_GLASS := Color8(9, 13, 30, 232)
const TIDE_PANEL_HI := Color8(42, 34, 16)
const TIDE_BUTTON := Color8(14, 22, 48)
const TIDE_BUTTON_HOT := Color8(26, 40, 84)
const TIDE_BUTTON_OFF := Color8(14, 16, 24)
const TIDE_ROW := Color8(12, 18, 38)
const TIDE_ROW_HOT := Color8(30, 40, 80)
const TIDE_ROW_PRESSED := Color8(60, 48, 20)
const TIDE_EDGE := Color8(60, 72, 112)
const TIDE_EDGE_OFF := Color8(60, 64, 80)
const TIDE_WOUND := Color8(40, 42, 50)
const TIDE_HEAT := Color8(255, 122, 40)
const TIDE_YELLOW := Color8(255, 236, 60)
const TIDE_BLACK := Color8(0, 0, 0)
const TIDE_NIGHT := Color8(3, 5, 15)
## The Bloom front on the city map (a flat tint; the art-pass owns the real look).
const TIDE_INFECT_FILL := Color(1.0, 0.24, 0.66, 0.34)
const TIDE_INFECT_EDGE := Color(1.0, 0.24, 0.66, 0.8)
const TIDE_INFECT_CRACK := Color(1.0, 0.7, 0.88, 1.0)
const TIDE_FRONT_FILL := Color(1.0, 0.24, 0.66, 0.14)
const TIDE_TAKEN_FILL := Color(0.24, 0.42, 1.0, 0.28)
