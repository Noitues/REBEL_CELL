class_name FightLook
extends RefCounted
## The look of the fight as its plates have it (docs/storyboards/plates/fight_*.jpg): every colour and size of it, and nothing else.
## Swap this file, FightParts, FightPapers and look/ for the real screen's; the take, the ring and the screen know none of them.

## By kind: attack, defend, heal, status, null (ART: a wedge that does nothing).
const KINDS: Array[String] = ["attack", "defend", "heal", "status", "null"]
const SHORT := {"attack": "ATK", "defend": "DEF", "heal": "HEAL", "status": "STS", "null": "NULL"}
const PAINT: Array[Color] = [Color("#F42C5C"), Color("#1FC3EE"), Color("#2FE288"), Color("#A24DF8"), Color("#7C7494")]
const BLEND: Array[Color] = [Color("#FF8A36"), Color("#5C7CFF"), Color("#B6F04A"), Color("#5B86FF"), Color("#A9A2BE")]
const THEIRS: Array[Color] = [Color("#FF2B55"), Color("#1FE0FF"), Color("#36F29A"), Color("#A24DF8"), Color("#8A95A2")]
const PLATE := Color("#0A1218")
const WIRE := Color("#2FA9CC")
const DEAD := Color("#8A95A2")
const INK := Color("#08080C")
const PAPER := Color("#F3EDE0")
const WHITE := Color("#FFFFFF")
const MUTED := Color("#7E8896")

const OURS := Color("#FFAE1E") ## pen, score, SEND IT
const CORP := Color("#2CC4EA") ## pen and score of the corporation
const HARM := Color("#FF2B48")
const HARM_DARK := Color("#2A0A12")
const VIRUS := Color("#A24DF8")
const PANEL := Color("#170F1C")
const TITLE := Color("#CFE0E4")
const TAPE := Color("#EFE3B4")
const DOC := Color("#EAE7DF")
const DOC_INK := Color("#1B1E28")
const DOC_GREY := Color("#7C808A")
const BACK := Color(0.0, 0.0, 0.0, 0.72) ## what pen lies on
## The stickers on the rim: what a card has put on its wedge.
const TAGS := {"AMP": Color("#FF6A3C"), "RANGE": Color("#C6F03A"), "OVERCLOCK": Color("#FFAE1E"), "FOLLOWUP": Color("#FFE04A"), "VIRUS": Color("#A24DF8")}
const TAG_WORDS := {"RANGE": "RNG", "OVERCLOCK": "×2", "FOLLOWUP": "LATE", "VIRUS": "VIR"}

## The ring's face is drawn 1000 x 1000 and stands 500 px high on the screen. Places on a wedge: radius, degrees from its middle.
const OUTER := 484.0
const INNER := 200.0
const SIGN := Vector2(395.0, -3.6)
const AMOUNT := Vector2(376.0, 9.0)
const HEALTH := Vector2(240.0, -4.0)
const AFTER := Vector2(246.0, 9.0)
const CHIPS := Vector2(302.0, 1.0)
const LABEL := Vector2(443.0, 9.8)
const VERDICT := Vector2(330.0, 0.0)
const AMOUNT_PX := 88
const HEALTH_PX := 62
