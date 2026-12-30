class_name FightLook
extends RefCounted
## PLACEHOLDER look of the stand-in fight (docs/storyboards/transitions/group_fight.md): every colour and size of it, and nothing else.
## Swap this file and FightParts for the real look; the take, the ring and the screen know neither.

const PLACEHOLDER := true
## Ours by kind (sprayed), theirs all one dark print with a thin rim of the corporation.
const OURS := {"attack": Color(0.86, 0.27, 0.24), "defend": Color(0.2, 0.62, 0.76), "heal": Color(0.3, 0.64, 0.33), "status": Color(0.55, 0.36, 0.8)}
const EDGE := Palette.PAPER
const OURS_INK := Palette.INK
const THEIRS := Color(0.09, 0.15, 0.17)
const THEIRS_RIM := Color(0.25, 0.62, 0.6)
const THEIRS_INK := Color(0.8, 0.92, 0.9)
const HUB := Color(0.03, 0.03, 0.05)
const HARM := Palette.PENCIL_THREAT
const HELP := Palette.NET_CYAN
const GAIN := Palette.GAIN
const PLAN := Palette.PENCIL_PLAN
const VIRUS := Palette.CELL_ACID
const JAM := Palette.NEON_VIOLET
const ZONE := Color(0.03, 0.04, 0.07, 0.86)
const PAPER := Palette.PAPER
const PINK := Palette.CELL_PINK

## The ring's face is drawn 1000 x 1000 and stands 462 px high on the screen: 65 here is 30 px there.
const OUTER := 484.0
const INNER := 236.0
const HUB_R := 164.0
const SIGN := 27.0
const AMOUNT := 50
const HEALTH := 66
const CHIP := 34
