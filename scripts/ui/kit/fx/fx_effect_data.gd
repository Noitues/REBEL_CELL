class_name FxEffectData
extends Resource
## ART-FX1 (FX1a): one effect of an FX event (FxEventData): what draws (a kind of the zine effect set, FxDrawKit), in
## which phase of the event it starts and for how long, and its look numbers. Read-only content (content/config/fx/).

## The phase an effect starts in: the wind-up, the impact (from the hit-stop's first frame) or the settle after it.
enum Phase { ANTICIPATION, IMPACT, SETTLE }
## Which clock an effect runs on. BODY: the event's own clock, frozen by the hit-stop (the thing that moves: a wedge's
## lunge, a sticker in flight); FREE: real time, so sparks and spray fly while the bodies hold the impact frame.
enum Clock { BODY, FREE }

## The kind (FxDrawKit.KINDS): spray_burst, pen_slash, scribble, sticker_slap, sticker_peel, bits_shatter, ink_stamp,
## paper_tear, glow_pop, lunge, poly_flash, glass_shatter (FX1b), code_bits (FX1b).
@export var kind: StringName = &""
@export var phase: Phase = Phase.IMPACT
@export var clock: Clock = Clock.FREE
## Where in its phase it starts (share of the phase, 0..1) and how long it lasts (ms, before the budget fit).
@export var start: float = 0.0
@export var length_ms: float = 100.0
## Where it sits: &"at" (the impact point), &"from" (the source), &"path" (from -> at).
@export var anchor: StringName = &"at"
## Its look: how many pieces, their size (px), how far they travel (px), the cone they fly in (deg, 360 = all round,
## aimed along from -> at), its ink and its second ink (a spray's halo, a sticker's die-cut, a tear's fibres).
@export var count: int = 0
@export var size_px: float = 0.0
@export var spread_px: float = 0.0
@export var cone_deg: float = 360.0
@export var color: Color = Palette.NO_TINT
@export var color_2: Color = Palette.NO_TINT
## The share of its life it fades out over at its end (0: it holds to the last frame, as a sticker does when bits take
## over from it).
@export var fade_share: float = 0.35
## Its easing (Tween.TransitionType / Tween.EaseType) over its life.
@export var trans: int = Tween.TRANS_QUAD
@export var ease: int = Tween.EASE_OUT
