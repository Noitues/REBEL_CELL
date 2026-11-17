class_name BEndLook
extends Resource
## Campaign B end screen (ART_CANDIDATES 3.8: D1, the corp file-folder memo, ART CALL 47; art-pass
## `docs/concepts/solace_endscreens/v2/`, slot B "survey map"): the look BEndScreen lays its folder out with. View-side
## only, like DefaceLook: read-only content at `content/config/b_end_look.tres`; a view never writes it. Rects are in
## board px (the board is `board`, scaled to fit the screen); colours are the folder's inks. The folder's arrival is
## the transitions storyboard v4 T11 (lost) / T12 (won): it drops `drop_px` from above, tilting `tilt_from` to
## `tilt_to` degrees, ease-out cubic; the stamp lands and the verbs arm after it; reduced motion cross-fades.

const PATH := "res://content/config/b_end_look.tres"

@export_group("Board")
@export var board: Vector2 = Vector2(1280, 720)
@export var desk: Color = Palette.NO_TINT
## Critic end r1: the desk under the folder: a vignette darkening to `desk_vignette` at the corners (its clear centre a
## share of the board), and a fine grain at `desk_grain` alpha (the noise's seed and frequency).
@export var desk_vignette: Color = Palette.NO_TINT
@export var desk_vignette_clear: float = 0.35
@export var desk_grain: float = 0.0
@export var desk_grain_seed: int = 7
@export var desk_grain_freq: float = 0.5

@export_group("Folder")
## The open folder (both pages), its tab and the hazard strip under the tab; the spine's x and its shadow.
@export var folder_rect: Rect2 = Rect2()
@export var tab_rect: Rect2 = Rect2()
@export var strip_height: float = 10.0
@export var strip_step: float = 18.0
@export var spine_x: float = 640.0
@export var spine_shadow: Color = Palette.NO_TINT
@export var spine_px: float = 10.0
@export var manila_path: String = ""
@export var manila_edge: Color = Palette.NO_TINT

@export_group("Survey print")
## The print (slot B, the survey map): its rect and tilt, the picture's inset in the white stock, the picture per
## corporation (its HQ at night; `picture_fallback` for a corporation with no HQ art), the survey wash (won / lost),
## the survey grid's ink and step, and the caption band under the picture.
@export var survey_rect: Rect2 = Rect2()
@export var survey_tilt: float = 0.0
@export var survey_inset: float = 12.0
@export var survey_caption_h: float = 30.0
@export var stock_path: String = ""
@export var picture_by_corp: Dictionary = {}
@export var picture_fallback: String = ""
@export var wash_won: Color = Palette.NO_TINT
@export var wash_lost: Color = Palette.NO_TINT
@export var grid_ink: Color = Palette.NO_TINT
@export var grid_step: float = 40.0
## The title block in the print's corner (size, px).
@export var title_block: Vector2 = Vector2(170, 34)
## A claimed site's pencil loop (radii, px) and the Corp HQ's (hero) loop.
@export var site_loop: Vector2 = Vector2(13, 11)
@export var hq_loop: Vector2 = Vector2(20, 17)

@export_group("Papers")
## The operatives' log, the routing slip and its stamp (centre), the memo, the auditor's post-it (top left) and the
## memo's big stamp (centre); each with its tilt (degrees).
@export var log_rect: Rect2 = Rect2()
@export var log_tilt: float = 0.0
@export var log_row_h: float = 24.0
@export var slip_rect: Rect2 = Rect2()
@export var slip_tilt: float = 0.0
@export var slip_stock: Color = Palette.NO_TINT
@export var slip_head: Color = Palette.NO_TINT
@export var slip_initials: PackedStringArray = PackedStringArray()
@export var slip_stamp_at: Vector2 = Vector2.ZERO
@export var slip_stamp_tilt: float = 0.0
@export var memo_rect: Rect2 = Rect2()
@export var memo_tilt: float = 0.0
@export var memo_caption_w: float = 200.0
@export var memo_value_w: float = 290.0
@export var note_at: Vector2 = Vector2.ZERO
@export var note_tilt: float = 0.0
@export var stamp_at: Vector2 = Vector2.ZERO
@export var stamp_tilt: float = 0.0
## The verbs' row (seed, NEW CAMPAIGN, SAME SEED AGAIN, MAIN MENU), right-aligned in this rect.
@export var verbs_rect: Rect2 = Rect2()
## Critic end r1: the verbs' type step (plate-sized stickers), the seed field's width and the memo paper's speckle (a
## share of the corp paper's toner speckle).
## verb_step is the UiTheme.TITLE step (22) as a plain int: a UiTheme reference here pulls in the Settings
## autoload, which the content tools (-s: schema_smoke, validate_content) do not have.
@export var verb_step: int = 22
@export var seed_w: float = 120.0
@export var memo_speckle: float = 1.0

