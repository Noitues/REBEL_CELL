class_name DefaceLook
extends Resource
## The Deface v3 look of the Takeover fight (TAKEOVER_PORT_SPEC, art-pass 2026-11-15; v3 plates): the colours,
## sizes and view timings the fight view (b_fight_view.gd) draws its seams with. View-side only, like HeatGaugeLook:
## read-only content at `content/config/deface_look.tres`; a view never writes it. Kit timings that already exist
## (pencil write-on / wipe, sticker slap, temporary label) stay in `ui_motion.tres` and are read through Motion.

const PATH := "res://content/config/deface_look.tres"

@export_group("Wheel")
## Your wedge is a vinyl sticker (pale face, halftone dots, white die-cut, ink keyline); the corp's is enamel.
@export var vinyl_ours: Color = Palette.NO_TINT
@export var vinyl_dot: Color = Palette.NO_TINT
@export var enamel_corp: Color = Palette.NO_TINT
@export var enamel_bevel: Color = Palette.NO_TINT
@export var enamel_rim: Color = Palette.NO_TINT
## The corp's seal: the enamel lid over a wedge (marked SEALED) and its wall: a steel bar on the boundary.
@export var enamel_lid: Color = Palette.NO_TINT
@export var enamel_steel: Color = Palette.NO_TINT
@export var steel_px: float = 9.0
## Halftone dots on your wedges: spacing and radius (px).
@export var dot_step: float = 14.0
@export var dot_px: float = 1.6
## The die-cut white and the ink keyline of every sticker; the keyline's width (px).
@export var die_cut: Color = Palette.NO_TINT
@export var keyline: Color = Palette.NO_TINT
@export var keyline_px: float = 2.0
## The engraved integrity on corp enamel and the ink integrity on your vinyl.
@export var engraved: Color = Palette.NO_TINT
@export var ink_on_vinyl: Color = Palette.NO_TINT

@export_group("Stickers")
## Bible 2.9: the die-cut border is this share of the lettering size, at most `die_cut_max` px.
@export var die_cut_share: float = 0.14
@export var die_cut_max: float = 12.0
## A status sticker's lettering (Anton px) and how far in from the rim it sits (px).
@export var status_px: int = 14
@export var status_inset: float = 20.0
## Status stickers in their family's colour (status id -> colour); a status not listed takes the side's colour.
@export var status_colors: Dictionary = {}
@export var status_buff: Color = Palette.NO_TINT
@export var status_debuff: Color = Palette.NO_TINT
## How a status's pencil value is written, per duration rule ("stacks" = x2, "turns" = 1 turn, "none" = no pencil),
## and per status id where the rule alone does not say (TRACED has no count).
@export var value_modes: Dictionary = {}
@export var value_mode_ids: Dictionary = {}
## The pencil value sits this far beside its sticker (px, along the rim).
@export var value_gap: float = 8.0
## Your wall: a sticker plank on the boundary (length, thickness px).
@export var plank_size: Vector2 = Vector2(64.0, 14.0)
@export var plank_color: Color = Palette.NO_TINT
## The resting tilt range of the stickers on the glass (deg, ±).
@export var tilt_max_deg: float = 8.0
## Gloss band alpha and share of the face it covers.
@export var gloss_alpha: float = 0.22
@export var gloss_share: float = 0.38

