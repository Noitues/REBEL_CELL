class_name RaidFactsLook
extends Control
## The after-action report in the raid look (set 7: the report stays corp paper, kept as a document; every line at 16
## px cap or more): the paper behind the `FactsPanel` seam's lines (BRaidFacts.rows, restyled to the mono type on
## paper by the skin), the corp letterhead, AFTER-ACTION REPORT, the CLASSIFIED stamp in corp teal (a held raid is never
## red), the footer, and the yellow HELD sticker when the raid was held. The Cell's pencil on it (RaidLookMarks.
## report_marks) is laid by the skin on the screen's pencil layer. The panel's content margins hold the paper's
## margin and letterhead, so the paper draws past this control's own rect. View only.

const NODE_NAME := "ReportPaper"

var look: RaidLook = RaidLook.shared()
## The raid's corp (S8e seam: BRaidView.raid_corp, set by the skin; "" = the look's default unit_corp).
var corp: String = ""
var deface: DefaceLook = DefaceLook.shared()
## The raid was held (the HELD sticker shows).
var held: bool = false


func _ready() -> void:
	name = NODE_NAME
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The panel style that leaves room for the paper's margin, letterhead and footer.
static func panel_style(p_look: RaidLook) -> StyleBoxEmpty:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = p_look.report_margin
	sb.content_margin_right = p_look.report_margin
	sb.content_margin_top = p_look.letterhead_h
	sb.content_margin_bottom = p_look.footer_h + p_look.report_margin
	return sb


## The paper's rect (local px: the panel's whole rect).
func paper_rect() -> Rect2:
	var m := Vector2(look.report_margin, look.letterhead_h)
	return Rect2(-m, size + m + Vector2(look.report_margin, look.footer_h + look.report_margin))


func _draw() -> void:
	var r: Rect2 = paper_rect()
	var sh := Rect2(r.position + DefaceDraw.SHADOW_OFFSET * 2.0, r.size)
	draw_rect(sh, Color(Palette.CLEAR, DefaceDraw.SHADOW_ALPHA))
	draw_rect(r, look.paper)
	var fd: Font = Palette.display()
	var fm: Font = Palette.mono()
	var x: float = r.position.x + look.report_margin
	var y: float = r.position.y + look.report_margin + fd.get_ascent(look.title_px) * 0.8
	var cw: float = fd.get_string_size(tr(corp_id().to_upper()), HORIZONTAL_ALIGNMENT_LEFT, -1, look.title_px).x
	draw_string(fd, Vector2(x, y), tr(corp_id().to_upper()), HORIZONTAL_ALIGNMENT_LEFT, -1, look.title_px, look.seal)
	draw_string(fm, Vector2(x + cw + look.report_margin * 0.5, y), tr("Field Operations"), HORIZONTAL_ALIGNMENT_LEFT, -1, look.doc_px, look.seal)
	draw_line(Vector2(x, y + 8.0), Vector2(r.end.x - look.report_margin, y + 8.0), look.seal, 2.0)
	var ty: float = y + 8.0 + fd.get_ascent(look.head_px) + 6.0
	var title: String = tr("AFTER-ACTION REPORT")
	draw_string(fd, Vector2(x, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, look.head_px, look.paper_ink)
	# CLASSIFIED, stamped in corp teal over the title's end.
	var st: String = tr("CLASSIFIED")
	var sw: float = fd.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, look.head_px).x
	var sp := Vector2(r.end.x - look.report_margin - sw - 10.0, ty)
	draw_set_transform(sp, deg_to_rad(look.stamp_tilt_deg), Vector2.ONE)
	draw_rect(Rect2(Vector2(-6.0, -look.head_px * 1.05), Vector2(sw + 12.0, look.head_px * 1.35)), look.classified, false, 2.5)
	draw_string(fd, Vector2.ZERO, st, HORIZONTAL_ALIGNMENT_LEFT, -1, look.head_px, look.classified)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(fm, Vector2(x, r.end.y - look.report_margin * 0.6), tr("INTERNAL · PAGE 1 OF 1"), HORIZONTAL_ALIGNMENT_LEFT, -1, look.doc_px,
		look.paper_faint)
	if held:
		DefaceDraw.word_sticker(self, held_at(), tr("HELD"), look.held_sticker, look.title_px, look.held_tilt_deg, deface)


## Where the HELD sticker centres (local px): in the footer band under the report's lines (between this control's
## bottom, where the lines and the relic chips end, and the paper's), at the paper's right; it sat on the lines' bottom
## edge, half under the relic chips.
func held_at() -> Vector2:
	var r: Rect2 = paper_rect()
	var x: float = r.end.x - look.report_margin * 2.0 - DefaceDraw.word_body(tr("HELD"), look.title_px).x * 0.5
	return Vector2(x, (size.y + r.end.y) * 0.5)


## The HELD sticker's bound (local px): its body turned by the tilt, grown by its die-cut.
func held_rect() -> Rect2:
	var body: Vector2 = DefaceDraw.word_body(tr("HELD"), look.title_px)
	var t: float = deg_to_rad(look.held_tilt_deg)
	var c: float = absf(cos(t))
	var sn: float = absf(sin(t))
	var half := Vector2(body.x * c + body.y * sn, body.x * sn + body.y * c) * 0.5
	return Rect2(held_at() - half, half * 2.0).grow(deface.die_cut_for(look.title_px))


## The corp this look draws: the raid's (`corp`), else the look's default.
func corp_id() -> String:
	return corp if corp != "" else look.unit_corp
