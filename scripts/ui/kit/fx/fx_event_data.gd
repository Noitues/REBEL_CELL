class_name FxEventData
extends Resource
## ART-FX1 (FX1a): one combat FX event (attack, hit, shield, shatter, card play): its three phases (anticipation,
## impact, settle, ms) with their easing, the hit-stop between anticipation and impact (ms), the screen shake from the
## impact (px, Hz, decay per second) and its effects. FxKit fits the whole into the step it plays in (`budget_motion`,
## the ui_motion entry whose seconds the SEND IT step or the card play already takes) and never lengthens it; its
## tier (FxTierData by id: fx_whisper / fx_beat / fx_punch / fx_moment) caps its length, hit-stop, shake and debris.

@export var id: StringName = &""
## The ui_motion entry whose seconds are this event's budget (psa1_attack, psa1_hit, ...).
@export var budget_motion: StringName = &""
## FX1b: the ui_motion entry whose amplitude is the share of the budget the event's free effects (bits) may run on
## past its end, into the next beat (psa1_overlap; empty: none). The step itself is never longer.
@export var overlap_motion: StringName = &""
## The weight tier (FxConfigData.tiers, by id).
@export var tier: StringName = &"fx_beat"
@export var anticipation_ms: float = 0.0
@export var hitstop_ms: float = 0.0
@export var impact_ms: float = 0.0
@export var settle_ms: float = 0.0
## Each phase's easing (Tween.TransitionType, Tween.EaseType) for the bodies that move through it.
@export var anticipation_trans: int = Tween.TRANS_QUAD
@export var anticipation_ease: int = Tween.EASE_IN
@export var impact_trans: int = Tween.TRANS_EXPO
@export var impact_ease: int = Tween.EASE_OUT
@export var settle_trans: int = Tween.TRANS_BACK
@export var settle_ease: int = Tween.EASE_OUT
## The screen shake from the impact: peak px (held to the tier), frequency (Hz) and decay (per second, exponential).
@export var shake_px: float = 0.0
@export var shake_hz: float = 0.0
@export var shake_decay: float = 0.0
## The body (a lunging wedge, a sticker in flight): how far it winds back (px) and reaches at the contact (px, or the
## sticker's lift as a share of its size), the share of the anticipation it spends striking (the rest winds up), and
## how far the impact pushes it on past the contact (px, or the sticker's squash as a share).
@export var windup_px: float = 0.0
@export var reach_px: float = 0.0
@export var strike_share: float = 0.4
@export var knock: float = 0.0
@export var effects: Array[FxEffectData] = []


## The event's natural length (s): anticipation + hit-stop + impact + settle.
func natural_s() -> float:
	return (anticipation_ms + hitstop_ms + impact_ms + settle_ms) / 1000.0
