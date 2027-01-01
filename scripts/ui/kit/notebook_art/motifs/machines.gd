extends NbMotifCategory
## NB1j: the "machines" image category: robot heads, mech masks and the mechanical small images of NB1h (gear, antenna, lightning bolt,
## cyber eye). Painters live in NbMotifArt / NbMotifSmall.


func _init() -> void:
	id = &"machines"
	display_name = "Machines"
	words = ["RIGGER", "TURRET", "SAPPER", "MAINFRAME", "OVERCLOCK", "SERVO", "HEAVY METAL", "CHROME", "BREAKER", "SURGE", "TORQUE", "IRON WILL"]
	add_type(&"robot", Tier.HERO | Tier.MID)
	add_type(&"mech", Tier.HERO | Tier.MID)
	add_type(&"gear", Tier.MID | Tier.SMALL)
	add_type(&"antenna", Tier.MID | Tier.SMALL, false)
	add_type(&"bolt", Tier.MID | Tier.SMALL)
	add_type(&"eye", Tier.MID | Tier.SMALL)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"robot":
			NbMotifArt.robot(p, col, col2, key)
		&"mech":
			NbMotifArt.mech(p, col, col2, key)
		&"gear":
			NbMotifSmall.gear(p, col, col2, key)
		&"antenna":
			NbMotifSmall.antenna(p, col, col2, key)
		&"bolt":
			NbMotifSmall.bolt(p, col, col2, key)
		_:
			NbMotifSmall.eye(p, col, col2, key)