@export_group("Inks")
@export var ink: Color = Palette.NO_TINT
@export var ink_soft: Color = Palette.NO_TINT
@export var red: Color = Palette.NO_TINT
@export var routed: Color = Palette.NO_TINT
@export var filed: Color = Palette.NO_TINT
## The corporation's hue on the letterhead, tab crest and hazard strip (by display name), and the hue of one with none.
@export var corp_hues: Dictionary = {}
@export var corp_hue_fallback: Color = Palette.NO_TINT
## Critic end r1: the letterhead's ink per corporation (the corp's house colour, not the runner-lime hazard hue); a
## corporation with none letters in its hue.
@export var letter_hues: Dictionary = {}

@export_group("Dossier (T11)")
## SC3b, the campaign-loss dossier (screens_b107 `loss_printout.png`, the folder; the survey print keeps survey_rect, the
## memo memo_rect): the sample log's rect and tilt (it takes the slip's place too), the FILED stamp on the print's corner
## and its tilt, the log's post-it and its tilt, the memo's TARGET ACQUIRED stamp and its tilt, the summary's row stripe.
@export var dossier_log_rect: Rect2 = Rect2()
@export var dossier_log_tilt: float = 0.0
@export var dossier_filed_at: Vector2 = Vector2.ZERO
@export var dossier_filed_tilt: float = 0.0
@export var dossier_note_at: Vector2 = Vector2.ZERO
@export var dossier_note_tilt: float = 0.0
@export var dossier_stamp_at: Vector2 = Vector2.ZERO
@export var dossier_stamp_tilt: float = 0.0
@export var dossier_stripe: Color = Palette.NO_TINT

@export_group("Arrival")
## T11 / T12: the drop (px above its rest), the tilt it starts at and rests at (degrees), the drop's seconds, when the
## stamp lands and the verbs arm (seconds from the drop's start), won / lost; the reduced-motion cross-fade.
@export var drop_px: float = 140.0
@export var tilt_from: float = -4.0
@export var tilt_to: float = -2.0
@export var drop_s_won: float = 0.9
@export var drop_s_lost: float = 0.5
@export var stamp_s_won: float = 0.5
@export var stamp_s_lost: float = 0.8
@export var arm_s_won: float = 0.9
@export var arm_s_lost: float = 1.2
@export var fade_s: float = 0.25
## Critic end r1: the survey photo develops: the print stock shows (no wash) until the still is taken, then the picture
## and its wash fade in over `develop_s`.
@export var develop_s: float = 0.6

static var _shared: BEndLook = null


## The shared look (loaded once).
static func shared() -> BEndLook:
	if _shared == null:
		_shared = load(PATH) as BEndLook
	return _shared


## The hue of corporation `corp` (its display name).
func hue_of(corp: String) -> Color:
	return corp_hues.get(corp, corp_hue_fallback)


## The letterhead ink of corporation `corp` (its display name).
func letter_hue(corp: String) -> Color:
	return letter_hues.get(corp, hue_of(corp))


## The survey picture of corporation `corp` (a res:// path).
func picture_of(corp: String) -> String:
	return String(picture_by_corp.get(corp, picture_fallback))