@export_group("Programs")
## A program sticker's die-cut silhouette per card kind (burst, shield, bomb, wriggle, spin, tag) and its colour.
@export var kind_shapes: Dictionary = {}
@export var kind_colors: Dictionary = {}
@export var kind_default: Color = Palette.NO_TINT
## The type plate: teal for a program you aim at a segment, lilac for one you don't.
@export var plate_aimed: Color = Palette.NO_TINT
@export var plate_free: Color = Palette.NO_TINT
## The yellow cost dot (RAM), grey when it cannot be paid; the dot's radius (px).
@export var cost_dot: Color = Palette.NO_TINT
@export var cost_dot_off: Color = Palette.NO_TINT
@export var cost_dot_px: float = 13.0
## Lettering: the name (Anton px), the plate word, the key chip (mono px).
@export var name_px: int = 22
@export var plate_px: int = 12
@export var key_px: int = 12
## Can't use: greyscale vinyl at this alpha (bible DISABLED: 80 %).
@export var disabled_alpha: float = 0.8
## The held sticker's place (top right of the wheel, NOTES call 5), its lift (px) and peel curl (share of size).
@export var held_at: Vector2 = Vector2(850, 96)
@export var held_lift: float = 8.0
@export var peel_curl: float = 0.22
## PTH1 CB10: the dog-ear a hovered sticker's corner shows (a share of its height, StickerCorner); the peel (CB11) opens it
## from here to `peel_curl`.
@export var hover_curl: float = 0.1
## PTH1 CB4: the grease-pen circle round the hub (a play with no aimed segment) sits this far inside the hub's radius (px).
@export var hub_circle_inset: float = 6.0
## PTK2 UP1: the "UPGRADE" tag on an upgraded sticker: yellow with black text, `upgrade_tag_px` lettering, `upgrade_tag_pad` px round
## it, turned `upgrade_tag_deg` (down to the right); its left end sits `upgrade_tag_from` of the name's width in from the name's left,
## `upgrade_tag_off` nudges it from there (px).
@export var upgrade_tag_px: int = 12
@export var upgrade_tag_pad: Vector2 = Vector2(5.0, 2.0)
@export var upgrade_tag_deg: float = 14.0
@export var upgrade_tag_from: float = 0.62
@export var upgrade_tag_off: Vector2 = Vector2(0.0, -3.0)
@export var upgrade_tag_color: Color = Palette.UPGRADE_TAG_YELLOW
## Idle bob (px) and its period (s).
@export var bob_px: float = 2.0
@export var bob_period: float = 2.4
## Slap squash (bible 3.18.5: 1.13 / 0.86).
@export var slap_squash: Vector2 = Vector2(1.13, 0.86)

@export_group("Pencil")
## Pencil steps (UiTheme step values LABEL 18, CAPTION 12, HEADING 30, as plain ints so the content tools load this
## without the autoloads): marks on the wedges, numbers in circles, the big words (TAKEN, OURS NOW).
@export var pencil_step: int = 18
@export var pencil_num_step: int = 12
## PTO1 PN1: a sticker's cost is the number alone in cobalt grease pen (31, 79, 191), this size (a UiTheme step), no circle.
@export var cost_pen_step: int = 30
@export var cost_pen_color: Color = Palette.COST_PEN_COBALT
## PTK2 CR1: a credit cost is red grease pen with this prefix in front ("$3"); "$0" is free.
@export var credit_pen_color: Color = Palette.PENCIL_THREAT
@export var credit_prefix: String = "$"
@export var pencil_big_step: int = 30
## The forecast mark sits this far out from the wedge's middle (px), its arrow this long (px).
@export var mark_radius: float = 0.0
@export var mark_arrow_px: float = 18.0
## Loops: a legal wedge, a WORM pick (1 = the picked target, heavier), the illegal circle-and-slash (radii px).
@export var loop_radius: float = 30.0
## A refused hover dims the legal loops to this share of the pencil alpha (critic fight r1).
@export var loop_refused_alpha: float = 0.4
@export var pick_radius: float = 34.0
@export var slash_radius: float = 34.0
## Resolution numbers in a pencil circle (radius px) and the stagger between stacked circles (px).
@export var step_circle_px: float = 16.0
@export var step_stagger: float = 22.0
## The win ring round the wheel (px out from the rim).
@export var win_ring_pad: float = 26.0

@export_group("Hover pen")
## PTC1 CY4 / NR2: a hovered map node or street room gets a hand loop, its word written beside it and a pen arrow from the word
## to the loop (BHoverPen). The word's pencil step, the gap (px) between loop and word, the arrow's head (px) and its bend (share
## of its length), the loop's pad (px) over the marker's own radius, the inset (px) the word keeps from the frame's edge.
@export var hover_word_step: int = 27  # PTN1 NR17: was 18, 50 % bigger
@export var hover_gap_px: float = 38.0
@export var hover_head_px: float = 11.0
@export var hover_bend: float = 0.18
@export var hover_loop_pad_px: float = 10.0
@export var hover_edge_px: float = 16.0
@export var hover_seed: int = 41

