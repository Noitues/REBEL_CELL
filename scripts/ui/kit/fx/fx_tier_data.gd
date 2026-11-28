class_name FxTierData
extends Resource
## ART-FX1 (FX1a): one weight tier of the animation philosophy draft (docs/handoff/art_fx1/ANIMATION_PHILOSOPHY.md:
## Whisper, Beat, Punch, Moment). Every cap FxKit holds an event to comes from its tier here, so approved defaults
## swap in through content/config/fx/fx_combat.tres alone: the longest event, the hit-stop, the shake (peak px and how
## fast it dies), the debris (pieces per effect) and whether it may cover the screen.

@export var id: StringName = &""
## Longest event (ms) and longest hit-stop (ms).
@export var max_ms: float = 0.0
@export var hitstop_max_ms: float = 0.0
## Peak shake (px) and the time it must have died down in (ms, from the impact).
@export var shake_max_px: float = 0.0
@export var shake_settle_ms: float = 0.0
## Most pieces one effect may throw (spray drops, bits, shards).
@export var debris_max: int = 0
@export var screen_wide: bool = false
## Drawn things (pen, ink, spray, sticker outlines) step at this many frames a second ("on twos"; 0 = smooth) with a
## line boil of `boil_px` per drawn frame.
@export var drawn_fps: float = 0.0
@export var boil_px: float = 0.0
