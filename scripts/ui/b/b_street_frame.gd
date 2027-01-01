class_name BStreetFrame
extends GlassPanel
## SC5d: the framed glass of the netrun street HUD. CO1: its drawing is now the kit's GlassPanel (cut corners, header tab,
## inner glow, optional bevel), shared by every screen; this class keeps the street's constructor (BStreetLook sets the margins).


func _init(p_fill: Color = Palette.NIGHT_SKY, p_edge: Color = Palette.TEXT_HI, p_bevel: bool = false, p_tab: bool = true) -> void:
	super(p_fill, p_edge, p_bevel, p_tab)