@export_group("Forecast")
## PTF1 CB14: the hover forecast's marks. Order "#N" sits this far outside the rim (px); the arrow head's length (px) and
## spread (deg); the struck current value's line (half length px, its drop from the number's middle px) and the final
## value's offset from it (px, outward along the wedge); the cross-hatch's line step (px), slant (px across the wedge's
## width the line climbs) and inset from the wedge's edge (px); the pencil width share of hatch lines.
@export var fc_order_gap: float = 22.0
## The effect words sit this far out from the rim (px), `fc_word_row` more per extra row, never above `fc_word_top` (y px);
## an arrow starts this far out from its acting wedge's rim (px).
@export var fc_word_gap: float = 46.0
@export var fc_word_row: float = 24.0
@export var fc_word_top: float = 14.0
@export var fc_arrow_start: float = 8.0
@export var fc_arrow_head_px: float = 11.0
@export var fc_arrow_head_deg: float = 28.0
@export var fc_strike_half: float = 17.0
@export var fc_strike_drop: float = -9.0
@export var fc_final_out: float = 32.0
## PTK1 CB30: a damage / heal is written beside the wedge's number at `fc_value_step` (the wedge value's own step), `fc_value_dx`
## px out from the number's edge, `fc_value_row` px down per extra mark; the number's centre is `fc_num_center` off the numeral's
## anchor. An arrow keeps `fc_icon_gap` px from its source icon and `fc_num_gap` px from the number. BLOCK words ("BLOCK x3") sit
## at `fc_block_r` px from the hub at step `fc_block_step`, the blue line stopping at `fc_block_gap_share` of the word's half
## width; status words (outside the rim) are written at `fc_status_step`.
@export var fc_value_step: int = 30
@export var fc_value_dx: float = 26.0
@export var fc_value_row: float = 34.0
@export var fc_num_center: Vector2 = Vector2(0.0, -4.0)
@export var fc_icon_gap: float = 18.0
@export var fc_num_gap: float = 30.0
@export var fc_block_r: float = 134.0
@export var fc_block_step: int = 18
@export var fc_block_gap_share: float = 1.1
@export var fc_status_step: int = 24
## SEND IT's hover: a lost wedge's red X is `2 x fc_x_half` px square on the wedge's middle; a gained wedge's green circle has
## these radii (px).
@export var fc_x_half: float = 46.0
@export var fc_circle_radii: Vector2 = Vector2(54.0, 66.0)
## PTK2 FC7 / FC5: a lost wedge's red X runs corner to opposite corner of the wedge, pulled in `fc_x_inset` (x = px radially, y = deg
## along the arc); a gained wedge's green oval is the smallest ellipse over the wedge's outline, grown by `fc_oval_pad` (a share).
## SEND IT writes the wedge's change ("-2") beside its number and strikes it, in the strike's `fc_strike_pad` px of overshoot.
@export var fc_x_inset: Vector2 = Vector2(6.0, 1.5)
@export var fc_oval_pad: float = 0.1
@export var fc_strike_pad: float = 5.0
## PTK2 FC2: the BLOCK word sits `fc_block_off` px off its line (above it); the wedge name's centre is `fc_name_center` off the number's
## anchor; the arrow stops `fc_name_gap` px short of the name's edge.
@export var fc_block_off: float = 18.0
@export var fc_name_center: Vector2 = Vector2(0.0, 20.0)
@export var fc_name_gap: float = 8.0

