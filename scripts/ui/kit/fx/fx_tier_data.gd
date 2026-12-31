class_name FxTierData
extends Resource
## ART-FX1: one weight tier of the animation philosophy (docs/handoff/art_fx1/ANIMATION_PHILOSOPHY.md, approved
## 2026-11-28: Whisper, Beat, Punch, Moment). FX1b: each maps onto a VfxTier (Whisper T1, Beat T2, Punch T3, Moment T4)
## and the shake / hit-stop caps and the screen-wide rule are VfxTier's (the one place caps live); this keeps the
## kit's own timings: the longest event, how fast a shake must have died, the debris per effect, the drawn frame rate.

@export var id: StringName = &""
## The VfxTier this tier is (UiMotionEntryData.Tier).
@export var vfx_tier: int = VfxTier.T2
## Longest event (ms), also held to VfxTier's longest one-shot.
@export var max_ms: float = 0.0
## The time a shake must have died down in (ms, from the impact).
@export var shake_settle_ms: float = 0.0
## Most pieces one effect may throw (spray drops, bits, shards).
@export var debris_max: int = 0
## Drawn things (pen, ink, spray, sticker outlines) are laid at this many frames a second ("on twos"; 0 = smooth),
## with an imperfect line that holds still once drawn (no boil: designer 2026-11-28).
@export var drawn_fps: float = 0.0


## The longest event (ms): max_ms held to the VfxTier's longest one-shot.
func length_cap_ms() -> float:
	return minf(max_ms, VfxTier.clamp_seconds(vfx_tier, INF) * 1000.0)


## The longest hit-stop (ms): the VfxTier's.
func hitstop_cap_ms() -> float:
	return VfxTier.clamp_hit_stop_ms(vfx_tier, INF)


## The largest shake (px): the VfxTier's.
func shake_cap_px() -> float:
	return VfxTier.clamp_shake(vfx_tier, INF)


## True when the tier may cover the screen (VfxTier: T4 only).
func screen_wide() -> bool:
	return VfxTier.allows_full_screen(vfx_tier)