@export_group("Board")
## Critic fight r1: the street behind the board, blurred and dimmed to this alpha (GlassScrim) so the board owns the
## frame; the Hud card's and the rig plaques' glass alpha.
@export var backdrop_dim: float = 0.78
## PCN2: the same, for a fight entered from a street room: lighter dim and blur so the room reads behind the wheel on the right.
@export var room_backdrop_dim: float = 0.3
@export var room_backdrop_blur_px: float = 2.0
@export var glass_alpha: float = 0.94
## The wedge pictogram (px across, its distance out from the inner ring), the rim notch spacing (deg), the armed tick
## (share of a wedge's arc, px in from the rim, stroke px).
@export var glyph_px: float = 26.0
@export var glyph_in: float = 20.0
@export var rim_notch_deg: float = 3.0
@export var armed_tick_share: float = 0.6
@export var armed_tick_in: float = 10.0
@export var armed_tick_px: float = 5.0
## PRP1 (CB22): the two action icons of one of your wedges. The action that will fire is drawn big (`glyph_big_scale` x the
## pictogram, at `glyph_in`), the other small and gray (`glyph_small_scale`, `glyph_small_out` px further out, `glyph_gray`); a
## pointed wedge shows the empowered one big (its glyph with the multiplier beside it). A wedge acting this round is outlined
## (`acting_outline` color, `acting_outline_px` stroke, grown `acting_outline_grow` px past the wedge).
@export var glyph_big_scale: float = 1.3
@export var glyph_small_scale: float = 0.55
@export var glyph_small_out: float = 40.0
@export var glyph_gray: Color = Palette.TEXT_LO
@export var acting_outline: Color = Palette.CELL_PINK
@export var acting_outline_px: float = 5.0
@export var acting_outline_grow: float = 5.0

@export_group("Replay")
## The COMMIT replay: seconds per played step; the corp-teal 0/1 bits round the rim (count, glyph px range, the
## white-hot flash at decode).
@export var replay_step_s: float = 0.7
@export var bits_color: Color = Palette.NO_TINT
@export var bits_count: int = 14
@export var bits_px: Vector2i = Vector2i(19, 25)
@export var bits_hot_s: float = 0.08

@export_group("Hub")
## PTS1 CB19: the hub's twin rings (run health outer, RAM inner): their radii (px, to the ring's middle), width (px) and the
## gap between ticks (deg).
@export var hub_health_r: float = 62.0
@export var hub_ram_r: float = 41.0
## PTK1 CB31: the rings are wider (px); the RAM ring's ticks have clearer gaps (deg) and leave `hub_ram_reserve_deg` free at the
## right-middle for "now/max"; the integrity ring's right-most `hub_text_ticks` ticks are written over with "now/max". That text's
## type step and baseline share; the centre turn number's type step and baseline share (of its px).
@export var hub_health_px: float = 13.0
@export var hub_ram_px: float = 13.0
@export var hub_ram_gap_deg: float = 9.0
@export var hub_ram_reserve_deg: float = 50.0
@export var hub_text_ticks: int = 3
## PTK2 FC6: the texts read left to right: the integrity text sits at this angle on its ring (deg, clockwise from the right: -90 =
## the top), the RAM text and its free gap at `hub_ram_text_deg` (90 = the bottom).
@export var hub_health_text_deg: float = -90.0
@export var hub_ram_text_deg: float = 90.0
@export var hub_text_step: int = 12
@export var hub_text_drop: float = 0.34
@export var hub_turn_step: int = 30
@export var hub_turn_drop: float = 0.36
@export var hub_ring_gap_deg: float = 3.0

@export_group("Stamps")
## The win stamp (yellow vinyl on the hub) and the loss stamp, Anton px.
@export var stamp_px: int = 34
@export var stamp_win: Color = Palette.NO_TINT
@export var stamp_loss: Color = Palette.NO_TINT


static var _shared: DefaceLook = null


## The shipped look (loaded once; read-only).
static func shared() -> DefaceLook:
	if _shared == null:
		_shared = load(PATH) as DefaceLook
	return _shared


## The sticker colour of status `id` on side `side` ("buff" / "debuff").
func status_color(id: String, side: String) -> Color:
	if status_colors.has(id):
		return status_colors[id]
	return status_debuff if side == "debuff" else status_buff


## How status `id` with duration rule `rule` writes its value: "stacks", "turns" or "none".
func value_mode(id: String, rule: String) -> String:
	if value_mode_ids.has(id):
		return String(value_mode_ids[id])
	return String(value_modes.get(rule, "stacks"))


## The silhouette of a program of card kind `kind`.
func kind_shape(kind: String) -> String:
	return String(kind_shapes.get(kind, "tag"))


## The vinyl colour of a program of card kind `kind`.
func kind_color(kind: String) -> Color:
	return kind_colors.get(kind, kind_default)


## The die-cut border (px) round lettering of `px`.
func die_cut_for(px: float) -> float:
	return minf(px * die_cut_share, die_cut_max)
